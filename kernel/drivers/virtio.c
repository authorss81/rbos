#include "virtio.h"
#include "heap.h"
#include "memutil.h"
#include "vmm.h"

#define VIRTQ_MAX_SIZE 256u
#define VIRTQ_MAX_BUFFERS 8u
#define VIRTIO_SPIN_LIMIT 10000000ULL

#define VIRTIO_COMMON_DEVICE_FEATURE_SELECT 0x00u
#define VIRTIO_COMMON_DEVICE_FEATURE 0x04u
#define VIRTIO_COMMON_DRIVER_FEATURE_SELECT 0x08u
#define VIRTIO_COMMON_DRIVER_FEATURE 0x0Cu
#define VIRTIO_COMMON_NUM_QUEUES 0x12u
#define VIRTIO_COMMON_DEVICE_STATUS 0x14u
#define VIRTIO_COMMON_QUEUE_SELECT 0x16u
#define VIRTIO_COMMON_QUEUE_SIZE 0x18u
#define VIRTIO_COMMON_QUEUE_ENABLE 0x1Cu
#define VIRTIO_COMMON_QUEUE_NOTIFY_OFF 0x1Eu
#define VIRTIO_COMMON_QUEUE_DESC 0x20u
#define VIRTIO_COMMON_QUEUE_DRIVER 0x28u
#define VIRTIO_COMMON_QUEUE_DEVICE 0x30u

#define VIRTIO_MMIO_WINDOW_BASE 0x0000008100000000ULL
#define VIRTIO_MMIO_WINDOW_STRIDE 0x0000000000010000ULL

static uint64_t next_mmio_window = VIRTIO_MMIO_WINDOW_BASE;

static void memory_barrier(void)
{
    __asm__ volatile("mfence" : : : "memory");
}

uint8_t virtio_read8(volatile uint8_t *base, uint32_t offset)
{
    return *(volatile uint8_t *)(base + offset);
}

uint16_t virtio_read16(volatile uint8_t *base, uint32_t offset)
{
    return *(volatile uint16_t *)(base + offset);
}

uint32_t virtio_read32(volatile uint8_t *base, uint32_t offset)
{
    return *(volatile uint32_t *)(base + offset);
}

uint64_t virtio_read64(volatile uint8_t *base, uint32_t offset)
{
    uint64_t low = *(volatile uint32_t *)(base + offset);
    uint64_t high = *(volatile uint32_t *)(base + offset + 4u);

    return low | (high << 32);
}

void virtio_write8(volatile uint8_t *base, uint32_t offset, uint8_t value)
{
    *(volatile uint8_t *)(base + offset) = value;
}

void virtio_write16(volatile uint8_t *base, uint32_t offset, uint16_t value)
{
    *(volatile uint16_t *)(base + offset) = value;
}

void virtio_write32(volatile uint8_t *base, uint32_t offset, uint32_t value)
{
    *(volatile uint32_t *)(base + offset) = value;
}

void virtio_write64(volatile uint8_t *base, uint32_t offset, uint64_t value)
{
    *(volatile uint32_t *)(base + offset) = (uint32_t)(value & 0xFFFFFFFFu);
    *(volatile uint32_t *)(base + offset + 4u) = (uint32_t)(value >> 32);
}

static int map_mmio_region(uint64_t bar_base, uint32_t offset, uint32_t length,
                           volatile uint8_t **out)
{
    uint64_t physical;
    uint64_t page;
    uint64_t window;
    uint32_t page_offset;
    uint64_t span;
    uint64_t pages;

    if (out == 0 || bar_base == 0) {
        return -1;
    }
    if (length == 0) {
        length = VMM_PAGE_SIZE;
    }

    physical = bar_base + offset;
    page = physical & ~(VMM_PAGE_SIZE - 1ULL);
    page_offset = (uint32_t)(physical & (VMM_PAGE_SIZE - 1ULL));
    span = (uint64_t)page_offset + length;
    pages = (span + VMM_PAGE_SIZE - 1ULL) / VMM_PAGE_SIZE;
    window = next_mmio_window;

    if (pages == 0 || pages > 64) {
        return -1;
    }

    for (uint64_t index = 0; index < pages; ++index) {
        if (vmm_map_page(window + index * VMM_PAGE_SIZE,
                         page + index * VMM_PAGE_SIZE,
                         VMM_FLAG_WRITABLE | VMM_FLAG_PCD | VMM_FLAG_PWT) != 0) {
            return -1;
        }
    }

    *out = (volatile uint8_t *)(uintptr_t)(window + page_offset);
    next_mmio_window = window + VIRTIO_MMIO_WINDOW_STRIDE;

    return 0;
}

