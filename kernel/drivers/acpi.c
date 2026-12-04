#include "acpi.h"
#include "io.h"
#include "serial.h"

#define ACPI_RSDP_SIGNATURE "RSD PTR "
#define ACPI_RSDT_SIGNATURE "RSDT"
#define ACPI_XSDT_SIGNATURE "XSDT"
#define ACPI_FADT_SIGNATURE "FACP"
#define ACPI_DSDT_SIGNATURE "DSDT"

#define ACPI_RSDP_V1_LENGTH 20u
#define ACPI_RSDP_V2_LENGTH 36u
#define ACPI_TABLE_HEADER_LENGTH 36u

#define ACPI_FADT_SMI_CMD 0x30u
#define ACPI_FADT_ACPI_ENABLE 0x34u
#define ACPI_FADT_DSDT 0x28u
#define ACPI_FADT_PM1A_CNT 0x40u
#define ACPI_FADT_PM1B_CNT 0x44u
#define ACPI_FADT_X_DSDT 0x140u

#define ACPI_PM1_CNT_SCI_EN 0x0001u
#define ACPI_PM1_CNT_SLP_EN 0x2000u
#define ACPI_SLP_TYP_SHIFT 10u
#define ACPI_DEFAULT_S5_TYPE 5u

struct acpi_state {
    uint64_t rsdp_address;
    uint64_t fadt_address;
    uint64_t dsdt_address;
    uint16_t pm1a_cnt;
    uint16_t pm1b_cnt;
    uint8_t smi_cmd;
    uint8_t acpi_enable;
    uint8_t slp_typa;
    uint8_t slp_typb;
    int ready;
};

static struct acpi_state acpi;

static __attribute__((noinline)) uint8_t read_u8(uint64_t address)
{
    return *(const volatile uint8_t *)(uintptr_t)address;
}

static __attribute__((noinline)) uint16_t read_u16(uint64_t address)
{
    return *(const volatile uint16_t *)(uintptr_t)address;
}

static __attribute__((noinline)) uint32_t read_u32(uint64_t address)
{
    return *(const volatile uint32_t *)(uintptr_t)address;
}

static __attribute__((noinline)) uint64_t read_u64(uint64_t address)
{
    uint64_t low = read_u32(address);
    uint64_t high = read_u32(address + 4u);

    return low | (high << 32);
}

static int signature_equals(uint64_t address, const char *signature)
{
    for (uint32_t index = 0; index < 4; ++index) {
        if (read_u8(address + index) != (uint8_t)signature[index]) {
            return 0;
        }
    }

    return 1;
}

static int checksum_ok(uint64_t address, uint32_t length)
{
    uint8_t sum = 0;

    if (length == 0 || length > 1024u * 1024u) {
        return 0;
    }

    for (uint32_t index = 0; index < length; ++index) {
        sum = (uint8_t)(sum + read_u8(address + index));
    }

    return sum == 0;
}

static int rsdp_valid(uint64_t address)
{
    uint8_t revision;
    uint32_t length;

    if (signature_equals(address, ACPI_RSDP_SIGNATURE) == 0) {
        return 0;
    }
    if (checksum_ok(address, ACPI_RSDP_V1_LENGTH) == 0) {
        return 0;
    }

    revision = read_u8(address + 15u);
    if (revision >= 2u) {
        length = read_u32(address + 20u);
        if (length < ACPI_RSDP_V2_LENGTH || length > 4096u) {
            return 0;
        }
        if (checksum_ok(address, length) == 0) {
            return 0;
        }
    }

    return 1;
}

static uint64_t scan_for_rsdp(uint64_t start, uint64_t end)
{
    for (uint64_t address = start; address + ACPI_RSDP_V1_LENGTH <= end;
         address += 16u) {
        if (rsdp_valid(address) != 0) {
            return address;
        }
    }

    return 0;
}

static uint64_t find_rsdp(void)
{
    uint64_t ebda;
    uint64_t address;

    ebda = (uint64_t)read_u16(0x40Eu) << 4;
    if (ebda >= 0x400u && ebda < 0xA0000u) {
        address = scan_for_rsdp(ebda, ebda + 1024u);
        if (address != 0) {
            return address;
        }
    }

    return scan_for_rsdp(0xE0000u, 0x100000u);
}

