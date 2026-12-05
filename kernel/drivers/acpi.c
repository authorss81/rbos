#include "acpi.h"
#include "io.h"
#include "serial.h"

#define ACPI_RSDP_SIGNATURE "RSD PTR "
#define ACPI_RSDT_SIGNATURE "RSDT"
#define ACPI_XSDT_SIGNATURE "XSDT"
#define ACPI_FADT_SIGNATURE "FACP"
#define ACPI_DSDT_SIGNATURE "DSDT"
#define ACPI_SSDT_SIGNATURE "SSDT"

#define ACPI_RSDP_V1_LENGTH 20u
#define ACPI_RSDP_V2_LENGTH 36u
#define ACPI_TABLE_HEADER_LENGTH 36u
#define ACPI_TABLE_MAX_LENGTH (1024u * 1024u)

#define ACPI_FADT_DSDT 0x28u
#define ACPI_FADT_SMI_CMD 0x30u
#define ACPI_FADT_ACPI_ENABLE 0x34u
#define ACPI_FADT_PM1A_CNT 0x40u
#define ACPI_FADT_PM1B_CNT 0x44u
#define ACPI_FADT_X_DSDT 0x140u

#define ACPI_PM1_CNT_SCI_EN 0x0001u
#define ACPI_PM1_CNT_SLP_EN 0x2000u
#define ACPI_SLP_TYP_SHIFT 10u
#define ACPI_DEFAULT_S5_TYPE 5u

#define ACPI_S5_NAME_OP 0x08u
#define ACPI_S5_PACKAGE_OP 0x12u

struct acpi_state {
    uint64_t rsdp_address;
    uint64_t root_address;
    uint64_t fadt_address;
    uint64_t dsdt_address;
    uint16_t pm1a_cnt;
    uint16_t pm1b_cnt;
    uint8_t smi_cmd;
    uint8_t acpi_enable;
    uint8_t revision;
    uint8_t slp_typa;
    uint8_t slp_typb;
    uint32_t fadt_length;
    int s5_found;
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

    if (length == 0 || length > ACPI_TABLE_MAX_LENGTH) {
        return 0;
    }

    for (uint32_t index = 0; index < length; ++index) {
        sum = (uint8_t)(sum + read_u8(address + index));
    }

    return sum == 0;
}

