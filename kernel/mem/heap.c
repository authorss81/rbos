#include "heap.h"
#include "pmm.h"
#include "memutil.h"

#define HEAP_ALIGNMENT 16

static uintptr_t heap_base;
static size_t heap_size;
static size_t heap_used;
static size_t heap_peak;
static int heap_ready;

int heap_init(size_t bytes)
{
    if (bytes == 0) {
        return -1;
    }

    size_t frames = (bytes + PMM_PAGE_SIZE - 1ULL) / PMM_PAGE_SIZE;
    uint64_t phys = 0;

    if (pmm_alloc_contiguous(frames, &phys) != 0) {
        return -1;
    }

    heap_base = (uintptr_t)phys;
    heap_size = frames * PMM_PAGE_SIZE;
    heap_used = 0;
    heap_peak = 0;
    heap_ready = 1;

    return 0;
}

void *kmalloc_aligned(size_t size, size_t alignment)
{
    if (heap_ready == 0) {
        return 0;
    }
    if (alignment < 1) {
        alignment = 1;
    }
    if ((alignment & (alignment - 1)) != 0) {
        return 0;
    }

    uintptr_t mask = (uintptr_t)(alignment - 1);
    uintptr_t start = (heap_base + heap_used + mask) & ~mask;

    if (start < heap_base) {
        return 0;
    }

    size_t offset = (size_t)(start - heap_base);
    if (offset > heap_size) {
        return 0;
    }
    if (size > heap_size - offset) {
        return 0;
    }

    heap_used = offset + size;
    if (heap_used > heap_peak) {
        heap_peak = heap_used;
    }

    return (void *)start;
}

void *kmalloc(size_t size)
{
    return kmalloc_aligned(size, HEAP_ALIGNMENT);
}

void *kzalloc(size_t size)
{
    void *memory = kmalloc(size);

    if (memory != 0) {
        memset(memory, 0, size);
    }

    return memory;
}

size_t heap_free_space(void)
{
    if (heap_ready == 0) {
        return 0;
    }

    return heap_size - heap_used;
}

size_t heap_used_bytes(void)
{
    return heap_used;
}

size_t heap_peak_bytes(void)
{
    return heap_peak;
}
