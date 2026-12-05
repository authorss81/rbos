#include "nvme.h"
#include "memutil.h"
#include "pci.h"
#include "pmm.h"
#include "serial.h"
#include "vmm.h"

#define NVME_PCI_CLASS 0x01u
#define NVME_PCI_SUBCLASS 0x08u
#define NVME_PCI_PROG_IF 0x02u

#define NVME_REG_CAP 0x00u
#define NVME_REG_VS 0x08u
#define NVME_REG_CC 0x14u
#define NVME_REG_CSTS 0x1Cu
#define NVME_REG_AQA 0x24u
#define NVME_REG_ASQ 0x28u
#define NVME_REG_ACQ 0x30u
#define NVME_REG_DOORBELL_BASE 0x1000u

#define NVME_CAP_MQES_MASK 0xFFFFULL
#define NVME_CAP_DSTRD_SHIFT 32u
#define NVME_CAP_DSTRD_MASK 0xFULL

#define NVME_CC_ENABLE 0x00000001u
#define NVME_CC_IOSQES_SHIFT 16u
#define NVME_CC_IOCQES_SHIFT 20u
#define NVME_CSTS_READY 0x00000001u

#define NVME_ADMIN_QUEUE_SIZE 32u
#define NVME_IO_QUEUE_SIZE 16u
#define NVME_MAX_IO_QUEUES 4u
#define NVME_QUEUE_DEPTH 4u
#define NVME_IO_QUEUE_ID 1u
#define NVME_NAMESPACE_ID 1u

#define NVME_OP_ADMIN_CREATE_SQ 0x01u
#define NVME_OP_ADMIN_CREATE_CQ 0x05u
#define NVME_OP_ADMIN_IDENTIFY 0x06u
#define NVME_OP_IO_FLUSH 0x00u
#define NVME_OP_IO_WRITE 0x01u
#define NVME_OP_IO_READ 0x02u

#define NVME_IDENTIFY_CONTROLLER 0x01u
#define NVME_IDENTIFY_NAMESPACE 0x00u

#define NVME_MMIO_WINDOW_BASE 0x0000008200000000ULL
#define NVME_MMIO_WINDOW_STRIDE 0x0000000000020000ULL
#define NVME_MMIO_MAX_PAGES 64u
#define NVME_SPIN_LIMIT 100000000ULL

struct nvme_command {
    uint32_t cdw0;
    uint32_t nsid;
    uint64_t reserved;
    uint64_t metadata;
    uint64_t prp1;
    uint64_t prp2;
    uint32_t cdw10;
    uint32_t cdw11;
    uint32_t cdw12;
    uint32_t cdw13;
    uint32_t cdw14;
    uint32_t cdw15;
} __attribute__((packed));

struct nvme_completion {
    uint32_t result;
    uint32_t reserved;
    uint16_t sq_head;
    uint16_t sq_id;
    uint16_t cid;
    uint16_t status;
} __attribute__((packed));

struct nvme_queue {
    struct nvme_command *sq;
    struct nvme_completion *cq;
    uint64_t sq_phys;
    uint64_t cq_phys;
    uint16_t size;
    uint16_t sq_tail;
    uint16_t cq_head;
    uint16_t phase;
    volatile uint32_t *sq_doorbell;
    volatile uint32_t *cq_doorbell;
};

struct nvme_state {
    struct pci_device pci;
    volatile uint8_t *regs;
    struct nvme_queue admin;
    struct nvme_queue io[NVME_MAX_IO_QUEUES];
    uint32_t io_queue_count;
    uint32_t io_next;
    uint64_t cap;
    uint64_t capacity;
    uint32_t doorbell_stride;
    uint32_t sector_size;
    uint32_t page_size;
    uint16_t cid;
    uint16_t last_status;
    uint16_t last_cid;
    int ready;
};

static struct nvme_state nvme;

static uint64_t next_nvme_window = NVME_MMIO_WINDOW_BASE;

static void nvme_barrier(void)
{
    __asm__ volatile("mfence" : : : "memory");
}

static uint32_t nvme_read32(uint32_t offset)
{
    return *(volatile uint32_t *)(nvme.regs + offset);
}

static uint64_t nvme_read64(uint32_t offset)
{
    uint64_t low = nvme_read32(offset);
    uint64_t high = nvme_read32(offset + 4u);

    return low | (high << 32);
}