static uint64_t find_table(uint64_t root, const char *signature)
{
    uint32_t length;
    uint32_t entries;
    uint32_t entry_size;

    if (root == 0 || signature_equals(root, ACPI_RSDT_SIGNATURE) == 0) {
        if (root == 0 || signature_equals(root, ACPI_XSDT_SIGNATURE) == 0) {
            return 0;
        }
    }

    length = read_u32(root + 4u);
    if (length < ACPI_TABLE_HEADER_LENGTH || length > 1024u * 1024u) {
        return 0;
    }
    if (checksum_ok(root, length) == 0) {
        return 0;
    }

    entry_size = signature_equals(root, ACPI_XSDT_SIGNATURE) ? 8u : 4u;
    entries = (length - ACPI_TABLE_HEADER_LENGTH) / entry_size;

    for (uint32_t index = 0; index < entries; ++index) {
        uint64_t entry_address = root + ACPI_TABLE_HEADER_LENGTH +
                                 (uint64_t)index * entry_size;
        uint64_t table = entry_size == 8u ? read_u64(entry_address)
                                          : read_u32(entry_address);

        if (table == 0) {
            continue;
        }
        if (signature_equals(table, signature) != 0) {
            return table;
        }
    }

    return 0;
}

static uint64_t find_root_table(uint64_t rsdp)
{
    uint8_t revision = read_u8(rsdp + 15u);

    if (revision >= 2u) {
        uint64_t xsdt = read_u64(rsdp + 24u);

        if (xsdt != 0 && signature_equals(xsdt, ACPI_XSDT_SIGNATURE) != 0) {
            return xsdt;
        }
    }

    return read_u32(rsdp + 16u);
}

static uint32_t aml_pkg_length(uint64_t address, uint32_t *consumed)
{
    uint8_t lead = read_u8(address);
    uint32_t count = (uint32_t)(lead >> 6);
    uint32_t length = lead & 0x0Fu;
    uint32_t offset = 1;

    if (count == 0) {
        *consumed = 1;
        return lead & 0x3Fu;
    }

    length = lead & 0x0Fu;
    for (uint32_t index = 0; index < count; ++index) {
        length |= (uint32_t)read_u8(address + offset) << (4u + index * 8u);
        offset++;
    }

    *consumed = offset;
    return length;
}

static int aml_integer(uint64_t address, uint32_t *value, uint32_t *consumed)
{
    uint8_t opcode = read_u8(address);

    switch (opcode) {
    case 0x00u:
        *value = 0;
        *consumed = 1;
        return 0;
    case 0x01u:
        *value = 1;
        *consumed = 1;
        return 0;
    case 0x0Au:
        *value = read_u8(address + 1u);
        *consumed = 2;
        return 0;
    case 0x0Bu:
        *value = read_u16(address + 1u);
        *consumed = 3;
        return 0;
    case 0x0Cu:
        *value = read_u32(address + 1u);
        *consumed = 5;
        return 0;
    case 0x0Eu:
        *value = (uint32_t)read_u64(address + 1u);
        *consumed = 9;
        return 0;
    default:
        return -1;
    }
}

static int find_s5_types(uint64_t dsdt, uint32_t length,
                         uint8_t *slp_typa, uint8_t *slp_typb)
{
    if (dsdt == 0 || length < ACPI_TABLE_HEADER_LENGTH) {
        return -1;
    }

    for (uint32_t index = ACPI_TABLE_HEADER_LENGTH;
         index + 11u < length; ++index) {
        uint64_t cursor;
        uint32_t consumed;
        uint32_t package_length;
        uint32_t elements;
        uint32_t value;
        uint32_t values[2];
        uint32_t found = 0;

        if (read_u8(dsdt + index) != 0x08u ||
            read_u8(dsdt + index + 1u) != 0x5Fu ||
            read_u8(dsdt + index + 2u) != 0x53u ||
            read_u8(dsdt + index + 3u) != 0x35u ||
            read_u8(dsdt + index + 4u) != 0x5Fu) {
            continue;
        }

        cursor = dsdt + index + 5u;
        if (read_u8(cursor) != 0x12u) {
            continue;
        }
        cursor++;
        package_length = aml_pkg_length(cursor, &consumed);
        (void)package_length;
        cursor += consumed;
        elements = read_u8(cursor);
        cursor++;

        while (found < 2u && elements > 0) {
            if (aml_integer(cursor, &value, &consumed) != 0) {
                break;
            }
            values[found++] = value;
            cursor += consumed;
            elements--;
        }

        if (found == 0) {
            continue;
        }

        *slp_typa = (uint8_t)(values[0] & 0x07u);
        *slp_typb = (uint8_t)((found >= 2u ? values[1] : values[0]) & 0x07u);
        return 0;
    }

    return -1;
}