static uint32_t table_length(uint64_t address, const char *signature)
{
    uint32_t length;

    if (address == 0 || signature_equals(address, signature) == 0) {
        return 0;
    }

    length = read_u32(address + 4u);
    if (length < ACPI_TABLE_HEADER_LENGTH || length > ACPI_TABLE_MAX_LENGTH) {
        return 0;
    }

    return length;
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

static int find_root_table(uint64_t rsdp, uint64_t *root)
{
    uint8_t revision = read_u8(rsdp + 15u);

    if (revision >= 2u) {
        uint64_t xsdt = read_u64(rsdp + 24u);

        if (xsdt != 0 && table_length(xsdt, ACPI_XSDT_SIGNATURE) != 0) {
            *root = xsdt;
            return 0;
        }
    }

    if (table_length(read_u32(rsdp + 16u), ACPI_RSDT_SIGNATURE) == 0) {
        return -1;
    }

    *root = read_u32(rsdp + 16u);
    return 0;
}

static uint64_t find_table(uint64_t root, const char *signature)
{
    uint32_t length;
    uint32_t entries;
    uint32_t entry_size;

    length = table_length(root, ACPI_XSDT_SIGNATURE);
    if (length != 0) {
        entry_size = 8u;
    } else {
        length = table_length(root, ACPI_RSDT_SIGNATURE);
        if (length == 0) {
            return 0;
        }
        entry_size = 4u;
    }

    if (checksum_ok(root, length) == 0) {
        return 0;
    }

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

uint64_t acpi_find_table(const char *signature)
{
    uint64_t rsdp;
    uint64_t root;

    if (signature == 0) {
        return 0;
    }

    if (acpi.root_address == 0) {
        rsdp = acpi.rsdp_address != 0 ? acpi.rsdp_address : find_rsdp();
        if (rsdp == 0 || find_root_table(rsdp, &root) != 0) {
            return 0;
        }
        acpi.root_address = root;
    }

    return find_table(acpi.root_address, signature);
}

static int aml_pkg_length(uint64_t address, uint64_t end,
                          uint32_t *length, uint32_t *consumed)
{
    uint8_t lead;
    uint32_t count;
    uint32_t value;
    uint32_t offset = 1;

    if (address >= end) {
        return -1;
    }

    lead = read_u8(address);
    count = (uint32_t)(lead >> 6);
    value = lead & (count == 0 ? 0x3Fu : 0x0Fu);

    for (uint32_t index = 0; index < count; ++index) {
        if (address + offset >= end) {
            return -1;
        }
        value |= (uint32_t)read_u8(address + offset) << (4u + index * 8u);
        offset++;
    }

    *length = value;
    *consumed = offset;
    return 0;
}

static int aml_integer(uint64_t address, uint64_t end,
                       uint32_t *value, uint32_t *consumed)
{
    uint8_t opcode;
    uint32_t size;

    if (address >= end) {
        return -1;
    }

    opcode = read_u8(address);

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
        size = 1;
        *consumed = 2;
        break;
    case 0x0Bu:
        size = 2;
        *consumed = 3;
        break;
    case 0x0Cu:
        size = 4;
        *consumed = 5;
        break;
    case 0x0Eu:
        size = 8;
        *consumed = 9;
        break;
    default:
        return -1;
    }

    if (address + *consumed > end) {
        return -1;
    }

    if (size == 1u) {
        *value = read_u8(address + 1u);
    } else if (size == 2u) {
        *value = read_u16(address + 1u);
    } else if (size == 4u) {
        *value = read_u32(address + 1u);
    } else {
        *value = (uint32_t)read_u64(address + 1u);
    }

    return 0;
}

static int find_s5_in_table(uint64_t table, uint32_t length,
                            uint8_t *slp_typa, uint8_t *slp_typb)
{
    uint64_t end;

    if (table == 0 || length < ACPI_TABLE_HEADER_LENGTH) {
        return -1;
    }

    end = table + length;
    for (uint32_t index = ACPI_TABLE_HEADER_LENGTH; index + 5u <= length;
         ++index) {
        uint64_t cursor;
        uint32_t consumed;
        uint32_t package_length;
        uint32_t elements;
        uint32_t value;
        uint32_t values[2];
        uint32_t found = 0;

        if (read_u8(table + index) != ACPI_S5_NAME_OP ||
            read_u8(table + index + 1u) != 0x5Fu ||
            read_u8(table + index + 2u) != 0x53u ||
            read_u8(table + index + 3u) != 0x35u ||
            read_u8(table + index + 4u) != 0x5Fu) {
            continue;
        }

        cursor = table + index + 5u;
        if (cursor >= end || read_u8(cursor) != ACPI_S5_PACKAGE_OP) {
            continue;
        }
        cursor++;
        if (aml_pkg_length(cursor, end, &package_length, &consumed) != 0) {
            continue;
        }
        (void)package_length;
        cursor += consumed;
        if (cursor >= end) {
            continue;
        }
        elements = read_u8(cursor);
        cursor++;

        while (found < 2u && elements > 0) {
            if (aml_integer(cursor, end, &value, &consumed) != 0) {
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

static int find_s5_types(uint64_t root, uint64_t dsdt,
                         uint8_t *slp_typa, uint8_t *slp_typb)
{
    uint32_t length;

    length = table_length(dsdt, ACPI_DSDT_SIGNATURE);
    if (length != 0 &&
        find_s5_in_table(dsdt, length, slp_typa, slp_typb) == 0) {
        return 0;
    }

    length = table_length(root, ACPI_XSDT_SIGNATURE);
    if (length == 0) {
        length = table_length(root, ACPI_RSDT_SIGNATURE);
    }
    if (length == 0) {
        return -1;
    }

    {
        uint32_t entry_size = signature_equals(root, ACPI_XSDT_SIGNATURE)
                                  ? 8u
                                  : 4u;
        uint32_t entries = (length - ACPI_TABLE_HEADER_LENGTH) / entry_size;

        for (uint32_t index = 0; index < entries; ++index) {
            uint64_t entry_address = root + ACPI_TABLE_HEADER_LENGTH +
                                     (uint64_t)index * entry_size;
            uint64_t table = entry_size == 8u ? read_u64(entry_address)
                                              : read_u32(entry_address);
            uint32_t table_size;

            table_size = table_length(table, ACPI_SSDT_SIGNATURE);
            if (table_size == 0) {
                continue;
            }
            if (find_s5_in_table(table, table_size, slp_typa, slp_typb) == 0) {
                return 0;
            }
        }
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

    acpi.ready = 0;
    acpi.root_address = 0;

    rsdp = find_rsdp();
    if (rsdp == 0) {
        return 1;
    }

    if (find_root_table(rsdp, &root) != 0) {
        return -1;
    }
    acpi.root_address = root;

    fadt = find_table(root, ACPI_FADT_SIGNATURE);
    if (fadt == 0) {
        return -1;
    }

    fadt_length = read_u32(fadt + 4u);
    if (fadt_length < ACPI_FADT_PM1B_CNT + 4u ||
        fadt_length > ACPI_TABLE_MAX_LENGTH) {
        return -1;
    }
    if (checksum_ok(fadt, fadt_length) == 0) {
        return -1;
    }

    acpi.rsdp_address = rsdp;
    acpi.fadt_address = fadt;
    acpi.fadt_length = fadt_length;
    acpi.revision = read_u8(fadt + 8u);
    acpi.pm1a_cnt = read_u16(fadt + ACPI_FADT_PM1A_CNT);
    acpi.pm1b_cnt = read_u16(fadt + ACPI_FADT_PM1B_CNT);
    acpi.smi_cmd = read_u8(fadt + ACPI_FADT_SMI_CMD);
    acpi.acpi_enable = read_u8(fadt + ACPI_FADT_ACPI_ENABLE);

    dsdt = read_u32(fadt + ACPI_FADT_DSDT);
    if (acpi.revision >= 2u && fadt_length >= ACPI_FADT_X_DSDT + 8u) {
        uint64_t extended_dsdt = read_u64(fadt + ACPI_FADT_X_DSDT);

        if (extended_dsdt != 0) {
            dsdt = extended_dsdt;
        }
    }
    acpi.dsdt_address = dsdt;

    acpi.slp_typa = ACPI_DEFAULT_S5_TYPE;
    acpi.slp_typb = ACPI_DEFAULT_S5_TYPE;
    acpi.s5_found = 0;
    if (find_s5_types(root, dsdt, &acpi.slp_typa, &acpi.slp_typb) == 0) {
        acpi.s5_found = 1;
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

int acpi_s5_found(void)
{
    return acpi.s5_found;
}

void acpi_poweroff(void)
{
    uint16_t value_a;
    uint16_t value_b;
    uint16_t pm1a = acpi.pm1a_cnt;

    if (acpi.ready == 0 || pm1a == 0) {
        outw(0x604, ACPI_PM1_CNT_SLP_EN);
        outw(0xB004, ACPI_PM1_CNT_SLP_EN);
        outw(0x4004, ACPI_PM1_CNT_SLP_EN);
        return;
    }

    value_a = (uint16_t)(((uint16_t)acpi.slp_typa << ACPI_SLP_TYP_SHIFT) |
                         ACPI_PM1_CNT_SLP_EN);
    value_b = (uint16_t)(((uint16_t)acpi.slp_typb << ACPI_SLP_TYP_SHIFT) |
                         ACPI_PM1_CNT_SLP_EN);

    serial_puts("RBOS_L4_ACPI_POWEROFF PM1A=");
    serial_write_hex(pm1a);
    serial_puts(" PM1B=");
    serial_write_hex(acpi.pm1b_cnt);
    serial_puts(" SLP_TYPA=");
    serial_write_hex(acpi.slp_typa);
    serial_puts(" SLP_TYPB=");
    serial_write_hex(acpi.slp_typb);
    serial_puts(" VALUE_A=");
    serial_write_hex(value_a);
    serial_puts("\n");
    serial_flush();

    if (acpi.smi_cmd != 0 && acpi.acpi_enable != 0 &&
        (inw(pm1a) & ACPI_PM1_CNT_SCI_EN) == 0) {
        outb(acpi.smi_cmd, acpi.acpi_enable);
        for (uint32_t spin = 0; spin < 100000u; ++spin) {
            if ((inw(pm1a) & ACPI_PM1_CNT_SCI_EN) != 0) {
                break;
            }
        }
    }

    outw(pm1a, value_a);
    if (acpi.pm1b_cnt != 0) {
        outw(acpi.pm1b_cnt, value_b);
    }

    /* Legacy i440fx/q35 PM1a control windows if firmware disagreed with FADT. */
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

    serial_puts("RBOS_L4_ACPI_FADT_OK REV=");
    serial_write_hex(acpi.revision);
    serial_puts(" LEN=");
    serial_write_hex(acpi.fadt_length);
    serial_puts(" PM1A=");
    serial_write_hex(acpi.pm1a_cnt);
    serial_puts(" PM1B=");
    serial_write_hex(acpi.pm1b_cnt);
    serial_puts(" SMI=");
    serial_write_hex(acpi.smi_cmd);
    serial_puts(" DSDT=");
    serial_write_hex(acpi.dsdt_address);
    serial_puts("\n");

    serial_puts("RBOS_L4_ACPI_S5_READY FOUND=");
    serial_write_hex(acpi.s5_found ? 1u : 0u);
    serial_puts(" SLP_TYPA=");
    serial_write_hex(acpi.slp_typa);
    serial_puts(" SLP_TYPB=");
    serial_write_hex(acpi.slp_typb);
    serial_puts(" SLP_EN=");
    serial_write_hex(ACPI_PM1_CNT_SLP_EN);
    serial_puts("\n");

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
