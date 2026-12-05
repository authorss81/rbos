#include "mmap.h"

#include "memutil.h"
#include "pmm.h"
#include "serial.h"
#include "vmm.h"

#define MMAP_PAGE_UNMAPPED 0u
#define MMAP_PAGE_PRESENT 1u
#define MMAP_PAGE_SWAPPED 2u

#define MMAP_SWAP_INVALID 0xFFFFFFFFu
#define MMAP_COW_SLOTS 1024u
#define MMAP_VIRTUAL_BASE 0x000000C000000000ULL
#define MMAP_VIRTUAL_LIMIT 0x0000010000000000ULL

#define MMAP_FAULT_PRESENT (1ULL << 0)
#define MMAP_FAULT_WRITE (1ULL << 1)

struct swap_slot {
    int used;
    uint64_t sequence;
    uint8_t data[MMAP_PAGE_SIZE];
};

struct cow_entry {
    int used;
    uint64_t phys;
    uint32_t refs;
};

static struct mmap_space spaces[MMAP_MAX_SPACES];
static struct swap_slot swap_slots[MMAP_SWAP_SLOTS];
static struct cow_entry cow_table[MMAP_COW_SLOTS];
static struct mmap_stats stats;
static uint64_t next_virtual = MMAP_VIRTUAL_BASE;
static uint64_t next_swap_sequence;
static uint32_t next_space_id = 1;
static int mmap_ready;

static uint64_t align_up_page(uint64_t value)
{
    return (value + MMAP_PAGE_SIZE - 1ULL) & ~(MMAP_PAGE_SIZE - 1ULL);
}