static uint16_t lower_power_of_two(uint16_t value)
{
    uint16_t result = 1;

    while ((uint16_t)(result << 1) != 0 && (uint16_t)(result << 1) <= value) {
        result = (uint16_t)(result << 1);
    }

    return result;
}

int virtio_pci_init(struct virtio_dev *dev, const struct pci_device *pci)
{
    uint8_t common_bar = 0;
    uint8_t notify_bar = 0;
    uint8_t isr_bar = 0;
    uint8_t device_bar = 0;
    uint32_t common_offset = 0;
    uint32_t common_length = 0;
    uint32_t notify_offset = 0;
    uint32_t notify_length = 0;
    uint32_t isr_offset = 0;
    uint32_t isr_length = 0;
    uint32_t device_offset = 0;
    uint32_t device_length = 0;
    uint32_t multiplier = 1;
    int have_common = 0;
    int have_notify = 0;
    int have_isr = 0;
    int have_device = 0;
    uint64_t bar_base[6] = {0, 0, 0, 0, 0, 0};
    int bar_valid[6] = {0, 0, 0, 0, 0, 0};
    uint16_t status;
    uint8_t pointer;

    if (dev == 0 || pci == 0) {
        return -1;
    }

    memset(dev, 0, sizeof(*dev));
    dev->pci = *pci;

    if (pci_enable_device(pci) != 0) {
        return -1;
    }

    status = pci_read16(pci, 0x06);
    if ((status & 0x0010u) == 0) {
        return -1;
    }

    pointer = (uint8_t)(pci_read8(pci, 0x34) & 0xFCu);
    for (uint32_t guard = 0; guard < 48; ++guard) {
        uint8_t cap_id;
        uint8_t next;
        uint8_t cfg_type;
        uint8_t bar;
        uint8_t cap_length;
        uint32_t offset;
        uint32_t length;

        if (pointer < 0x40u) {
            break;
        }

        cap_id = pci_read8(pci, pointer);
        next = pci_read8(pci, (uint8_t)(pointer + 1u));
        cap_length = pci_read8(pci, (uint8_t)(pointer + 2u));

        if (cap_id == VIRTIO_PCI_CAP_VNDR && cap_length >= 16u) {
            cfg_type = pci_read8(pci, (uint8_t)(pointer + 3u));
            bar = pci_read8(pci, (uint8_t)(pointer + 4u));
            offset = pci_read32(pci, (uint8_t)(pointer + 8u));
            length = pci_read32(pci, (uint8_t)(pointer + 12u));

            if (cfg_type == VIRTIO_PCI_CAP_COMMON_CFG) {
                common_bar = bar;
                common_offset = offset;
                common_length = length;
                have_common = 1;
            } else if (cfg_type == VIRTIO_PCI_CAP_NOTIFY_CFG) {
                notify_bar = bar;
                notify_offset = offset;
                notify_length = length;
                have_notify = 1;
                if (cap_length >= 20u) {
                    multiplier = pci_read32(pci, (uint8_t)(pointer + 16u));
                }
            } else if (cfg_type == VIRTIO_PCI_CAP_ISR_CFG) {
                isr_bar = bar;
                isr_offset = offset;
                isr_length = length;
                have_isr = 1;
            } else if (cfg_type == VIRTIO_PCI_CAP_DEVICE_CFG) {
                device_bar = bar;
                device_offset = offset;
                device_length = length;
                have_device = 1;
            }
        }

        if (next == 0 || next == pointer) {
            break;
        }
        pointer = (uint8_t)(next & 0xFCu);
    }

    if (!have_common || !have_notify || !have_device) {
        return -1;
    }

    if (bar_valid[common_bar] == 0) {
        struct pci_bar bar;

        if (pci_get_bar(pci, common_bar, &bar) != 0) {
            return -1;
        }
        bar_base[common_bar] = bar.base;
        bar_valid[common_bar] = 1;
    }
    if (bar_valid[notify_bar] == 0) {
        struct pci_bar bar;

        if (pci_get_bar(pci, notify_bar, &bar) != 0) {
            return -1;
        }
        bar_base[notify_bar] = bar.base;
        bar_valid[notify_bar] = 1;
    }
    if (bar_valid[device_bar] == 0) {
        struct pci_bar bar;

        if (pci_get_bar(pci, device_bar, &bar) != 0) {
            return -1;
        }
        bar_base[device_bar] = bar.base;
        bar_valid[device_bar] = 1;
    }

    if (map_mmio_region(bar_base[common_bar], common_offset, common_length,
                        &dev->common) != 0) {
        return -1;
    }
    if (map_mmio_region(bar_base[notify_bar], notify_offset, notify_length,
                        &dev->notify_base) != 0) {
        return -1;
    }
    if (map_mmio_region(bar_base[device_bar], device_offset, device_length,
                        &dev->device_cfg) != 0) {
        return -1;
    }

    if (have_isr) {
        if (bar_valid[isr_bar] == 0) {
            struct pci_bar bar;

            if (pci_get_bar(pci, isr_bar, &bar) != 0) {
                return -1;
            }
            bar_base[isr_bar] = bar.base;
            bar_valid[isr_bar] = 1;
        }
        if (map_mmio_region(bar_base[isr_bar], isr_offset, isr_length,
                            &dev->isr) != 0) {
            dev->isr = 0;
        }
    }

    dev->notify_off_multiplier = multiplier;
    dev->num_queues = virtio_read16(dev->common, VIRTIO_COMMON_NUM_QUEUES);
    dev->status = 0;

    return 0;
}

