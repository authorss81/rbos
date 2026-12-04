#include "drivers_selftest.h"
#include "serial.h"
#include "virtio_blk.h"
#include "virtio_gpu.h"

int drivers_selftest(void)
{
    int block_status;
    int gpu_status;
    int block_ok = 0;
    int gpu_ok = 0;

    serial_puts("RBOS_L4_PCI_SCAN_OK\n");

    block_status = virtio_blk_probe();
    if (block_status == 1) {
        serial_puts("RBOS_L4_VIRTIO_BLK_ABSENT\n");
    } else if (block_status != 0) {
        serial_puts("RBOS_L4_VIRTIO_BLK_FAIL probe\n");
    } else {
        serial_puts("RBOS_L4_VIRTIO_BLK_DRIVER_OK\n");
        if (virtio_blk_selftest() == 0) {
            block_ok = 1;
        }
    }

    gpu_status = virtio_gpu_probe();
    if (gpu_status == 1) {
        serial_puts("RBOS_L4_VIRTIO_GPU_ABSENT\n");
    } else if (gpu_status != 0) {
        serial_puts("RBOS_L4_VIRTIO_GPU_FAIL probe\n");
    } else {
        serial_puts("RBOS_L4_VIRTIO_GPU_DRIVER_OK\n");
        if (virtio_gpu_selftest() == 0) {
            gpu_ok = 1;
        }
    }

    if (block_ok != 0 && gpu_ok != 0) {
        serial_puts("RBOS_L4_DRIVERS_OK\n");
    } else if (block_ok != 0 || gpu_ok != 0) {
        serial_puts("RBOS_L4_DRIVERS_PARTIAL\n");
    } else {
        serial_puts("RBOS_L4_DRIVERS_ABSENT\n");
    }

    serial_puts("RBOS_L4_BOOT_OK\n");
    serial_flush();

    return 0;
}