static void nvme_write32(uint32_t offset, uint32_t value)
{
    *(volatile uint32_t *)(nvme.regs + offset) = value;
}

static void nvme_write64(uint32_t offset, uint64_t value)
{
    nvme_write32(offset, (uint32_t)(value & 0xFFFFFFFFu));
    nvme_write32(offset + 4u, (uint32_t)(value >> 32));
}

static int nvme_map_registers(uint64_t physical, uint32_t length,
                              volatile uint8_t **out)
{
    uint64_t page;
    uint64_t window;
    uint32_t page_offset;
    uint64_t span;
    uint64_t pages;

    if (out == 0 || physical == 0 || length == 0) {
        return -1;
    }

    page = physical & ~(VMM_PAGE_SIZE - 1ULL);
    page_offset = (uint32_t)(physical & (VMM_PAGE_SIZE - 1ULL));
    span = (uint64_t)page_offset + length;
    pages = (span + VMM_PAGE_SIZE - 1ULL) / VMM_PAGE_SIZE;
    if (pages == 0 || pages > NVME_MMIO_MAX_PAGES) {
        return -1;
    }

    window = next_nvme_window;
    for (uint64_t index = 0; index < pages; ++index) {
        if (vmm_map_page(window + index * VMM_PAGE_SIZE,
                         page + index * VMM_PAGE_SIZE,
                         VMM_FLAG_WRITABLE | VMM_FLAG_PCD | VMM_FLAG_PWT) != 0) {
            return -1;
        }
    }

    *out = (volatile uint8_t *)(uintptr_t)(window + page_offset);
    next_nvme_window = window + NVME_MMIO_WINDOW_STRIDE;
    return 0;
}

static uint32_t nvme_make_cid(void)
{
    nvme.cid++;
    if (nvme.cid == 0) {
        nvme.cid = 1;
    }

    return nvme.cid;
}

static int nvme_wait_ready(uint32_t expected)
{
    for (uint64_t spin = 0; spin < NVME_SPIN_LIMIT; ++spin) {
        uint32_t status = nvme_read32(NVME_REG_CSTS) & NVME_CSTS_READY;

        if (status == expected) {
            return 0;
        }
        __asm__ volatile("pause");
    }

    return -1;
}

static uint64_t nvme_alloc_bytes(uint32_t bytes)
{
    size_t pages = (bytes + PMM_PAGE_SIZE - 1u) / PMM_PAGE_SIZE;
    uint64_t phys = 0;

    if (pages == 0) {
        pages = 1;
    }
    if (pmm_alloc_contiguous(pages, &phys) != 0) {
        return 0;
    }

    memset((void *)(uintptr_t)phys, 0, pages * PMM_PAGE_SIZE);
    return phys;
}

static uint64_t nvme_alloc_page(void)
{
    return nvme_alloc_bytes((uint32_t)PMM_PAGE_SIZE);
}

static void nvme_configure_doorbells(struct nvme_queue *queue, uint16_t qid)
{
    uint64_t stride = 4ULL << nvme.doorbell_stride;
    uint64_t base = (uint64_t)(uintptr_t)nvme.regs +
                    NVME_REG_DOORBELL_BASE;

    queue->sq_doorbell = (volatile uint32_t *)(uintptr_t)(
        base + (uint64_t)(2u * qid) * stride);
    queue->cq_doorbell = (volatile uint32_t *)(uintptr_t)(
        base + (uint64_t)(2u * qid + 1u) * stride);
}

static int nvme_queue_init(struct nvme_queue *queue, uint16_t qid,
                           uint16_t size)
{
    uint64_t sq_phys;
    uint64_t cq_phys;

    if (size < 2u || size > NVME_ADMIN_QUEUE_SIZE) {
        return -1;
    }

    sq_phys = nvme_alloc_page();
    cq_phys = nvme_alloc_page();
    if (sq_phys == 0 || cq_phys == 0) {
        return -1;
    }

    queue->sq = (struct nvme_command *)(uintptr_t)sq_phys;
    queue->cq = (struct nvme_completion *)(uintptr_t)cq_phys;
    queue->sq_phys = sq_phys;
    queue->cq_phys = cq_phys;
    queue->size = size;
    queue->sq_tail = 0;
    queue->cq_head = 0;
    queue->phase = 1;
    queue->sq_doorbell = 0;
    queue->cq_doorbell = 0;

    nvme_configure_doorbells(queue, qid);
    return 0;
}