int virtio_begin_features(struct virtio_dev *dev, uint64_t extra_features)
{
    uint64_t offered;
    uint64_t wanted = 0;

    if (dev == 0 || dev->common == 0) {
        return -1;
    }

    virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, 0);
    for (uint32_t spin = 0; spin < VIRTIO_SPIN_LIMIT; ++spin) {
        if (virtio_read8(dev->common, VIRTIO_COMMON_DEVICE_STATUS) == 0) {
            break;
        }
    }

    dev->status = VIRTIO_STATUS_ACK;
    virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, dev->status);
    dev->status |= VIRTIO_STATUS_DRIVER;
    virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, dev->status);

    virtio_write32(dev->common, VIRTIO_COMMON_DEVICE_FEATURE_SELECT, 0);
    offered = virtio_read32(dev->common, VIRTIO_COMMON_DEVICE_FEATURE);
    virtio_write32(dev->common, VIRTIO_COMMON_DEVICE_FEATURE_SELECT, 1);
    offered |= (uint64_t)virtio_read32(dev->common, VIRTIO_COMMON_DEVICE_FEATURE) << 32;

    if ((offered & (1ULL << VIRTIO_F_VERSION_1)) != 0) {
        wanted |= 1ULL << VIRTIO_F_VERSION_1;
    }
    wanted |= extra_features & offered;

    virtio_write32(dev->common, VIRTIO_COMMON_DRIVER_FEATURE_SELECT, 0);
    virtio_write32(dev->common, VIRTIO_COMMON_DRIVER_FEATURE,
                   (uint32_t)(wanted & 0xFFFFFFFFu));
    virtio_write32(dev->common, VIRTIO_COMMON_DRIVER_FEATURE_SELECT, 1);
    virtio_write32(dev->common, VIRTIO_COMMON_DRIVER_FEATURE,
                   (uint32_t)(wanted >> 32));

    dev->status |= VIRTIO_STATUS_FEATURES_OK;
    virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, dev->status);
    if ((virtio_read8(dev->common, VIRTIO_COMMON_DEVICE_STATUS) &
         VIRTIO_STATUS_FEATURES_OK) == 0) {
        dev->status |= VIRTIO_STATUS_FAILED;
        virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, dev->status);
        return -1;
    }

    dev->negotiated_features = wanted;
    return 0;
}

int virtio_begin(struct virtio_dev *dev)
{
    return virtio_begin_features(dev, 0);
}

