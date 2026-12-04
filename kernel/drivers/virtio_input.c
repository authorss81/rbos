#include "virtio_input.h"
#include "memutil.h"
#include "pci.h"
#include "serial.h"
#include "virtio.h"

#define VIRTIO_ID_INPUT 18u

#define VIRTIO_INPUT_CFG_ID_NAME 0x01u
#define VIRTIO_INPUT_CFG_ID_SERIAL 0x02u
#define VIRTIO_INPUT_CFG_ID_DEVIDS 0x03u

#define VIRTIO_INPUT_CFG_DATA_OFFSET 0x08u
#define VIRTIO_INPUT_NAME_LENGTH 64u
#define VIRTIO_INPUT_QUEUE_SIZE 32u

struct virtio_input_state {
    struct virtio_dev device;
    struct virtqueue event_queue;
    struct virtio_input_event event_buffer;
    char name[VIRTIO_INPUT_NAME_LENGTH];
    uint16_t vendor;
    uint16_t product;
    uint16_t bustype;
    uint32_t events;
    uint8_t name_length;
    int event_posted;
    int ready;
};

static struct virtio_input_state input;

static uint8_t input_config_read8(uint8_t select, uint8_t subsel,
                                  uint16_t offset)
{
    virtio_write8(input.device.device_cfg, 0, select);
    virtio_write8(input.device.device_cfg, 1, subsel);

    return virtio_read8(input.device.device_cfg,
                        VIRTIO_INPUT_CFG_DATA_OFFSET + offset);
}

static void input_read_name(void)
{
    uint8_t size;
    uint32_t copied = 0;

    virtio_write8(input.device.device_cfg, 0, VIRTIO_INPUT_CFG_ID_NAME);
    virtio_write8(input.device.device_cfg, 1, 0);
    size = virtio_read8(input.device.device_cfg, 2);

    if (size > VIRTIO_INPUT_NAME_LENGTH - 1u) {
        size = VIRTIO_INPUT_NAME_LENGTH - 1u;
    }

    for (uint32_t index = 0; index < size; ++index) {
        uint8_t value = input_config_read8(VIRTIO_INPUT_CFG_ID_NAME, 0,
                                           (uint16_t)index);

        if (value == 0) {
            break;
        }
        input.name[copied++] = (char)value;
    }

    input.name[copied] = '\0';
    input.name_length = (uint8_t)copied;
}

static void input_read_ids(void)
{
    uint8_t size;

    virtio_write8(input.device.device_cfg, 0, VIRTIO_INPUT_CFG_ID_DEVIDS);
    virtio_write8(input.device.device_cfg, 1, 0);
    size = virtio_read8(input.device.device_cfg, 2);

    if (size >= 8u) {
        input.bustype = (uint16_t)input_config_read8(
            VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 0) |
            (uint16_t)((uint16_t)input_config_read8(
                VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 1) << 8);
        input.vendor = (uint16_t)input_config_read8(
            VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 2) |
            (uint16_t)((uint16_t)input_config_read8(
                VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 3) << 8);
        input.product = (uint16_t)input_config_read8(
            VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 4) |
            (uint16_t)((uint16_t)input_config_read8(
                VIRTIO_INPUT_CFG_ID_DEVIDS, 0, 5) << 8);
    }
}

static int input_post_event(void)
{
    struct virtq_buffer buffer;
    uint16_t head = 0;

    memset(&input.event_buffer, 0, sizeof(input.event_buffer));
    buffer.addr = (uint64_t)(uintptr_t)&input.event_buffer;
    buffer.len = (uint32_t)sizeof(input.event_buffer);
    buffer.flags = VIRTQ_DESC_F_WRITE;

    if (virtqueue_submit(&input.event_queue, &buffer, 1, &head) != 0) {
        return -1;
    }

    input.event_posted = 1;
    return 0;
}

int virtio_input_ready(void)
{
    return input.ready;
}

int virtio_input_probe(void)
{
    struct pci_device pci;

    input.ready = 0;
    input.event_posted = 0;
    input.events = 0;
    input.vendor = 0;
    input.product = 0;
    input.bustype = 0;
    memset(input.name, 0, sizeof(input.name));

    if (pci_find_virtio(VIRTIO_ID_INPUT, &pci) != 0) {
        return 1;
    }

    if (virtio_pci_init(&input.device, &pci) != 0) {
        return -1;
    }
    if (virtio_begin(&input.device) != 0) {
        return -1;
    }
    if (virtio_queue_setup(&input.device, 0, &input.event_queue) != 0) {
        return -1;
    }

    input_read_name();
    input_read_ids();

    if (virtio_finish(&input.device) != 0) {
        return -1;
    }

    if (input_post_event() != 0) {
        return -1;
    }

    input.ready = 1;
    return 0;
}

int virtio_input_poll_event(struct virtio_input_event *event)
{
    struct virtio_input_event decoded;
    uint16_t head = 0;
    uint32_t used_length = 0;
    int result;

    if (input.ready == 0 || event == 0) {
        return -1;
    }
    if (input.event_posted == 0) {
        if (input_post_event() != 0) {
            return -1;
        }
    }

    result = virtqueue_poll(&input.event_queue, &head, &used_length);
    if (result != 0) {
        return result;
    }

    if (used_length < sizeof(decoded)) {
        input.event_posted = 0;
        return 0;
    }

    decoded = input.event_buffer;
    input.event_posted = 0;
    input.events++;
    *event = decoded;

    if (input_post_event() != 0) {
        return -1;
    }

    return 1;
}

static void input_print_name(void)
{
    for (uint32_t index = 0; index < input.name_length; ++index) {
        char value = input.name[index];

        if (value < 0x20 || value > 0x7E) {
            value = '.';
        }
        serial_putc(value);
    }
}

int virtio_input_selftest(void)
{
    struct virtio_input_event event;
    int polled;

    if (input.ready == 0) {
        serial_puts("RBOS_L4_VIRTIO_INPUT_FAIL not_ready\n");
        return -1;
    }

    polled = virtio_input_poll_event(&event);

    serial_puts("RBOS_L4_VIRTIO_INPUT_OK NAME=");
    input_print_name();
    serial_puts(" BUSTYPE=");
    serial_write_hex(input.bustype);
    serial_puts(" VENDOR=");
    serial_write_hex(input.vendor);
    serial_puts(" PRODUCT=");
    serial_write_hex(input.product);
    serial_puts(" EVENTS=");
    serial_write_hex(input.events);
    serial_puts(" QUEUED=");
    serial_write_hex((uint64_t)(polled < 0 ? 0 : polled));
    serial_puts("\n");

    return 0;
}