static int mmap_fail(const char *stage)
{
    serial_puts("RBOS_L2_MMAP_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    return -1;
}

static struct swap_slot *swap_slot_lookup(uint32_t index)
{
    if (index >= MMAP_SWAP_SLOTS) {
        return 0;
    }

    return &swap_slots[index];
}

static int swap_slot_alloc(uint32_t *slot_out)
{
    if (slot_out == 0) {
        return -1;
    }

    for (uint32_t index = 0; index < MMAP_SWAP_SLOTS; ++index) {
        if (swap_slots[index].used == 0) {
            swap_slots[index].used = 1;
            swap_slots[index].sequence = ++next_swap_sequence;
            memset(swap_slots[index].data, 0, MMAP_PAGE_SIZE);
            *slot_out = index;
            return 0;
        }
    }

    return -1;
}

static void swap_slot_free(uint32_t index)
{
    if (index < MMAP_SWAP_SLOTS) {
        swap_slots[index].used = 0;
    }
}

static struct cow_entry *cow_lookup(uint64_t phys)
{
    for (uint32_t index = 0; index < MMAP_COW_SLOTS; ++index) {
        if (cow_table[index].used != 0 && cow_table[index].phys == phys) {
            return &cow_table[index];
        }
    }

    return 0;
}

static uint32_t cow_refs(uint64_t phys)
{
    struct cow_entry *entry = cow_lookup(phys);

    return entry == 0 ? 0u : entry->refs;
}

static int cow_acquire(uint64_t phys)
{
    struct cow_entry *entry = cow_lookup(phys);

    if (entry != 0) {
        entry->refs++;
        return 0;
    }

    for (uint32_t index = 0; index < MMAP_COW_SLOTS; ++index) {
        if (cow_table[index].used == 0) {
            cow_table[index].used = 1;
            cow_table[index].phys = phys;
            cow_table[index].refs = 1;
            return 0;
        }
    }

    return -1;
}

static int cow_release(uint64_t phys)
{
    struct cow_entry *entry = cow_lookup(phys);

    if (entry == 0) {
        return pmm_free_frame(phys);
    }

    if (entry->refs > 1) {
        entry->refs--;
        return 0;
    }

    entry->used = 0;
    entry->refs = 0;
    entry->phys = 0;

    return pmm_free_frame(phys);
}

static int area_has_pages(const struct mmap_area *area)
{
    for (uint32_t index = 0; index < area->page_count; ++index) {
        if (area->pages[index].state != MMAP_PAGE_UNMAPPED) {
            return 1;
        }
    }

    return 0;
}

static int space_has_areas(const struct mmap_space *space)
{
    for (uint32_t index = 0; index < MMAP_MAX_AREAS; ++index) {
        if (space->areas[index].used != 0) {
            return 1;
        }
    }

    return 0;
}

static int resolve_address(uint64_t addr, struct mmap_space **space_out,
                           struct mmap_area **area_out, uint32_t *page_out)
{
    for (uint32_t space_index = 0; space_index < MMAP_MAX_SPACES;
         ++space_index) {
        struct mmap_space *space = &spaces[space_index];

        if (space->used == 0) {
            continue;
        }

        for (uint32_t area_index = 0; area_index < MMAP_MAX_AREAS;
             ++area_index) {
            struct mmap_area *area = &space->areas[area_index];
            uint64_t end;

            if (area->used == 0 || area->page_count == 0) {
                continue;
            }

            end = area->base + (uint64_t)area->page_count * MMAP_PAGE_SIZE;
            if (addr < area->base || addr >= end) {
                continue;
            }

            if (space_out != 0) {
                *space_out = space;
            }
            if (area_out != 0) {
                *area_out = area;
            }
            if (page_out != 0) {
                *page_out = (uint32_t)((addr - area->base) / MMAP_PAGE_SIZE);
            }
            return 1;
        }
    }

    return 0;
}

static int release_page(struct mmap_area *area, uint32_t index, uint64_t virt)
{
    struct mmap_page *page = &area->pages[index];

    if (page->state == MMAP_PAGE_PRESENT) {
        (void)vmm_unmap_page(virt);
        (void)cow_release(page->phys);
    } else if (page->state == MMAP_PAGE_SWAPPED) {
        swap_slot_free(page->swap_slot);
    }

    page->state = MMAP_PAGE_UNMAPPED;
    page->writable = 0;
    page->phys = 0;
    page->swap_slot = MMAP_SWAP_INVALID;
    return 0;
}

static uint64_t page_protection(uint32_t area_flags)
{
    uint64_t flags = VMM_FLAG_USER;

    if ((area_flags & MMAP_PROT_WRITE) != 0) {
        flags |= VMM_FLAG_WRITABLE;
    }

    return flags;
}

static int map_demand_page(struct mmap_area *area, uint32_t index,
                           uint64_t virt)
{
    struct mmap_page *page = &area->pages[index];
    uint64_t phys = pmm_alloc_frame();
    uint64_t flags = page_protection(area->flags);

    if (phys == 0) {
        return mmap_fail("frame_alloc");
    }

    memset((void *)(uintptr_t)phys, 0, MMAP_PAGE_SIZE);

    if (vmm_map_page(virt, phys, flags) != 0) {
        (void)pmm_free_frame(phys);
        return mmap_fail("demand_map");
    }
    if (cow_acquire(phys) != 0) {
        (void)vmm_unmap_page(virt);
        (void)pmm_free_frame(phys);
        return mmap_fail("cow_track");
    }

    page->state = MMAP_PAGE_PRESENT;
    page->phys = phys;
    page->swap_slot = MMAP_SWAP_INVALID;
    page->writable = (uint8_t)((area->flags & MMAP_PROT_WRITE) != 0);
    stats.demand_faults++;
    return 0;
}

static int swap_in_page(struct mmap_area *area, uint32_t index, uint64_t virt)
{
    struct mmap_page *page = &area->pages[index];
    struct swap_slot *slot = swap_slot_lookup(page->swap_slot);
    uint64_t phys;
    uint64_t flags = page_protection(area->flags);

    if (slot == 0 || slot->used == 0) {
        return mmap_fail("swap_slot");
    }

    phys = pmm_alloc_frame();
    if (phys == 0) {
        return mmap_fail("swap_frame");
    }

    memcpy((void *)(uintptr_t)phys, slot->data, MMAP_PAGE_SIZE);

    if (vmm_map_page(virt, phys, flags) != 0) {
        (void)pmm_free_frame(phys);
        return mmap_fail("swap_map");
    }
    if (cow_acquire(phys) != 0) {
        (void)vmm_unmap_page(virt);
        (void)pmm_free_frame(phys);
        return mmap_fail("swap_cow");
    }

    swap_slot_free(page->swap_slot);
    page->state = MMAP_PAGE_PRESENT;
    page->phys = phys;
    page->swap_slot = MMAP_SWAP_INVALID;
    page->writable = (uint8_t)((area->flags & MMAP_PROT_WRITE) != 0);
    stats.swapins++;
    return 0;
}

static int cow_fault_page(struct mmap_area *area, uint32_t index, uint64_t virt)
{
    struct mmap_page *page = &area->pages[index];
    uint64_t old_phys = page->phys;
    uint64_t flags = page_protection(area->flags);

    if (cow_refs(old_phys) > 1) {
        uint64_t new_phys = pmm_alloc_frame();

        if (new_phys == 0) {
            return mmap_fail("cow_frame");
        }

        memcpy((void *)(uintptr_t)new_phys, (void *)(uintptr_t)old_phys,
               MMAP_PAGE_SIZE);

        (void)vmm_unmap_page(virt);
        if (vmm_map_page(virt, new_phys, flags) != 0) {
            (void)pmm_free_frame(new_phys);
            return mmap_fail("cow_map");
        }
        if (cow_acquire(new_phys) != 0) {
            (void)vmm_unmap_page(virt);
            (void)pmm_free_frame(new_phys);
            return mmap_fail("cow_track");
        }

        (void)cow_release(old_phys);
        page->phys = new_phys;
    } else {
        if (vmm_protect_page(virt, flags) != 0) {
            return mmap_fail("cow_protect");
        }
    }

    page->writable = 1;
    stats.cow_faults++;
    return 0;
}

int mmap_init(void)
{
    memset(spaces, 0, sizeof(spaces));
    memset(swap_slots, 0, sizeof(swap_slots));
    memset(cow_table, 0, sizeof(cow_table));
    memset(&stats, 0, sizeof(stats));

    next_virtual = MMAP_VIRTUAL_BASE;
    next_swap_sequence = 0;
    next_space_id = 1;
    mmap_ready = 1;

    return 0;
}

struct mmap_space *mmap_space_create(void)
{
    if (mmap_ready == 0) {
        return 0;
    }

    for (uint32_t index = 0; index < MMAP_MAX_SPACES; ++index) {
        if (spaces[index].used == 0) {
            memset(&spaces[index], 0, sizeof(spaces[index]));
            spaces[index].used = 1;
            spaces[index].id = next_space_id++;
            spaces[index].next_base = 0;
            stats.spaces++;
            return &spaces[index];
        }
    }

    return 0;
}

int mmap_space_destroy(struct mmap_space *space)
{
    if (space == 0 || space->used == 0) {
        return -1;
    }

    for (uint32_t area_index = 0; area_index < MMAP_MAX_AREAS; ++area_index) {
        struct mmap_area *area = &space->areas[area_index];

        if (area->used == 0) {
            continue;
        }

        for (uint32_t page_index = 0; page_index < area->page_count; ++page_index) {
            uint64_t virt = area->base +
                            (uint64_t)page_index * MMAP_PAGE_SIZE;

            (void)release_page(area, page_index, virt);
        }

        area->used = 0;
    }

    memset(space, 0, sizeof(*space));
    stats.spaces--;
    return 0;
}

void *mmap_anon(struct mmap_space *space, size_t length, uint32_t flags)
{
    uint64_t pages;
    uint64_t span;
    uint64_t base;
    struct mmap_area *area = 0;

    if (mmap_ready == 0 || space == 0 || space->used == 0 || length == 0) {
        return 0;
    }
    if ((flags & MMAP_MAP_ANONYMOUS) == 0) {
        return 0;
    }

    pages = ((uint64_t)length + MMAP_PAGE_SIZE - 1ULL) / MMAP_PAGE_SIZE;
    if (pages == 0 || pages > MMAP_MAX_PAGES) {
        return 0;
    }

    for (uint32_t index = 0; index < MMAP_MAX_AREAS; ++index) {
        if (space->areas[index].used == 0) {
            area = &space->areas[index];
            break;
        }
    }

    if (area == 0) {
        return 0;
    }

    span = pages * MMAP_PAGE_SIZE;
    base = align_up_page(next_virtual);
    if (base < MMAP_VIRTUAL_BASE || base > MMAP_VIRTUAL_LIMIT) {
        return 0;
    }
    if (span > MMAP_VIRTUAL_LIMIT - base) {
        return 0;
    }

    next_virtual = base + span;

    memset(area, 0, sizeof(*area));
    area->used = 1;
    area->base = base;
    area->page_count = (uint32_t)pages;
    area->flags = flags;

    for (uint32_t index = 0; index < area->page_count; ++index) {
        area->pages[index].state = MMAP_PAGE_UNMAPPED;
        area->pages[index].swap_slot = MMAP_SWAP_INVALID;
    }

    space->next_base = next_virtual;
    stats.areas++;

    return (void *)(uintptr_t)base;
}

void *mmap_area_base(const struct mmap_space *space, uint32_t index)
{
    if (space == 0 || space->used == 0 || index >= MMAP_MAX_AREAS) {
        return 0;
    }
    if (space->areas[index].used == 0) {
        return 0;
    }

    return (void *)(uintptr_t)space->areas[index].base;
}

int mmap_unmap(struct mmap_space *space, void *addr, size_t length)
{
    uint64_t start;
    uint64_t end;

    if (space == 0 || space->used == 0 || addr == 0 || length == 0) {
        return -1;
    }

    start = (uint64_t)(uintptr_t)addr & ~(MMAP_PAGE_SIZE - 1ULL);
    end = align_up_page((uint64_t)(uintptr_t)addr + (uint64_t)length);
    if (end <= start) {
        return -1;
    }

    for (uint64_t virt = start; virt < end; virt += MMAP_PAGE_SIZE) {
        struct mmap_space *resolved_space = 0;
        struct mmap_area *area = 0;
        uint32_t page_index = 0;

        if (resolve_address(virt, &resolved_space, &area, &page_index) == 0 ||
            resolved_space != space) {
            return -1;
        }

        (void)release_page(area, page_index, virt);
    }

    for (uint32_t area_index = 0; area_index < MMAP_MAX_AREAS; ++area_index) {
        struct mmap_area *area = &space->areas[area_index];

        if (area->used != 0 && area_has_pages(area) == 0) {
            area->used = 0;
        }
    }

    return 0;
}

int mmap_fork(struct mmap_space *parent, struct mmap_space *child)
{
    if (parent == 0 || child == 0 || parent->used == 0 || child->used == 0 ||
        parent == child || space_has_areas(child) != 0) {
        return -1;
    }

    for (uint32_t area_index = 0; area_index < MMAP_MAX_AREAS; ++area_index) {
        struct mmap_area *source = &parent->areas[area_index];
        struct mmap_area *target;
        uint64_t span;
        uint64_t base;

        if (source->used == 0) {
            continue;
        }

        target = &child->areas[area_index];
        if (target->used != 0) {
            (void)mmap_space_destroy(child);
            return -1;
        }

        span = (uint64_t)source->page_count * MMAP_PAGE_SIZE;
        base = align_up_page(next_virtual);
        if (base < MMAP_VIRTUAL_BASE || base > MMAP_VIRTUAL_LIMIT ||
            span > MMAP_VIRTUAL_LIMIT - base) {
            (void)mmap_space_destroy(child);
            return -1;
        }
        next_virtual = base + span;

        memset(target, 0, sizeof(*target));
        target->used = 1;
        target->base = base;
        target->page_count = source->page_count;
        target->flags = source->flags;

        for (uint32_t page_index = 0; page_index < source->page_count;
             ++page_index) {
            struct mmap_page *source_page = &source->pages[page_index];
            struct mmap_page *target_page = &target->pages[page_index];
            uint64_t source_virt = source->base +
                                   (uint64_t)page_index * MMAP_PAGE_SIZE;
            uint64_t target_virt = base +
                                   (uint64_t)page_index * MMAP_PAGE_SIZE;

            target_page->swap_slot = MMAP_SWAP_INVALID;

            if (source_page->state == MMAP_PAGE_UNMAPPED) {
                target_page->state = MMAP_PAGE_UNMAPPED;
                continue;
            }

            if (source_page->state == MMAP_PAGE_SWAPPED) {
                uint32_t slot = 0;
                struct swap_slot *source_slot =
                    swap_slot_lookup(source_page->swap_slot);

                if (source_slot == 0 || source_slot->used == 0 ||
                    swap_slot_alloc(&slot) != 0) {
                    (void)mmap_space_destroy(child);
                    return -1;
                }

                memcpy(swap_slots[slot].data, source_slot->data,
                       MMAP_PAGE_SIZE);
                target_page->state = MMAP_PAGE_SWAPPED;
                target_page->swap_slot = slot;
                continue;
            }

            if (vmm_protect_page(source_virt, VMM_FLAG_USER) != 0) {
                (void)mmap_space_destroy(child);
                return -1;
            }
            if (vmm_map_page(target_virt, source_page->phys,
                             VMM_FLAG_USER) != 0) {
                (void)mmap_space_destroy(child);
                return -1;
            }
            if (cow_acquire(source_page->phys) != 0) {
                (void)vmm_unmap_page(target_virt);
                (void)mmap_space_destroy(child);
                return -1;
            }

            source_page->writable = 0;
            target_page->state = MMAP_PAGE_PRESENT;
            target_page->phys = source_page->phys;
            target_page->writable = 0;
            stats.frames_shared++;
        }
    }

    child->next_base = next_virtual;
    stats.forks++;
    return 0;
}

int mmap_reclaim(struct mmap_space *space, void *addr, uint32_t *swap_slot_out)
{
    struct mmap_space *resolved_space = 0;
    struct mmap_area *area = 0;
    uint32_t page_index = 0;
    struct mmap_page *page;
    struct swap_slot *slot;
    uint32_t slot_index = 0;
    uint64_t virt;

    if (space == 0 || space->used == 0 || addr == 0) {
        return -1;
    }
    if (resolve_address((uint64_t)(uintptr_t)addr, &resolved_space, &area,
                        &page_index) == 0 ||
        resolved_space != space) {
        return -1;
    }

    page = &area->pages[page_index];
    if (page->state != MMAP_PAGE_PRESENT) {
        return -1;
    }

    if (swap_slot_alloc(&slot_index) != 0) {
        return mmap_fail("swap_full");
    }

    slot = swap_slot_lookup(slot_index);
    if (slot == 0) {
        return -1;
    }

    memcpy(slot->data, (void *)(uintptr_t)page->phys, MMAP_PAGE_SIZE);

    virt = area->base + (uint64_t)page_index * MMAP_PAGE_SIZE;
    (void)vmm_unmap_page(virt);
    (void)cow_release(page->phys);

    page->state = MMAP_PAGE_SWAPPED;
    page->phys = 0;
    page->writable = 0;
    page->swap_slot = slot_index;
    stats.reclaims++;

    if (swap_slot_out != 0) {
        *swap_slot_out = slot_index;
    }

    return 0;
}

int mmap_handle_page_fault(uint64_t addr, uint64_t error_code)
{
    struct mmap_space *space = 0;
    struct mmap_area *area = 0;
    struct mmap_page *page;
    uint32_t page_index = 0;
    uint64_t virt;
    int writable;

    if (mmap_ready == 0) {
        return -1;
    }
    if (resolve_address(addr, &space, &area, &page_index) == 0) {
        return -1;
    }

    page = &area->pages[page_index];
    writable = (area->flags & MMAP_PROT_WRITE) != 0;

    if ((error_code & MMAP_FAULT_WRITE) != 0 && writable == 0) {
        return -1;
    }

    virt = area->base + (uint64_t)page_index * MMAP_PAGE_SIZE;

    if ((error_code & MMAP_FAULT_PRESENT) == 0) {
        if (page->state == MMAP_PAGE_UNMAPPED) {
            return map_demand_page(area, page_index, virt);
        }
        if (page->state == MMAP_PAGE_SWAPPED) {
            return swap_in_page(area, page_index, virt);
        }
        return -1;
    }

    if ((error_code & MMAP_FAULT_WRITE) != 0 && page->writable == 0) {
        return cow_fault_page(area, page_index, virt);
    }

    return -1;
}

const struct mmap_stats *mmap_get_stats(void)
{
    return &stats;
}

static int mmap_test_demand(void)
{
    struct mmap_space *space = mmap_space_create();
    volatile uint64_t *window;
    uint64_t before;
    uint64_t phys = 0;

    if (space == 0) {
        return mmap_fail("demand_space");
    }

    before = pmm_free_frames();
    window = (volatile uint64_t *)mmap_anon(space, 2 * MMAP_PAGE_SIZE,
                                            MMAP_PROT_READ |
                                                MMAP_PROT_WRITE |
                                                MMAP_MAP_ANONYMOUS |
                                                MMAP_MAP_PRIVATE);
    if (window == 0) {
        return mmap_fail("demand_map");
    }
    if ((((uintptr_t)window) % MMAP_PAGE_SIZE) != 0) {
        return mmap_fail("demand_align");
    }
    if (vmm_translate((uint64_t)(uintptr_t)window, &phys) != 0) {
        return mmap_fail("demand_eager");
    }

    if (window[0] != 0ULL ||
        window[MMAP_PAGE_SIZE / sizeof(uint64_t)] != 0ULL) {
        return mmap_fail("demand_zero");
    }
    if (before < pmm_free_frames() + 2ULL) {
        return mmap_fail("demand_frames");
    }

    window[0] = 0x1122334455667788ULL;
    window[MMAP_PAGE_SIZE / sizeof(uint64_t)] = 0x8877665544332211ULL;

    if (window[0] != 0x1122334455667788ULL ||
        window[MMAP_PAGE_SIZE / sizeof(uint64_t)] != 0x8877665544332211ULL) {
        return mmap_fail("demand_data");
    }
    if (vmm_translate((uint64_t)(uintptr_t)window, &phys) == 0) {
        return mmap_fail("demand_present");
    }

    serial_puts("RBOS_L2_MMAP_DEMAND_OK PAGES=2\n");

    if (mmap_space_destroy(space) != 0) {
        return mmap_fail("demand_destroy");
    }

    return 0;
}

static int mmap_test_cow(void)
{
    struct mmap_space *parent = mmap_space_create();
    struct mmap_space *child = mmap_space_create();
    volatile uint64_t *parent_window;
    volatile uint64_t *child_window;
    uint64_t parent_phys = 0;
    uint64_t child_phys = 0;
    uint64_t split_phys = 0;
    uint64_t child_split_phys = 0;

    if (parent == 0 || child == 0) {
        return mmap_fail("cow_space");
    }

    parent_window = (volatile uint64_t *)mmap_anon(parent, MMAP_PAGE_SIZE,
                                                   MMAP_PROT_READ |
                                                       MMAP_PROT_WRITE |
                                                       MMAP_MAP_ANONYMOUS |
                                                       MMAP_MAP_PRIVATE);
    if (parent_window == 0) {
        return mmap_fail("cow_map");
    }

    parent_window[0] = 0xAAAAAAAAAAAAAAAAULL;
    if (vmm_translate((uint64_t)(uintptr_t)parent_window, &parent_phys) == 0) {
        return mmap_fail("cow_parent_map");
    }

    if (mmap_fork(parent, child) != 0) {
        return mmap_fail("cow_fork");
    }

    child_window = (volatile uint64_t *)mmap_area_base(child, 0);
    if (child_window == 0) {
        return mmap_fail("cow_child_base");
    }
    if (vmm_translate((uint64_t)(uintptr_t)child_window, &child_phys) == 0 ||
        child_phys != parent_phys) {
        return mmap_fail("cow_share");
    }
    if (child_window[0] != 0xAAAAAAAAAAAAAAAAULL) {
        return mmap_fail("cow_fork_data");
    }

    parent_window[0] = 0xBBBBBBBBBBBBBBBBULL;

    if (vmm_translate((uint64_t)(uintptr_t)parent_window, &split_phys) == 0 ||
        split_phys == parent_phys) {
        return mmap_fail("cow_parent_split");
    }
    if (vmm_translate((uint64_t)(uintptr_t)child_window, &child_phys) == 0 ||
        child_phys != parent_phys) {
        return mmap_fail("cow_child_share");
    }
    if (parent_window[0] != 0xBBBBBBBBBBBBBBBBULL ||
        child_window[0] != 0xAAAAAAAAAAAAAAAAULL) {
        return mmap_fail("cow_isolate");
    }

    child_window[0] = 0xCCCCCCCCCCCCCCCCULL;
    if (vmm_translate((uint64_t)(uintptr_t)child_window, &child_split_phys) ==
            0 ||
        child_split_phys == split_phys) {
        return mmap_fail("cow_child_split");
    }
    if (child_window[0] != 0xCCCCCCCCCCCCCCCCULL ||
        parent_window[0] != 0xBBBBBBBBBBBBBBBBULL) {
        return mmap_fail("cow_child_isolate");
    }

    serial_puts("RBOS_L2_MMAP_COW_OK PARENT=");
    serial_write_hex(split_phys);
    serial_puts(" CHILD=");
    serial_write_hex(child_split_phys);
    serial_puts("\n");

    if (mmap_space_destroy(child) != 0 || mmap_space_destroy(parent) != 0) {
        return mmap_fail("cow_destroy");
    }

    return 0;
}

static int mmap_test_swap(void)
{
    struct mmap_space *space = mmap_space_create();
    volatile uint64_t *window;
    uint64_t phys = 0;
    uint64_t before;
    uint32_t slot = 0;

    if (space == 0) {
        return mmap_fail("swap_space");
    }

    window = (volatile uint64_t *)mmap_anon(space, MMAP_PAGE_SIZE,
                                            MMAP_PROT_READ |
                                                MMAP_PROT_WRITE |
                                                MMAP_MAP_ANONYMOUS |
                                                MMAP_MAP_PRIVATE);
    if (window == 0) {
        return mmap_fail("swap_map");
    }

    window[0] = 0x5A5A5A5A5A5A5A5AULL;
    if (vmm_translate((uint64_t)(uintptr_t)window, &phys) == 0) {
        return mmap_fail("swap_map_present");
    }

    before = pmm_free_frames();
    if (mmap_reclaim(space, (void *)(uintptr_t)window, &slot) != 0) {
        return mmap_fail("swap_reclaim");
    }
    if (vmm_translate((uint64_t)(uintptr_t)window, &phys) != 0) {
        return mmap_fail("swap_still_present");
    }
    if (pmm_free_frames() != before + 1ULL) {
        return mmap_fail("swap_frame_release");
    }

    if (window[0] != 0x5A5A5A5A5A5A5A5AULL) {
        return mmap_fail("swap_data");
    }
    if (vmm_translate((uint64_t)(uintptr_t)window, &phys) == 0) {
        return mmap_fail("swap_reinstate");
    }
    if (pmm_free_frames() != before) {
        return mmap_fail("swap_frame_account");
    }

    serial_puts("RBOS_L2_MMAP_SWAP_OK SLOT=");
    serial_write_hex((uint64_t)slot);
    serial_puts("\n");

    if (mmap_space_destroy(space) != 0) {
        return mmap_fail("swap_destroy");
    }

    return 0;
}

int mmap_selftest(void)
{
    if (mmap_ready == 0 && mmap_init() != 0) {
        return mmap_fail("init");
    }

    if (mmap_test_demand() != 0) {
        return -1;
    }
    if (mmap_test_cow() != 0) {
        return -1;
    }
    if (mmap_test_swap() != 0) {
        return -1;
    }

    serial_puts("RBOS_L2_MMAP_SELFTEST_OK DEMAND=");
    serial_write_hex(stats.demand_faults);
    serial_puts(" COW=");
    serial_write_hex(stats.cow_faults);
    serial_puts(" RECLAIM=");
    serial_write_hex(stats.reclaims);
    serial_puts(" SWAPIN=");
    serial_write_hex(stats.swapins);
    serial_puts("\n");

    return 0;
}