int virtio_finish(struct virtio_dev *dev)
{
    if (dev == 0 || dev->common == 0) {
        return -1;
    }

    dev->status |= VIRTIO_STATUS_DRIVER_OK;
    virtio_write8(dev->common, VIRTIO_COMMON_DEVICE_STATUS, dev->status);

    return 0;
}

int virtio_queue_setup(struct virtio_dev *dev, uint16_t index,
                       struct virtqueue *vq)
{
    uint16_t device_size;
    uint16_t size;
    size_t desc_bytes;
    size_t avail_bytes;
    size_t used_bytes;
    void *desc_memory;
    void *avail_memory;
    void *used_memory;

    if (dev == 0 || dev->common == 0 || vq == 0) {
        return -1;
    }

    virtio_write16(dev->common, VIRTIO_COMMON_QUEUE_SELECT, index);
    device_size = virtio_read16(dev->common, VIRTIO_COMMON_QUEUE_SIZE);
    if (device_size == 0) {
        return -1;
    }

    size = device_size;
    if (size > VIRTQ_MAX_SIZE) {
        size = VIRTQ_MAX_SIZE;
    }
    if ((size & (uint16_t)(size - 1u)) != 0) {
        size = lower_power_of_two(size);
    }
    if (size == 0) {
        return -1;
    }

    desc_bytes = (size_t)size * sizeof(struct virtq_desc);
    avail_bytes = (size_t)(6u + 2u * size);
    used_bytes = (size_t)(6u + 8u * size);

    desc_memory = kmalloc_aligned(desc_bytes, VMM_PAGE_SIZE);
    avail_memory = kmalloc_aligned(avail_bytes, VMM_PAGE_SIZE);
    used_memory = kmalloc_aligned(used_bytes, VMM_PAGE_SIZE);
    if (desc_memory == 0 || avail_memory == 0 || used_memory == 0) {
        return -1;
    }

    memset(desc_memory, 0, desc_bytes);
    memset(avail_memory, 0, avail_bytes);
    memset(used_memory, 0, used_bytes);

    memset(vq, 0, sizeof(*vq));
    vq->index = index;
    vq->size = size;
    vq->desc = (struct virtq_desc *)desc_memory;
    vq->avail_base = (uint8_t *)avail_memory;
    vq->used_base = (uint8_t *)used_memory;
    vq->avail_flags = (volatile uint16_t *)(vq->avail_base + 0);
    vq->avail_idx = (volatile uint16_t *)(vq->avail_base + 2);
    vq->avail_ring = (volatile uint16_t *)(vq->avail_base + 4);
    vq->used_flags = (volatile uint16_t *)(vq->used_base + 0);
    vq->used_idx = (volatile uint16_t *)(vq->used_base + 2);
    vq->used_ring = (struct virtq_used_elem *)(vq->used_base + 4);

    for (uint16_t slot = 0; slot < size; ++slot) {
        vq->desc[slot].next = (uint16_t)(slot + 1u);
        vq->desc[slot].flags = 0;
    }
    vq->desc[size - 1u].next = 0;
    vq->free_head = 0;
    vq->num_free = size;
    vq->last_used = 0;
    vq->pending_len = 0;

    virtio_write16(dev->common, VIRTIO_COMMON_QUEUE_SIZE, size);
    virtio_write64(dev->common, VIRTIO_COMMON_QUEUE_DESC,
                   (uint64_t)(uintptr_t)desc_memory);
    virtio_write64(dev->common, VIRTIO_COMMON_QUEUE_DRIVER,
                   (uint64_t)(uintptr_t)avail_memory);
    virtio_write64(dev->common, VIRTIO_COMMON_QUEUE_DEVICE,
                   (uint64_t)(uintptr_t)used_memory);
    virtio_write16(dev->common, VIRTIO_COMMON_QUEUE_ENABLE, 1);

    vq->notify_off = virtio_read16(dev->common,
                                   VIRTIO_COMMON_QUEUE_NOTIFY_OFF);
    vq->notify = dev->notify_base +
                 (uint64_t)vq->notify_off * dev->notify_off_multiplier;

    return 0;
}