static int nvme_poll_completion(struct nvme_queue *queue,
                                struct nvme_completion *out)
{
    struct nvme_completion *entry = &queue->cq[queue->cq_head];
    uint16_t status = entry->status;

    if ((status & 0x1u) != queue->phase) {
        return 1;
    }

    if (out != 0) {
        *out = *entry;
    }

    nvme.last_status = status;
    nvme.last_cid = entry->cid;

    queue->cq_head = (uint16_t)((queue->cq_head + 1u) % queue->size);
    *queue->cq_doorbell = queue->cq_head;
    if (queue->cq_head == 0) {
        queue->phase ^= 1u;
    }
    nvme_barrier();

    return 0;
}

static int nvme_wait_cid(struct nvme_queue *queue, uint16_t cid,
                         uint32_t *result)
{
    for (uint64_t spin = 0; spin < NVME_SPIN_LIMIT; ++spin) {
        struct nvme_completion completion;
        int status = nvme_poll_completion(queue, &completion);

        if (status < 0) {
            return -1;
        }
        if (status == 0) {
            if (completion.cid != cid) {
                return -1;
            }
            if ((completion.status >> 1) != 0) {
                return -2;
            }
            if (result != 0) {
                *result = completion.result;
            }
            return 0;
        }

        __asm__ volatile("pause");
    }

    return -3;
}

static uint16_t nvme_submit(struct nvme_queue *queue,
                            struct nvme_command *command)
{
    uint16_t cid = (uint16_t)nvme_make_cid();
    uint16_t slot = queue->sq_tail;

    command->cdw0 = ((uint32_t)cid << 16) | (command->cdw0 & 0xFFu);
    queue->sq[slot] = *command;
    nvme_barrier();
    queue->sq_tail = (uint16_t)((queue->sq_tail + 1u) % queue->size);
    *queue->sq_doorbell = queue->sq_tail;
    nvme_barrier();

    return cid;
}

static int nvme_admin_command(struct nvme_command *command, uint32_t *result)
{
    uint16_t cid = nvme_submit(&nvme.admin, command);

    return nvme_wait_cid(&nvme.admin, cid, result);
}

static int nvme_build_prps(uint64_t phys, uint32_t bytes,
                           struct nvme_command *command, uint64_t *list_phys)
{
    uint32_t page_size = nvme.page_size;
    uint32_t pages = (bytes + page_size - 1u) / page_size;
    uint64_t list;
    uint64_t *entries;

    *list_phys = 0;
    command->prp1 = phys;
    command->prp2 = 0;

    if (pages == 0) {
        return -1;
    }
    if (pages == 1) {
        return 0;
    }
    if ((phys & ((uint64_t)page_size - 1ULL)) != 0) {
        return -1;
    }
    if (pages - 1u > page_size / (uint32_t)sizeof(uint64_t)) {
        return -1;
    }

    if (pages == 2) {
        command->prp2 = phys + (uint64_t)page_size;
        return 0;
    }

    list = nvme_alloc_page();
    if (list == 0) {
        return -1;
    }

    entries = (uint64_t *)(uintptr_t)list;
    for (uint32_t index = 0; index + 1u < pages; ++index) {
        entries[index] = phys + (uint64_t)(index + 1u) * page_size;
    }
    command->prp2 = list;
    *list_phys = list;

    return 0;
}

static int nvme_io_prepare(struct nvme_command *command, uint32_t opcode,
                           uint64_t lba, const void *buffer,
                           uint32_t block_count, uint64_t *list_phys)
{
    uint64_t bytes;

    if (block_count == 0 || lba >= nvme.capacity ||
        (uint64_t)block_count > nvme.capacity - lba) {
        return -1;
    }

    bytes = (uint64_t)block_count * nvme.sector_size;
    if (bytes == 0 || bytes > 0xFFFFFFFFULL) {
        return -1;
    }

    memset(command, 0, sizeof(*command));
    command->cdw0 = opcode;
    command->nsid = NVME_NAMESPACE_ID;
    command->cdw10 = (uint32_t)(lba & 0xFFFFFFFFULL);
    command->cdw11 = (uint32_t)(lba >> 32);
    command->cdw12 = (block_count - 1u) & 0xFFFFu;

    return nvme_build_prps((uint64_t)(uintptr_t)buffer, (uint32_t)bytes,
                           command, list_phys);
}