int acpi_init(void)
{
    uint64_t rsdp;
    uint64_t root;
    uint64_t fadt;
    uint64_t dsdt;
    uint32_t fadt_length;
    uint32_t dsdt_length;

    acpi.ready = 0;
    rsdp = find_rsdp();
    if (rsdp == 0) {
        return 1;
    }

    root = find_root_table(rsdp);
    if (root == 0) {
        return -1;
    }

    fadt = find_table(root, ACPI_FADT_SIGNATURE);
    if (fadt == 0) {
        return -1;
    }

    fadt_length = read_u32(fadt + 4u);
    if (fadt_length < ACPI_FADT_PM1B_CNT + 4u) {
        return -1;
    }

    acpi.rsdp_address = rsdp;
    acpi.fadt_address = fadt;
    acpi.pm1a_cnt = read_u16(fadt + ACPI_FADT_PM1A_CNT);
    acpi.pm1b_cnt = read_u16(fadt + ACPI_FADT_PM1B_CNT);
    acpi.smi_cmd = read_u8(fadt + ACPI_FADT_SMI_CMD);
    acpi.acpi_enable = read_u8(fadt + ACPI_FADT_ACPI_ENABLE);

    dsdt = read_u32(fadt + ACPI_FADT_DSDT);
    if (fadt_length >= ACPI_FADT_X_DSDT + 8u) {
        uint64_t extended_dsdt = read_u64(fadt + ACPI_FADT_X_DSDT);

        if (extended_dsdt != 0) {
            dsdt = extended_dsdt;
        }
    }
    acpi.dsdt_address = dsdt;

    acpi.slp_typa = ACPI_DEFAULT_S5_TYPE;
    acpi.slp_typb = ACPI_DEFAULT_S5_TYPE;
    if (dsdt != 0 && signature_equals(dsdt, ACPI_DSDT_SIGNATURE) != 0) {
        dsdt_length = read_u32(dsdt + 4u);
        find_s5_types(dsdt, dsdt_length, &acpi.slp_typa,
                      &acpi.slp_typb);
    }

    if (acpi.pm1a_cnt == 0) {
        acpi.pm1a_cnt = 0x604;
    }

    acpi.ready = 1;
    return 0;
}

int acpi_ready(void)
{
    return acpi.ready;
}

void acpi_poweroff(void)
{
    uint16_t value_a;
    uint16_t value_b;

    if (acpi.ready == 0) {
        outw(0x604, 0x2000);
        outw(0xB004, 0x2000);
        outw(0x4004, 0x2000);
        return;
    }

    value_a = (uint16_t)(((uint16_t)acpi.slp_typa << ACPI_SLP_TYP_SHIFT) |
                         ACPI_PM1_CNT_SLP_EN);
    value_b = (uint16_t)(((uint16_t)acpi.slp_typb << ACPI_SLP_TYP_SHIFT) |
                         ACPI_PM1_CNT_SLP_EN);

    if (acpi.smi_cmd != 0 && acpi.acpi_enable != 0) {
        outb(acpi.smi_cmd, acpi.acpi_enable);
    }

    outw(acpi.pm1a_cnt, value_a);
    if (acpi.pm1b_cnt != 0) {
        outw(acpi.pm1b_cnt, value_b);
    }

    /* Legacy i440fx/q35 PM1a fallbacks if firmware left ACPI disabled. */
    outw(0x604, value_a);
    outw(0xB004, value_b);
    outw(0x4004, value_b);
}

int acpi_selftest(void)
{
    if (acpi.ready == 0) {
        serial_puts("RBOS_L4_ACPI_FAIL not_ready\n");
        return -1;
    }

    serial_puts("RBOS_L4_ACPI_OK RSDP=");
    serial_write_hex(acpi.rsdp_address);
    serial_puts(" FADT=");
    serial_write_hex(acpi.fadt_address);
    serial_puts(" PM1A=");
    serial_write_hex(acpi.pm1a_cnt);
    serial_puts(" PM1B=");
    serial_write_hex(acpi.pm1b_cnt);
    serial_puts(" SLP_TYPA=");
    serial_write_hex(acpi.slp_typa);
    serial_puts(" SLP_TYPB=");
    serial_write_hex(acpi.slp_typb);
    serial_puts("\n");

    return 0;
}
