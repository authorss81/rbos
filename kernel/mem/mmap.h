#ifndef RBOS_MEM_MMAP_H
#define RBOS_MEM_MMAP_H

#include <stdint.h>
#include <stddef.h>

#define MMAP_PAGE_SIZE 4096ULL
#define MMAP_MAX_SPACES 8
#define MMAP_MAX_AREAS 16
#define MMAP_MAX_PAGES 64
#define MMAP_SWAP_SLOTS 64

#define MMAP_PROT_READ (1u << 0)
#define MMAP_PROT_WRITE (1u << 1)
#define MMAP_PROT_EXEC (1u << 2)
#define MMAP_MAP_ANONYMOUS (1u << 3)
#define MMAP_MAP_PRIVATE (1u << 4)

struct mmap_page {
    uint64_t phys;
    uint32_t swap_slot;
    uint8_t state;
    uint8_t writable;
};

struct mmap_area {
    int used;
    uint64_t base;
    uint32_t page_count;
    uint32_t flags;
    struct mmap_page pages[MMAP_MAX_PAGES];
};

struct mmap_space {
    int used;
    uint32_t id;
    uint64_t next_base;
    struct mmap_area areas[MMAP_MAX_AREAS];
};

struct mmap_stats {
    uint64_t demand_faults;
    uint64_t cow_faults;
    uint64_t reclaims;
    uint64_t swapins;
    uint64_t forks;
    uint64_t frames_shared;
    uint64_t spaces;
    uint64_t areas;
};

int mmap_init(void);
struct mmap_space *mmap_space_create(void);
int mmap_space_destroy(struct mmap_space *space);
int mmap_set_current_space(struct mmap_space *space);
void *mmap_anon(struct mmap_space *space, size_t length, uint32_t flags);
void *mmap_area_base(const struct mmap_space *space, uint32_t index);
int mmap_unmap(struct mmap_space *space, void *addr, size_t length);
int mmap_fork(struct mmap_space *parent, struct mmap_space *child);
int mmap_reclaim(struct mmap_space *space, void *addr,
                 uint32_t *swap_slot_out);
int mmap_handle_page_fault(uint64_t addr, uint64_t error_code);
const struct mmap_stats *mmap_get_stats(void);
int mmap_selftest(void);

#endif