static int nvme_io_command(struct nvme_queue *queue,
                           struct nvme_command *command, uint64_t list_phys,
                           uint32_t *result)
{
    uint16_t cid = nvme_submit(queue, command);
    int status = nvme_wait_cid(queue, cid, result);

    if (list_phys != 0) {
        (void)pmm_free_frame(list_phys);
    }

    return status;
}

static int nvme_io_transfer(struct nvme_queue *queue, uint32_t opcode,
                            uint64_t lba, void *buffer,
                            uint32_t block_count)
{
    struct nvme_command command;
    uint64_t list_phys = 0;
    uint32_t result = 0;
    int status;

    status = nvme_io_prepare(&command, opcode, lba, buffer, block_count,
                             &list_phys);
    if (status != 0) {
        return -1;
    }

    return nvme_io_command(queue, &command, list_phys, &result);
}

static struct nvme_queue *nvme_next_io_queue(void)
{
    struct nvme_queue *queue;

    if (nvme.io_queue_count == 0) {
        return 0;
    }

    queue = &nvme.io[nvme.io_next % nvme.io_queue_count];
    nvme.io_next = (nvme.io_next + 1u) % nvme.io_queue_count;
    return queue;
}

int nvme_read(uint64_t lba, void *buffer, uint32_t block_count)
{
    struct nvme_queue *queue = nvme_next_io_queue();

    if (queue == 0 || buffer == 0) {
        return -1;
    }

    return nvme_io_transfer(queue, NVME_OP_IO_READ, lba, buffer, block_count);
}

int nvme_write(uint64_t lba, const void *buffer, uint32_t block_count)
{
    struct nvme_queue *queue = nvme_next_io_queue();

    if (queue == 0 || buffer == 0) {
        return -1;
    }

    return nvme_io_transfer(queue, NVME_OP_IO_WRITE, lba,
                            (void *)(uintptr_t)buffer, block_count);
}

int nvme_flush(void)
{
    struct nvme_queue *queue = nvme_next_io_queue();
    struct nvme_command command;
    uint32_t result = 0;

    if (queue == 0) {
        return -1;
    }

    memset(&command, 0, sizeof(command));
    command.cdw0 = NVME_OP_IO_FLUSH;
    command.nsid = NVME_NAMESPACE_ID;

    return nvme_io_command(queue, &command, 0, &result);
}

static void nvme_print_field(const uint8_t *buffer, uint32_t offset,
                             uint32_t length)
{
    uint32_t end = length;

    while (end > 0 && (buffer[offset + end - 1u] == ' ' ||
                       buffer[offset + end - 1u] == 0)) {
        end--;
    }

    for (uint32_t index = 0; index < end; ++index) {
        char value = (char)buffer[offset + index];

        if (value < 0x20 || value > 0x7E) {
            value = '.';
        }
        serial_putc(value);
    }
}

static uint32_t nvme_checksum(const uint8_t *data, uint32_t length)
{
    uint32_t hash = 2166136261u;

    for (uint32_t index = 0; index < length; ++index) {
        hash ^= data[index];
        hash *= 16777619u;
    }

    return hash;
}

