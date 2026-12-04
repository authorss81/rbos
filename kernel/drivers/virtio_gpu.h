#ifndef RBOS_DRIVERS_VIRTIO_GPU_H
#define RBOS_DRIVERS_VIRTIO_GPU_H

#include <stdint.h>

#define VIRTIO_GPU_FORMAT_B8G8R8A8_UNORM 1u
#define VIRTIO_GPU_RESOURCE_ID 0x52424431u

int virtio_gpu_probe(void);
int virtio_gpu_selftest(void);
int virtio_gpu_ready(void);
uint32_t virtio_gpu_width(void);
uint32_t virtio_gpu_height(void);

#endif
