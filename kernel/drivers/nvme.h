#ifndef RBOS_DRIVERS_NVME_H
#define RBOS_DRIVERS_NVME_H

#include <stdint.h>

int nvme_probe(void);
int nvme_selftest(void);
int nvme_ready(void);
uint64_t nvme_capacity(void);
uint32_t nvme_sector_size(void);

#endif