static int nvme_fail(const char *stage)
{
    serial_puts("RBOS_L4_NVME_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    return -1;
}

static int nvme_create_io_queues(uint16_t size)
{
    struct nvme_command command;
    uint32_t result = 0;

    nvme.io_queue_count = 0;
    nvme.io_next = 0;

    for (uint32_t index = 0; index < NVME_MAX_IO_QUEUES; ++index) {
        uint16_t qid = (uint16_t)(NVME_IO_QUEUE_ID + index);
        struct nvme_queue *queue = &nvme.io[index];
        int status;

        if (nvme_queue_init(queue, qid, size) != 0) {
            if (index == 0) {
                return -1;
            }
            break;
        }

        memset(&command, 0, sizeof(command));
        command.cdw0 = NVME_OP_ADMIN_CREATE_CQ;
        command.prp1 = queue->cq_phys;
        command.cdw10 = (uint32_t)qid |
                        ((uint32_t)(size - 1u) << 16);
        command.cdw11 = 1u;
        status = nvme_admin_command(&command, &result);
        if (status != 0) {
            if (index == 0) {
                serial_puts("RBOS_L4_NVME_FAIL create_cq qid=");
                serial_write_hex(qid);
                serial_puts(" status=");
                serial_write_hex((uint64_t)status);
                serial_puts(" io_status=");
                serial_write_hex(nvme.last_status);
                serial_puts("\n");
                return -1;
            }
            serial_puts("RBOS_L4_NVME_QUEUE_PARTIAL CQ qid=");
            serial_write_hex(qid);
            serial_puts(" status=");
            serial_write_hex((uint64_t)status);
            serial_puts("\n");
            break;
        }

        memset(&command, 0, sizeof(command));
        command.cdw0 = NVME_OP_ADMIN_CREATE_SQ;
        command.prp1 = queue->sq_phys;
        command.cdw10 = (uint32_t)qid |
                        ((uint32_t)(size - 1u) << 16);
        command.cdw11 = 1u | ((uint32_t)qid << 16);
        status = nvme_admin_command(&command, &result);
        if (status != 0) {
            if (index == 0) {
                serial_puts("RBOS_L4_NVME_FAIL create_sq qid=");
                serial_write_hex(qid);
                serial_puts(" status=");
                serial_write_hex((uint64_t)status);
                serial_puts(" io_status=");
                serial_write_hex(nvme.last_status);
                serial_puts("\n");
                return -1;
            }
            serial_puts("RBOS_L4_NVME_QUEUE_PARTIAL SQ qid=");
            serial_write_hex(qid);
            serial_puts(" status=");
            serial_write_hex((uint64_t)status);
            serial_puts("\n");
            break;
        }

        *queue->sq_doorbell = 0;
        *queue->cq_doorbell = 0;
        nvme_barrier();
        nvme.io_queue_count++;
    }

    return nvme.io_queue_count == 0 ? -1 : 0;
}

static int nvme_queue_depth_test(uint64_t lba, uint32_t blocks)
{
    struct nvme_queue *queue = &nvme.io[0];
    uint64_t buffers[NVME_QUEUE_DEPTH];
    uint64_t lists[NVME_QUEUE_DEPTH];
    uint16_t cids[NVME_QUEUE_DEPTH];
    uint8_t done[NVME_QUEUE_DEPTH];
    uint32_t reaped = 0;
    uint32_t expected = 0;

    (void)blocks;

    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        buffers[index] = nvme_alloc_bytes(nvme.sector_size);
        lists[index] = 0;
        done[index] = 0;
        if (buffers[index] == 0) {
            return -1;
        }
    }

    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        uint8_t *buffer = (uint8_t *)(uintptr_t)buffers[index];
        struct nvme_command command;
        uint64_t list_phys = 0;

        for (uint32_t offset = 0; offset < nvme.sector_size; ++offset) {
            buffer[offset] = (uint8_t)((offset * 31u + index * 17u + 0x5Au) &
                                       0xFFu);
        }
        expected ^= nvme_checksum(buffer, nvme.sector_size);

        if (nvme_io_prepare(&command, NVME_OP_IO_WRITE,
                            lba + index, buffer, 1, &list_phys) != 0) {
            return -1;
        }
        lists[index] = list_phys;
        cids[index] = nvme_submit(queue, &command);
    }

    for (uint64_t spin = 0; spin < NVME_SPIN_LIMIT; ++spin) {
        struct nvme_completion completion;
        int status = nvme_poll_completion(queue, &completion);

        if (status < 0) {
            return -1;
        }
        if (status == 0) {
            uint32_t matched = 0;

            if ((completion.status >> 1) != 0) {
                return -1;
            }
            for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
                if (done[index] == 0 && cids[index] == completion.cid) {
                    done[index] = 1;
                    matched = 1;
                    break;
                }
            }
            if (matched == 0) {
                return -1;
            }
            reaped++;
            if (reaped == NVME_QUEUE_DEPTH) {
                break;
            }
        } else {
            __asm__ volatile("pause");
        }
    }

    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        if (lists[index] != 0) {
            (void)pmm_free_frame(lists[index]);
            lists[index] = 0;
        }
        done[index] = 0;
    }
    if (reaped != NVME_QUEUE_DEPTH) {
        return -1;
    }

    reaped = 0;
    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        uint8_t *buffer = (uint8_t *)(uintptr_t)buffers[index];
        struct nvme_command command;
        uint64_t list_phys = 0;

        memset(buffer, 0, nvme.sector_size);
        if (nvme_io_prepare(&command, NVME_OP_IO_READ,
                            lba + index, buffer, 1, &list_phys) != 0) {
            return -1;
        }
        lists[index] = list_phys;
        cids[index] = nvme_submit(queue, &command);
    }

    for (uint64_t spin = 0; spin < NVME_SPIN_LIMIT; ++spin) {
        struct nvme_completion completion;
        int status = nvme_poll_completion(queue, &completion);

        if (status < 0) {
            return -1;
        }
        if (status == 0) {
            uint32_t matched = 0;

            if ((completion.status >> 1) != 0) {
                return -1;
            }
            for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
                if (done[index] == 0 && cids[index] == completion.cid) {
                    done[index] = 1;
                    matched = 1;
                    break;
                }
            }
            if (matched == 0) {
                return -1;
            }
            reaped++;
            if (reaped == NVME_QUEUE_DEPTH) {
                break;
            }
        } else {
            __asm__ volatile("pause");
        }
    }

    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        if (lists[index] != 0) {
            (void)pmm_free_frame(lists[index]);
        }
    }
    if (reaped != NVME_QUEUE_DEPTH) {
        return -1;
    }

    for (uint32_t index = 0; index < NVME_QUEUE_DEPTH; ++index) {
        const uint8_t *buffer = (const uint8_t *)(uintptr_t)buffers[index];

        for (uint32_t offset = 0; offset < nvme.sector_size; ++offset) {
            uint8_t value = (uint8_t)((offset * 31u + index * 17u + 0x5Au) &
                                      0xFFu);

            if (buffer[offset] != value) {
                return -1;
            }
        }
    }

    serial_puts("RBOS_L4_NVME_QUEUE_DEPTH_OK DEPTH=");
    serial_write_hex(NVME_QUEUE_DEPTH);
    serial_puts(" CHECKSUM=");
    serial_write_hex(expected);
    serial_puts("\n");

    return 0;
}