static uint16_t virtqueue_pop_free(struct virtqueue *vq)
{
    uint16_t index;

    if (vq->num_free == 0) {
        return 0xFFFFu;
    }

    index = vq->free_head;
    vq->free_head = vq->desc[index].next;
    vq->num_free--;

    return index;
}

static void virtqueue_release(struct virtqueue *vq, uint16_t head,
                              uint16_t count)
{
    uint16_t index = head;

    for (uint16_t item = 0; item < count; ++item) {
        uint16_t next = vq->desc[index].next;

        vq->desc[index].next = vq->free_head;
        vq->free_head = index;
        vq->num_free++;
        index = next;
    }
}

int virtqueue_submit(struct virtqueue *vq, const struct virtq_buffer *buffers,
                     uint16_t count, uint16_t *head_out)
{
    uint16_t indices[VIRTQ_MAX_BUFFERS];
    uint16_t head;
    uint16_t avail_index;

    if (vq == 0 || buffers == 0 || head_out == 0 || count == 0 ||
        count > VIRTQ_MAX_BUFFERS || vq->num_free < count) {
        return -1;
    }

    for (uint16_t item = 0; item < count; ++item) {
        uint16_t index = virtqueue_pop_free(vq);

        if (index == 0xFFFFu) {
            if (item != 0) {
                virtqueue_release(vq, indices[0], item);
            }
            return -1;
        }
        indices[item] = index;
        vq->desc[index].addr = buffers[item].addr;
        vq->desc[index].len = buffers[item].len;
        vq->desc[index].flags = buffers[item].flags;
        vq->desc[index].next = 0;
    }

    for (uint16_t item = 0; item + 1u < count; ++item) {
        vq->desc[indices[item]].next = indices[item + 1u];
        vq->desc[indices[item]].flags |= VIRTQ_DESC_F_NEXT;
    }

    head = indices[0];
    vq->pending_len = count;

    memory_barrier();

    avail_index = *vq->avail_idx;
    vq->avail_ring[avail_index % vq->size] = head;
    memory_barrier();
    *vq->avail_idx = (uint16_t)(avail_index + 1u);
    memory_barrier();

    *vq->notify = vq->index;
    memory_barrier();

    *head_out = head;
    return 0;
}

int virtqueue_wait(struct virtqueue *vq, uint16_t head, uint16_t count,
                   uint32_t *len_out)
{
    if (vq == 0) {
        return -1;
    }

    for (uint64_t spin = 0; spin < VIRTIO_SPIN_LIMIT; ++spin) {
        if (*vq->used_idx != vq->last_used) {
            struct virtq_used_elem element;
            uint16_t slot;

            memory_barrier();
            slot = (uint16_t)(vq->last_used % vq->size);
            element = vq->used_ring[slot];
            vq->last_used++;

            if (element.id == head) {
                virtqueue_release(vq, head, count);
                if (len_out != 0) {
                    *len_out = element.len;
                }
                return 0;
            }
        }

        __asm__ volatile("pause");
    }

    return -1;
}

int virtqueue_poll(struct virtqueue *vq, uint16_t *head_out,
                   uint32_t *len_out)
{
    struct virtq_used_elem element;
    uint16_t slot;
    uint16_t index;
    uint16_t count = 0;

    if (vq == 0 || head_out == 0) {
        return -1;
    }

    if (*vq->used_idx == vq->last_used) {
        return 1;
    }

    memory_barrier();
    slot = (uint16_t)(vq->last_used % vq->size);
    element = vq->used_ring[slot];
    vq->last_used++;

    index = (uint16_t)element.id;
    while (count < vq->size) {
        count++;
        if ((vq->desc[index].flags & VIRTQ_DESC_F_NEXT) == 0) {
            break;
        }
        index = vq->desc[index].next;
    }

    virtqueue_release(vq, (uint16_t)element.id, count);
    *head_out = (uint16_t)element.id;
    if (len_out != 0) {
        *len_out = element.len;
    }

    return 0;
}

int virtio_send(struct virtqueue *vq, const struct virtq_buffer *buffers,
                uint16_t count, uint32_t *len_out)
{
    uint16_t head;

    if (virtqueue_submit(vq, buffers, count, &head) != 0) {
        return -1;
    }

    return virtqueue_wait(vq, head, count, len_out);
}
