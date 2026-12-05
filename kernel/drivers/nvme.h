#ifndef RBOS_DRIVERS_NVME_H
#define RBOS_DRIVERS_NVME_H

#include <stdint.h>

#define NVME_SECTOR_SIZE 512u

int nvme_probe(void);
int nvme_selftest(void);
int nvme_ready(void);
uint64_t nvme_capacity(void);
uint32_t nvme_sector_size(void);
uint32_t nvme_queue_count(void);
int nvme_read(uint64_t lba, void *buffer, uint32_t block_count);
int nvme_write(uint64_t lba, const void *buffer, uint32_t block_count);
int nvme_flush(void);

#endif