int nvme_ready(void)
{
    return nvme.ready;
}

uint64_t nvme_capacity(void)
{
    return nvme.capacity;
}

uint32_t nvme_sector_size(void)
{
    return nvme.sector_size;
}

uint32_t nvme_queue_count(void)
{
    return nvme.io_queue_count;
}

int nvme_probe(void)
{
    struct pci_device pci;
    struct pci_bar bar;
    volatile uint8_t *regs;
    uint64_t cap;
    uint32_t cc;
    uint32_t aqa;
    uint64_t asq;
    uint64_t acq;
    uint64_t mqes;
    uint64_t dstrd;
    uint64_t max_entries;
    uint16_t admin_size;

    nvme.ready = 0;
    nvme.capacity = 0;
    nvme.sector_size = NVME_SECTOR_SIZE;
    nvme.page_size = PMM_PAGE_SIZE;
    nvme.cid = 0;
    nvme.doorbell_stride = 0;
    nvme.io_queue_count = 0;
    nvme.io_next = 0;

    if (pci_find_class(NVME_PCI_CLASS, NVME_PCI_SUBCLASS,
                       NVME_PCI_PROG_IF, &pci) != 0) {
        return 1;
    }

    if (pci_enable_device(&pci) != 0) {
        return -1;
    }
    if (pci_get_bar(&pci, 0, &bar) != 0 || bar.base == 0) {
        return -1;
    }

    if (nvme_map_registers(bar.base, (uint32_t)bar.size, &regs) != 0) {
        return -1;
    }

    nvme.pci = pci;
    nvme.regs = regs;
    cap = nvme_read64(NVME_REG_CAP);
    mqes = cap & NVME_CAP_MQES_MASK;
    dstrd = (cap >> NVME_CAP_DSTRD_SHIFT) & NVME_CAP_DSTRD_MASK;
    max_entries = mqes + 1u;

    if (max_entries < 2u) {
        return -1;
    }

    nvme.cap = cap;
    nvme.doorbell_stride = (uint32_t)dstrd;

    cc = nvme_read32(NVME_REG_CC);
    cc &= ~NVME_CC_ENABLE;
    nvme_write32(NVME_REG_CC, cc);
    if (nvme_wait_ready(0) != 0) {
        return -1;
    }

    admin_size = (uint16_t)(max_entries < NVME_ADMIN_QUEUE_SIZE
                                ? max_entries
                                : NVME_ADMIN_QUEUE_SIZE);
    if (nvme_queue_init(&nvme.admin, 0, admin_size) != 0) {
        return -1;
    }

    aqa = (uint32_t)(admin_size - 1u) |
          ((uint32_t)(admin_size - 1u) << 16);
    asq = nvme.admin.sq_phys;
    acq = nvme.admin.cq_phys;

    nvme_write32(NVME_REG_AQA, aqa);
    nvme_write64(NVME_REG_ASQ, asq);
    nvme_write64(NVME_REG_ACQ, acq);

    cc = NVME_CC_ENABLE |
         (6u << NVME_CC_IOSQES_SHIFT) |
         (4u << NVME_CC_IOCQES_SHIFT);
    nvme_write32(NVME_REG_CC, cc);
    if (nvme_wait_ready(NVME_CSTS_READY) != 0) {
        return -1;
    }

    nvme.ready = 1;
    return 0;
}

