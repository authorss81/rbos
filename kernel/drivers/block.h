#ifndef RBOS_DRIVERS_BLOCK_H
#define RBOS_DRIVERS_BLOCK_H

#include <stdint.h>

#define BLOCK_LOGICAL_SECTOR_SIZE 512u

int block_ready(void);
uint64_t block_capacity(void);
uint32_t block_sector_size(void);
uint32_t block_device_sector_size(void);
const char *block_backend(void);
int block_read(uint64_t lba, void *buffer, uint32_t sector_count);
int block_write(uint64_t lba, const void *buffer, uint32_t sector_count);
int block_flush(void);

#endif