int nvme_selftest(void)
{
    uint8_t *identify;
    uint8_t *namespace_data;
    uint8_t *write_buffer;
    uint8_t *read_buffer;
    uint64_t identify_phys;
    uint64_t namespace_phys;
    uint64_t write_phys;
    uint64_t read_phys;
    struct nvme_command command;
    uint32_t result = 0;
    uint32_t nsze_low;
    uint32_t nsze_high;
    uint64_t nsze;
    uint32_t lbads = 9;
    uint32_t blocks;
    uint32_t transfer_bytes;
    uint64_t scratch_lba;
    uint32_t checksum_write;
    uint32_t checksum_read;
    uint16_t io_size;
    uint64_t max_entries;
    int status;

    if (nvme.ready == 0) {
        return nvme_fail("not_ready");
    }

    identify_phys = nvme_alloc_page();
    namespace_phys = nvme_alloc_page();
    if (identify_phys == 0 || namespace_phys == 0) {
        return nvme_fail("allocation");
    }

    identify = (uint8_t *)(uintptr_t)identify_phys;
    namespace_data = (uint8_t *)(uintptr_t)namespace_phys;

    memset(&command, 0, sizeof(command));
    command.cdw0 = NVME_OP_ADMIN_IDENTIFY;
    command.prp1 = identify_phys;
    command.cdw10 = NVME_IDENTIFY_CONTROLLER;
    status = nvme_admin_command(&command, &result);
    if (status != 0) {
        return nvme_fail("identify_controller");
    }

    memset(&command, 0, sizeof(command));
    command.cdw0 = NVME_OP_ADMIN_IDENTIFY;
    command.nsid = NVME_NAMESPACE_ID;
    command.prp1 = namespace_phys;
    command.cdw10 = NVME_IDENTIFY_NAMESPACE;
    status = nvme_admin_command(&command, &result);
    if (status != 0) {
        return nvme_fail("identify_namespace");
    }

    nsze_low = (uint32_t)namespace_data[0] |
               ((uint32_t)namespace_data[1] << 8) |
               ((uint32_t)namespace_data[2] << 16) |
               ((uint32_t)namespace_data[3] << 24);
    nsze_high = (uint32_t)namespace_data[4] |
                ((uint32_t)namespace_data[5] << 8) |
                ((uint32_t)namespace_data[6] << 16) |
                ((uint32_t)namespace_data[7] << 24);
    nsze = (uint64_t)nsze_low | ((uint64_t)nsze_high << 32);

    {
        uint8_t flbas = namespace_data[26];
        uint32_t format_index = flbas & 0x0Fu;
        const uint8_t *lba_format = namespace_data + 128u +
                                    (uint64_t)format_index * 4u;
        uint32_t encoded = (uint32_t)lba_format[0] |
                           ((uint32_t)lba_format[1] << 8) |
                           ((uint32_t)lba_format[2] << 16) |
                           ((uint32_t)lba_format[3] << 24);

        lbads = (encoded >> 16) & 0xFFu;
    }

    if (lbads >= 9u && lbads <= 16u) {
        nvme.sector_size = 1u << lbads;
    } else {
        nvme.sector_size = NVME_SECTOR_SIZE;
    }

    if (nsze == 0) {
        return nvme_fail("namespace_empty");
    }

    nvme.capacity = nsze;

    max_entries = (nvme.cap & NVME_CAP_MQES_MASK) + 1u;
    io_size = (uint16_t)(max_entries < NVME_IO_QUEUE_SIZE
                             ? max_entries
                             : NVME_IO_QUEUE_SIZE);
    if (io_size < 2u || nvme_create_io_queues(io_size) != 0) {
        return nvme_fail("io_queue");
    }

    serial_puts("RBOS_L4_NVME_QUEUES_OK QUEUES=");
    serial_write_hex(nvme.io_queue_count);
    serial_puts(" QSIZE=");
    serial_write_hex(io_size);
    serial_puts("\n");

    blocks = (16u * 1024u) / nvme.sector_size;
    if (blocks == 0) {
        blocks = 1;
    }
    if ((uint64_t)blocks > nsze) {
        blocks = (uint32_t)nsze;
    }
    transfer_bytes = blocks * nvme.sector_size;

    scratch_lba = 0;
    if (nsze > (uint64_t)blocks * 4u) {
        scratch_lba = (nsze / 2u) - ((uint64_t)blocks / 2u);
    }
    if (scratch_lba + blocks > nsze) {
        scratch_lba = 0;
    }

    write_phys = nvme_alloc_bytes(transfer_bytes);
    read_phys = nvme_alloc_bytes(transfer_bytes);
    if (write_phys == 0 || read_phys == 0) {
        return nvme_fail("transfer_buffers");
    }

    write_buffer = (uint8_t *)(uintptr_t)write_phys;
    read_buffer = (uint8_t *)(uintptr_t)read_phys;

    for (uint32_t index = 0; index < transfer_bytes; ++index) {
        write_buffer[index] =
            (uint8_t)((index * 29u + (uint32_t)scratch_lba * 7u + 0xA5u) &
                      0xFFu);
        read_buffer[index] = 0;
    }
    checksum_write = nvme_checksum(write_buffer, transfer_bytes);

    status = nvme_write(scratch_lba, write_buffer, blocks);
    if (status != 0) {
        return nvme_fail("write");
    }

    status = nvme_read(scratch_lba, read_buffer, blocks);
    if (status != 0) {
        return nvme_fail("read");
    }

    checksum_read = nvme_checksum(read_buffer, transfer_bytes);
    if (memcmp(write_buffer, read_buffer, transfer_bytes) != 0 ||
        checksum_write != checksum_read) {
        serial_puts("RBOS_L4_NVME_FAIL checksum expected=");
        serial_write_hex(checksum_write);
        serial_puts(" actual=");
        serial_write_hex(checksum_read);
        serial_puts("\n");
        return -1;
    }

    serial_puts("RBOS_L4_NVME_READWRITE_OK BLOCKS=");
    serial_write_hex(blocks);
    serial_puts(" LBA=");
    serial_write_hex(scratch_lba);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum_read);
    serial_puts("\n");

    if (nsze < (uint64_t)blocks + NVME_QUEUE_DEPTH) {
        return nvme_fail("depth_capacity");
    }
    if (nvme_queue_depth_test(scratch_lba + blocks, blocks) != 0) {
        return nvme_fail("queue_depth");
    }

    status = nvme_flush();
    if (status != 0) {
        return nvme_fail("flush");
    }
    serial_puts("RBOS_L4_NVME_FLUSH_OK\n");

    serial_puts("RBOS_L4_NVME_OK MODEL=");
    nvme_print_field(identify, 24u, 40u);
    serial_puts(" SERIAL=");
    nvme_print_field(identify, 4u, 20u);
    serial_puts(" NSZE=");
    serial_write_hex(nsze);
    serial_puts(" SECTOR=");
    serial_write_hex(nvme.sector_size);
    serial_puts(" LBA0_CHECKSUM=");
    serial_write_hex(checksum_read);
    serial_puts(" VS=");
    serial_write_hex(nvme_read32(NVME_REG_VS));
    serial_puts(" QUEUES=");
    serial_write_hex(nvme.io_queue_count);
    serial_puts(" DEPTH=");
    serial_write_hex(NVME_QUEUE_DEPTH);
    serial_puts("\n");

    return 0;
}
