#include "fs_selftest.h"

#include "block.h"
#include "devfs.h"
#include "entropy.h"
#include "ext2.h"
#include "heap.h"
#include "initrd.h"
#include "kobjfs.h"
#include "memutil.h"
#include "pmm.h"
#include "procfs.h"
#include "ramfs.h"
#include "serial.h"
#include "simplefs.h"
#include "smp.h"
#include "sysfs.h"
#include "tarfs.h"
#include "vfs.h"

#define L5_RAMFS_PATH "/tmp/l5/ramfs.txt"
#define L5_FD_PATH "/tmp/l5/fd.txt"
#define L5_SIMPLEFS_PATH "/mnt/simplefs/rbos012.txt"
#define L5_SIMPLEFS_LARGE_PATH "/mnt/simplefs/rbos015-large.bin"
#define L5_SIMPLEFS_LARGE_BYTES (12u * 1024u)
#define L5_EXT2_PATH "/mnt/ext2/etc/motd"
#define L5_EXT2_NESTED_PATH "/mnt/ext2/usr/share/rbos/data.txt"
#define L5_EXT2_INDIRECT_PATH "/mnt/ext2/var/lib/rbos/indirect.bin"
#define L5_EXT2_INDIRECT_BYTES (32u * 1024u)
#define L5_EXT2_DOUBLE_PATH "/mnt/ext2/var/lib/rbos/double.bin"
#define L5_EXT2_DOUBLE_BYTES (300u * 1024u)
#define L5_EXT2_TRIPLE_PATH "/mnt/ext2/var/lib/rbos/triple.bin"
#define L5_EXT2_TRIPLE_BLOCK_INDEX 65804u
#define L5_EXT2_TRIPLE_BYTES ((L5_EXT2_TRIPLE_BLOCK_INDEX + 1u) * 1024u)
#define L5_EXT2_HOLE_PATH "/mnt/ext2/var/lib/rbos/hole.bin"
#define L5_EXT2_HOLE_BYTES (4u * 1024u)
#define L5_EXT2_HOLE_BLOCK 1u
#define L5_EXT2_BAD_PATH "/mnt/ext2/bad"
#define L5_EXT2_BADREC_PATH "/mnt/ext2/badrec"
#define L5_EXT2_LOOP_PATH "/mnt/ext2/loop"
#define L5_EXT2_LARGE_PATH "/mnt/ext2/large"
#define L5_EXT2_LARGE_CAP EXT2_MAX_DIR_ENTRIES
#define L5_EXT2_SKIP_PATH "/mnt/ext2/skipdir"
#define L5_EXT2_EMPTY_PATH "/mnt/ext2/etc/empty"
#define L5_EXT2_UNICODE_PATH "/mnt/ext2/etc/caf\xc3\xa9.txt"
#define L5_EXT2_BADBLOCK_PATH "/mnt/ext2/badblock.bin"
#define L5_EXT2_BADBLOCK_BYTES 2048u
#define L5_EXT2_LINK_PATH "/mnt/ext2/link"
#define L5_EXT2_FIFO_PATH "/mnt/ext2/fifo"

static const char ramfs_payload[] = "RBOS Layer 5 RAMFS payload\n";
static const char fd_payload[] = "RBOS Layer 5 descriptor write\n";
static const char tarfs_motd[] = "Welcome to Redblue Sovereign OS\n";
static const char simplefs_payload[] =
    "RBOS_L5_SIMPLEFS_PERSISTENT_PAYLOAD\n";
static const char ext2_motd[] = "Redblue Sovereign OS Ext2 read-only mount\n";
static const char ext2_nested[] = "nested ext2 dcache payload\n";

static uint8_t simplefs_large_source[L5_SIMPLEFS_LARGE_BYTES];
static uint8_t simplefs_large_buffer[L5_SIMPLEFS_LARGE_BYTES];
static uint8_t ext2_indirect_buffer[L5_EXT2_INDIRECT_BYTES];
static uint8_t ext2_range_buffer[4096];

static uint32_t checksum32(const void *data, uint32_t length)
{
    const uint8_t *bytes = (const uint8_t *)data;
    uint32_t hash = 2166136261u;

    for (uint32_t index = 0; index < length; ++index) {
        hash ^= bytes[index];
        hash *= 16777619u;
    }

    return hash;
}

static int fail(const char *stage)
{
    serial_puts("RBOS_L5_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    serial_flush();
    return -1;
}

static int test_ramfs(struct vfs *vfs)
{
    uint8_t buffer[128];
    uint32_t length = 0;
    struct vfs_dirent entries[8];
    uint32_t count = 0;
    int fd = -1;
    uint32_t written = 0;

    if (vfs_mkdir_p(vfs, "/tmp/l5", 0755u) != 0) {
        return fail("ramfs_mkdir");
    }
    if (vfs_write_file(vfs, L5_RAMFS_PATH, ramfs_payload,
                       (uint32_t)(sizeof(ramfs_payload) - 1u)) != 0) {
        return fail("ramfs_write");
    }
    if (vfs_read_file(vfs, L5_RAMFS_PATH, buffer, sizeof(buffer), &length) !=
        0) {
        return fail("ramfs_read");
    }
    if (length != sizeof(ramfs_payload) - 1u ||
        memcmp(buffer, ramfs_payload, length) != 0) {
        return fail("ramfs_compare");
    }

    if (vfs_open(vfs, L5_FD_PATH, VFS_O_WRITE, &fd) != 0) {
        return fail("ramfs_open");
    }
    if (vfs_write_fd(vfs, fd, fd_payload,
                     (uint32_t)(sizeof(fd_payload) - 1u), &written) != 0) {
        return fail("ramfs_write_fd");
    }
    if (vfs_close(vfs, fd) != 0) {
        return fail("ramfs_close");
    }

    if (vfs_open(vfs, L5_FD_PATH, VFS_O_READ, &fd) != 0) {
        return fail("ramfs_reopen");
    }
    length = 0;
    if (vfs_read_fd(vfs, fd, buffer, sizeof(buffer), &length) != 0) {
        return fail("ramfs_read_fd");
    }
    if (vfs_close(vfs, fd) != 0) {
        return fail("ramfs_close_read");
    }
    if (length != sizeof(fd_payload) - 1u ||
        memcmp(buffer, fd_payload, length) != 0) {
        return fail("ramfs_fd_compare");
    }

    if (vfs_list(vfs, "/tmp/l5", entries, 8, &count) != 0 || count < 2) {
        return fail("ramfs_list");
    }

    serial_puts("RBOS_L5_RAMFS_OK SIZE=");
    serial_write_hex((uint64_t)(sizeof(ramfs_payload) - 1u));
    serial_puts(" FILES=");
    serial_write_hex(count);
    serial_puts("\n");

    return 0;
}

static int test_devfs(struct vfs *vfs)
{
    struct vfs_node *root = devfs_create();
    uint8_t buffer[16];
    uint32_t length = 1;

    if (root == 0) {
        return fail("devfs_create");
    }
    if (vfs_mount(vfs, "/dev", root, "devfs", 0, devfs_ops()) != 0) {
        return fail("devfs_mount");
    }
    if (vfs_lookup(vfs, "/dev/uart") == 0 ||
        vfs_lookup(vfs, "/dev/null") == 0 ||
        vfs_lookup(vfs, "/dev/random") == 0 ||
        vfs_lookup(vfs, "/dev/urandom") == 0) {
        return fail("devfs_lookup");
    }
    if (vfs_write_file(vfs, "/dev/null", "discard", 7) != 0) {
        return fail("devfs_null_write");
    }
    if (vfs_read_file(vfs, "/dev/null", buffer, sizeof(buffer), &length) != 0 ||
        length != 0) {
        return fail("devfs_null_read");
    }

    {
        static const uint8_t contribution[32] = {
            0x4d, 0xa1, 0x0e, 0xf7, 0x63, 0x9b, 0x28, 0xc5,
            0x71, 0xd2, 0x36, 0x8a, 0xef, 0x14, 0x59, 0xb7,
            0x02, 0x9d, 0x46, 0xe3, 0x7c, 0x18, 0xba, 0x55,
            0xcf, 0x31, 0x86, 0x6e, 0xa9, 0x07, 0xd4, 0x2b
        };
        const struct entropy_stats *stats = entropy_get_stats();
        uint64_t reseeds_before = stats->reseeds;

        if (vfs_write_file(vfs, "/dev/random", contribution,
                           sizeof(contribution)) != 0 ||
            vfs_write_file(vfs, "/dev/urandom", contribution,
                           sizeof(contribution)) != 0 ||
            stats->reseeds != reseeds_before + 2u) {
            return fail("devfs_random_write");
        }
        serial_puts("RBOS_L5_DEVFS_RANDOM_WRITE_OK RANDOM=1 URANDOM=1 RESEEDS=");
        serial_write_hex(stats->reseeds);
        serial_puts("\n");
    }

    {
        static uint8_t large_contribution[
            ENTROPY_MAX_CONTRIBUTION_BYTES +
            ENTROPY_CONTRIBUTION_CHUNK_BYTES];
        const struct entropy_stats *stats = entropy_get_stats();
        uint64_t reseeds_before = stats->reseeds;
        uint32_t expected_chunks =
            (ENTROPY_MAX_CONTRIBUTION_BYTES +
             ENTROPY_CONTRIBUTION_CHUNK_BYTES - 1u) /
            ENTROPY_CONTRIBUTION_CHUNK_BYTES;

        for (uint32_t index = 0; index < sizeof(large_contribution);
             ++index) {
            large_contribution[index] = (uint8_t)(index * 31u + 7u);
        }

        if (vfs_write_file(vfs, "/dev/random", large_contribution,
                           sizeof(large_contribution)) != 0 ||
            stats->reseeds != reseeds_before + expected_chunks) {
            return fail("devfs_random_write_cap");
        }
        serial_puts("RBOS_L5_DEVFS_RANDOM_WRITE_CAP_OK BYTES=");
        serial_write_hex(sizeof(large_contribution));
        serial_puts(" CHUNKS=");
        serial_write_hex(expected_chunks);
        serial_puts("\n");
    }

    if (entropy_ready() != 0) {
        uint8_t random_bytes[64];
        uint8_t urandom_bytes[64];
        uint8_t seen[256];
        uint32_t random_length = 0;
        uint32_t urandom_length = 0;
        uint32_t distinct = 0;
        uint32_t checksum = 2166136261u;

        memset(seen, 0, sizeof(seen));
        if (vfs_read_file(vfs, "/dev/random", random_bytes,
                          sizeof(random_bytes), &random_length) != 0 ||
            random_length != sizeof(random_bytes)) {
            return fail("devfs_random_read");
        }
        for (uint32_t index = 0; index < random_length; ++index) {
            if (seen[random_bytes[index]] == 0) {
                seen[random_bytes[index]] = 1;
                ++distinct;
            }
            checksum ^= random_bytes[index];
            checksum *= 16777619u;
        }
        if (distinct < 16u) {
            return fail("devfs_random_entropy");
        }

        if (vfs_read_file(vfs, "/dev/urandom", urandom_bytes,
                          sizeof(urandom_bytes), &urandom_length) != 0 ||
            urandom_length != sizeof(urandom_bytes) ||
            memcmp(random_bytes, urandom_bytes, sizeof(random_bytes)) == 0) {
            return fail("devfs_urandom_read");
        }

        serial_puts("RBOS_L5_DEVFS_RANDOM_OK RANDOM=");
        serial_write_hex(random_length);
        serial_puts(" URANDOM=");
        serial_write_hex(urandom_length);
        serial_puts(" DISTINCT=");
        serial_write_hex(distinct);
        serial_puts(" CHECKSUM=");
        serial_write_hex(checksum);
        serial_puts("\n");
    } else {
        uint32_t rejected_length = sizeof(buffer);

        if (vfs_read_file(vfs, "/dev/random", buffer, sizeof(buffer),
                          &rejected_length) == 0 ||
            rejected_length != 0) {
            return fail("devfs_random_weak");
        }
        serial_puts("RBOS_L5_DEVFS_RANDOM_NOT_READY\n");
    }

    serial_puts("RBOS_L5_DEVFS_OK NODES=4\n");
    return 0;
}

static int buffer_contains(const uint8_t *buffer, uint32_t length,
                           const char *needle)
{
    size_t needle_length = vfs_strlen(needle);

    if (needle_length == 0 || needle_length > length) {
        return 0;
    }

    for (uint32_t index = 0; index + needle_length <= length; ++index) {
        if (memcmp(buffer + index, needle, needle_length) == 0) {
            return 1;
        }
    }

    return 0;
}

static uint32_t buffer_count(const uint8_t *buffer, uint32_t length,
                             const char *needle)
{
    size_t needle_length = vfs_strlen(needle);
    uint32_t count = 0;

    if (needle_length == 0 || needle_length > length) {
        return 0;
    }

    for (uint32_t index = 0; index + needle_length <= length; ++index) {
        if (memcmp(buffer + index, needle, needle_length) == 0) {
            ++count;
        }
    }

    return count;
}

static void format_label_value(char *out, uint32_t capacity, const char *label,
                               uint64_t value)
{
    struct kobjfs_buf buf;

    kobjfs_buf_init(&buf, out, capacity - 1u);
    kobjfs_buf_puts(&buf, label);
    kobjfs_buf_dec(&buf, value);
    if (buf.overflow == 0) {
        out[buf.length] = '\0';
    } else {
        out[0] = '\0';
    }
}

static int check_decimal_file(struct vfs *vfs, const char *path,
                              uint64_t expected, const char *stage)
{
    uint8_t buffer[64];
    uint32_t length = 0;
    char expected_text[64];

    if (vfs_read_file(vfs, path, buffer, sizeof(buffer), &length) != 0) {
        return fail(stage);
    }

    format_label_value(expected_text, sizeof(expected_text), "", expected);
    if (length != vfs_strlen(expected_text) + 1u ||
        memcmp(buffer, expected_text, length - 1u) != 0 ||
        buffer[length - 1u] != '\n') {
        return fail(stage);
    }

    return 0;
}

static int test_procfs(struct vfs *vfs)
{
    struct vfs_node *root = procfs_create();
    uint8_t buffer[2048];
    uint32_t length = 0;
    uint32_t entries = 0;
    uint32_t cpus = smp_cpu_count();
    uint32_t cpu_entries;
    char expected_text[64];

    if (root == 0) {
        return fail("procfs_create");
    }
    if (vfs_mount(vfs, "/proc", root, "procfs", 0, procfs_ops()) != 0) {
        return fail("procfs_mount");
    }
    if (vfs_lookup(vfs, "/proc/cpuinfo") == 0 ||
        vfs_lookup(vfs, "/proc/meminfo") == 0 ||
        vfs_lookup(vfs, "/proc/uptime") == 0 ||
        vfs_lookup(vfs, "/proc/version") == 0) {
        return fail("procfs_lookup");
    }

    if (vfs_read_file(vfs, "/proc/cpuinfo", buffer, sizeof(buffer), &length) !=
        0) {
        return fail("procfs_cpuinfo_read");
    }
    if (cpus == 0) {
        cpus = 1;
    }
    cpu_entries = buffer_count(buffer, length, "processor\t:");
    if (cpu_entries != cpus ||
        buffer_contains(buffer, length, "cpu_count\t:") == 0) {
        return fail("procfs_cpuinfo_state");
    }

    length = 0;
    if (vfs_read_file(vfs, "/proc/meminfo", buffer, sizeof(buffer), &length) !=
        0) {
        return fail("procfs_meminfo_read");
    }
    format_label_value(expected_text, sizeof(expected_text),
                       "PhysTotalFrames: ", pmm_total_frames());
    if (buffer_contains(buffer, length, "MemTotal:") == 0 ||
        buffer_contains(buffer, length, "PhysFreeFrames:") == 0 ||
        buffer_contains(buffer, length, "HeapFree:") == 0 ||
        buffer_contains(buffer, length, expected_text) == 0) {
        return fail("procfs_meminfo_state");
    }

    length = 0;
    if (vfs_read_file(vfs, "/proc/uptime", buffer, sizeof(buffer), &length) !=
        0 || length == 0 ||
        buffer_contains(buffer, length, "TickHz:") == 0) {
        return fail("procfs_uptime");
    }

    length = 0;
    if (vfs_read_file(vfs, "/proc/version", buffer, sizeof(buffer), &length) !=
        0 || buffer_contains(buffer, length, "Redblue Sovereign OS") == 0) {
        return fail("procfs_version");
    }

    if (vfs_list(vfs, "/proc", 0, 0, &entries) != 0 || entries < 4) {
        return fail("procfs_list");
    }

    serial_puts("RBOS_L5_PROC_OK FILES=");
    serial_write_hex(entries);
    serial_puts(" CPUS=");
    serial_write_hex(cpus);
    serial_puts(" CPUINFO=");
    serial_write_hex(cpu_entries);
    serial_puts(" MEM_FREE=");
    serial_write_hex(pmm_free_frames());
    serial_puts("\n");

    return 0;
}

static int test_sysfs(struct vfs *vfs)
{
    struct vfs_node *root = sysfs_create();
    uint8_t buffer[64];
    uint32_t length = 0;
    uint32_t entries = 0;
    uint32_t cpu_entries = 0;
    uint32_t cpus = smp_cpu_count();
    const struct smp_cpu *cpu0;
    uint32_t expected_online;

    if (root == 0) {
        return fail("sysfs_create");
    }
    if (vfs_mount(vfs, "/sys", root, "sysfs", 0, sysfs_ops()) != 0) {
        return fail("sysfs_mount");
    }
    if (cpus == 0) {
        cpus = 1;
    }
    if (vfs_lookup(vfs, "/sys/cpu/cpu0/online") == 0 ||
        vfs_lookup(vfs, "/sys/cpu/cpu0/apic_id") == 0 ||
        vfs_lookup(vfs, "/sys/memory/total_frames") == 0 ||
        vfs_lookup(vfs, "/sys/devices/count") == 0) {
        return fail("sysfs_lookup");
    }

    cpu0 = smp_get_cpu(0);
    expected_online = cpu0 != 0 ? cpu0->online : 0u;
    if (check_decimal_file(vfs, "/sys/cpu/cpu0/online", expected_online,
                           "sysfs_cpu_online") != 0) {
        return -1;
    }
    if (vfs_list(vfs, "/sys/cpu", 0, 0, &cpu_entries) != 0 ||
        cpu_entries != cpus) {
        return fail("sysfs_cpu_count");
    }
    if (check_decimal_file(vfs, "/sys/memory/total_frames",
                           pmm_total_frames(), "sysfs_mem_total") != 0) {
        return -1;
    }
    if (check_decimal_file(vfs, "/sys/devices/count",
                           sysfs_pci_device_count(), "sysfs_device_count") !=
        0) {
        return -1;
    }
    if (sysfs_pci_device_count() == 0) {
        return fail("sysfs_device_empty");
    }

    if (block_ready() != 0) {
        if (vfs_lookup(vfs, "/sys/block/rbd0/capacity") == 0 ||
            vfs_lookup(vfs, "/sys/block/rbd0/backend") == 0) {
            return fail("sysfs_block_lookup");
        }
        if (check_decimal_file(vfs, "/sys/block/rbd0/capacity",
                               block_capacity(), "sysfs_block_capacity") != 0) {
            return -1;
        }
        length = 0;
        if (vfs_read_file(vfs, "/sys/block/rbd0/backend", buffer,
                          sizeof(buffer), &length) != 0 ||
            length == 0) {
            return fail("sysfs_block_backend");
        }
        serial_puts("RBOS_L5_SYSFS_BLOCK_OK READY=1 CAPACITY=");
        serial_write_hex(block_capacity());
        serial_puts("\n");
    }

    if (vfs_list(vfs, "/sys", 0, 0, &entries) != 0 || entries < 4) {
        return fail("sysfs_list");
    }

    serial_puts("RBOS_L5_SYSFS_CPU_OK CPUS=");
    serial_write_hex(cpus);
    serial_puts(" ONLINE=");
    serial_write_hex(expected_online);
    serial_puts("\n");
    serial_puts("RBOS_L5_SYSFS_MEM_OK TOTAL=");
    serial_write_hex(pmm_total_frames());
    serial_puts(" FREE=");
    serial_write_hex(pmm_free_frames());
    serial_puts(" HEAP_FREE=");
    serial_write_hex(heap_free_space());
    serial_puts("\n");
    serial_puts("RBOS_L5_SYSFS_DEV_OK DEVICES=");
    serial_write_hex(sysfs_pci_device_count());
    serial_puts("\n");
    serial_puts("RBOS_L5_SYSFS_OK CPUS=");
    serial_write_hex(cpus);
    serial_puts(" DEVICES=");
    serial_write_hex(sysfs_pci_device_count());
    serial_puts(" BLOCK=");
    serial_write_hex(block_ready() != 0 ? 1u : 0u);
    serial_puts(" ENTRIES=");
    serial_write_hex(entries);
    serial_puts("\n");

    return 0;
}

static void dump_entries(struct vfs *vfs, const char *directory,
                         const char *prefix)
{
    struct vfs_dirent entries[16];
    uint32_t count = 0;

    if (vfs_list(vfs, directory, entries, 16, &count) != 0) {
        return;
    }

    for (uint32_t index = 0; index < count && index < 16; ++index) {
        serial_puts("RBOS_L5_TARFS_ENTRY ");
        serial_puts(prefix);
        serial_puts(entries[index].name);
        serial_puts(" TYPE=");
        serial_write_hex((uint64_t)entries[index].type);
        serial_puts(" SIZE=");
        serial_write_hex(entries[index].size);
        serial_puts("\n");
    }
}

static int test_tarfs(struct vfs *vfs)
{
    struct vfs_node *root;
    uint8_t buffer[128];
    uint32_t length = 0;
    uint32_t files = 0;

    if (tarfs_verify(rbos_initrd_tar, rbos_initrd_tar_len, &files) != 0) {
        return fail("tarfs_verify");
    }

    root = tarfs_create(rbos_initrd_tar, rbos_initrd_tar_len);
    if (root == 0) {
        return fail("tarfs_create");
    }
    if (vfs_mount(vfs, "/initrd", root, "tarfs", 0, tarfs_ops()) != 0) {
        return fail("tarfs_mount");
    }

    if (vfs_read_file(vfs, "/initrd/etc/motd", buffer, sizeof(buffer),
                      &length) != 0) {
        return fail("tarfs_read");
    }
    if (length != sizeof(tarfs_motd) - 1u ||
        memcmp(buffer, tarfs_motd, length) != 0) {
        return fail("tarfs_compare");
    }

    dump_entries(vfs, "/initrd", "/");
    dump_entries(vfs, "/initrd/etc", "/etc/");
    dump_entries(vfs, "/initrd/docs", "/docs/");
    dump_entries(vfs, "/initrd/bin", "/bin/");

    serial_puts("RBOS_L5_TARFS_LIST_OK COUNT=");
    serial_write_hex(files);
    serial_puts("\n");
    serial_puts("RBOS_L5_TARFS_READ_OK PATH=/etc/motd SIZE=");
    serial_write_hex(length);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum32(buffer, length));
    serial_puts("\n");
    serial_puts("RBOS_L5_TARFS_OK FILES=");
    serial_write_hex(files);
    serial_puts("\n");

    return 0;
}

static int check_simplefs_payload(struct vfs *vfs, const char *stage)
{
    uint8_t buffer[128];
    uint32_t length = 0;

    if (vfs_read_file(vfs, L5_SIMPLEFS_PATH, buffer, sizeof(buffer), &length) !=
        0) {
        return fail(stage);
    }
    if (length != sizeof(simplefs_payload) - 1u ||
        memcmp(buffer, simplefs_payload, length) != 0) {
        return fail(stage);
    }

    return 0;
}

static void fill_simplefs_large(uint8_t *buffer, uint32_t length)
{
    for (uint32_t index = 0; index < length; ++index) {
        buffer[index] =
            (uint8_t)((index * 31u + (index >> 7) * 13u + 0x5Au) & 0xFFu);
    }
}

static int verify_simplefs_large(const uint8_t *buffer, uint32_t length)
{
    for (uint32_t index = 0; index < length; ++index) {
        uint8_t expected =
            (uint8_t)((index * 31u + (index >> 7) * 13u + 0x5Au) & 0xFFu);

        if (buffer[index] != expected) {
            return -1;
        }
    }

    return 0;
}

static int check_simplefs_large(struct vfs *vfs, const char *stage)
{
    uint32_t length = 0;

    memset(simplefs_large_buffer, 0, sizeof(simplefs_large_buffer));
    if (vfs_read_file(vfs, L5_SIMPLEFS_LARGE_PATH, simplefs_large_buffer,
                      sizeof(simplefs_large_buffer), &length) != 0) {
        return fail(stage);
    }
    if (length != L5_SIMPLEFS_LARGE_BYTES ||
        verify_simplefs_large(simplefs_large_buffer, length) != 0) {
        return fail(stage);
    }

    return 0;
}

static int ext2_entry_named(const struct vfs_dirent *entries, uint32_t count,
                            const char *name)
{
    for (uint32_t index = 0; index < count; ++index) {
        if (vfs_streq(entries[index].name, name)) {
            return 1;
        }
    }

    return 0;
}

static uint8_t ext2_pattern_byte(uint64_t index)
{
    return (uint8_t)((index * 31u + (index >> 7) * 13u + 0x5Au) & 0xFFu);
}

static int verify_ext2_pattern(const uint8_t *buffer, uint32_t length,
                               uint64_t start_index)
{
    for (uint32_t index = 0; index < length; ++index) {
        if (buffer[index] != ext2_pattern_byte(start_index + index)) {
            return -1;
        }
    }

    return 0;
}

static int verify_ext2_indirect(const uint8_t *buffer, uint32_t length)
{
    return verify_ext2_pattern(buffer, length, 0);
}

static void serial_puts_escaped(const char *text)
{
    static const char digits[] = "0123456789abcdef";
    const uint8_t *bytes = (const uint8_t *)text;

    if (text == 0) {
        return;
    }

    while (*bytes != 0) {
        uint8_t byte = *bytes++;

        if (byte >= 0x20u && byte <= 0x7Eu && byte != '\\') {
            serial_putc((char)byte);
        } else {
            serial_puts("\\x");
            serial_putc(digits[(byte >> 4) & 0xFu]);
            serial_putc(digits[byte & 0xFu]);
        }
    }
}

static int ext2_read_range(struct vfs *vfs, const char *path,
                           uint64_t offset, uint32_t length,
                           uint8_t *buffer, uint32_t *out_length)
{
    int fd = -1;
    int result;

    if (out_length == 0) {
        return -1;
    }
    *out_length = 0;

    if (vfs_open(vfs, path, VFS_O_READ, &fd) != 0) {
        return -1;
    }
    if (vfs_seek(vfs, fd, offset) != 0) {
        (void)vfs_close(vfs, fd);
        return -1;
    }

    result = vfs_read_fd(vfs, fd, buffer, length, out_length);
    if (vfs_close(vfs, fd) != 0) {
        return -1;
    }

    return result;
}

static int test_ext2_edge_reads(struct vfs *vfs)
{
    uint32_t length = 0;

    if (ext2_read_range(vfs, L5_EXT2_INDIRECT_PATH, 1000u, 3000u,
                        ext2_range_buffer, &length) != 0 ||
        length != 3000u ||
        verify_ext2_pattern(ext2_range_buffer, length, 1000u) != 0) {
        return fail("ext2_cross_block_read");
    }
    serial_puts("RBOS_L5_EXT2_OFFSET_OK PATH=indirect.bin OFFSET=3e8 SIZE=bb8\n");

    length = 0;
    if (ext2_read_range(vfs, L5_EXT2_DOUBLE_PATH,
                        L5_EXT2_DOUBLE_BYTES - 4096u, 4096u,
                        ext2_range_buffer, &length) != 0 ||
        length != 4096u ||
        verify_ext2_pattern(ext2_range_buffer, length,
                            L5_EXT2_DOUBLE_BYTES - 4096u) != 0) {
        return fail("ext2_double_indirect_read");
    }
    serial_puts("RBOS_L5_EXT2_DOUBLE_INDIRECT_OK SIZE=");
    serial_write_hex(L5_EXT2_DOUBLE_BYTES);
    serial_puts("\n");

    length = 0;
    if (ext2_read_range(vfs, L5_EXT2_TRIPLE_PATH,
                        L5_EXT2_TRIPLE_BLOCK_INDEX * 1024u, 1024u,
                        ext2_range_buffer, &length) != 0 ||
        length != 1024u ||
        verify_ext2_pattern(ext2_range_buffer, length, 0) != 0) {
        return fail("ext2_triple_indirect_read");
    }
    serial_puts("RBOS_L5_EXT2_TRIPLE_INDIRECT_OK BLOCK=");
    serial_write_hex(L5_EXT2_TRIPLE_BLOCK_INDEX);
    serial_puts("\n");

    length = 0;
    if (ext2_read_range(vfs, L5_EXT2_HOLE_PATH, 0, L5_EXT2_HOLE_BYTES,
                        ext2_range_buffer, &length) != 0 ||
        length != L5_EXT2_HOLE_BYTES) {
        return fail("ext2_hole_read");
    }
    for (uint32_t index = 0; index < L5_EXT2_HOLE_BYTES; ++index) {
        uint32_t block = index / 1024u;

        if (block == L5_EXT2_HOLE_BLOCK) {
            if (ext2_range_buffer[index] != 0) {
                return fail("ext2_hole_not_zero");
            }
        } else if (ext2_range_buffer[index] != ext2_pattern_byte(index)) {
            return fail("ext2_hole_pattern");
        }
    }
    serial_puts("RBOS_L5_EXT2_HOLE_OK SIZE=");
    serial_write_hex(L5_EXT2_HOLE_BYTES);
    serial_puts("\n");

    length = 0;
    if (ext2_read_range(vfs, L5_EXT2_PATH,
                        (uint32_t)(sizeof(ext2_motd) - 1u) - 5u, 100u,
                        ext2_range_buffer, &length) != 0 ||
        length != 5u ||
        memcmp(ext2_range_buffer, ext2_motd + sizeof(ext2_motd) - 1u - 5u,
               5u) != 0) {
        return fail("ext2_eof_read");
    }
    length = 99;
    if (ext2_read_range(vfs, L5_EXT2_PATH,
                        (uint32_t)(sizeof(ext2_motd) - 1u) + 100u, 100u,
                        ext2_range_buffer, &length) != 0 ||
        length != 0u) {
        return fail("ext2_past_eof_read");
    }
    serial_puts("RBOS_L5_EXT2_EOF_OK\n");

    return 0;
}

static int test_ext2_hardening(struct vfs *vfs)
{
    const struct ext2_stats *stats = ext2_get_stats();
    static const char *large_names[8] = {
        "file0000", "file0001", "file0002", "file0003",
        "file0004", "file0005", "file0006", "file0007"
    };
    struct vfs_dirent entries[8];
    uint32_t count = 0;
    uint32_t large_count = 0;
    uint32_t length = 0;
    uint64_t blocks_before = 0;
    uint64_t blocks_after = 0;
    uint64_t incomplete_before = 0;

    if (vfs_list(vfs, L5_EXT2_BAD_PATH, entries, 8, &count) != 0 ||
        count != 1u || ext2_entry_named(entries, count, "ok2.txt") == 0) {
        return fail("ext2_bad_entry_skip");
    }
    length = 0;
    if (vfs_read_file(vfs, "/mnt/ext2/bad/ok2.txt", ext2_range_buffer,
                      sizeof(ext2_range_buffer), &length) != 0 ||
        length != 6u || memcmp(ext2_range_buffer, "hello\n", 6u) != 0) {
        return fail("ext2_bad_entry_following_file");
    }
    if (vfs_lookup(vfs, "/mnt/ext2/bad/ok1.txt") != 0) {
        return fail("ext2_bad_entry_exposed");
    }

    count = 0;
    if (vfs_list(vfs, L5_EXT2_LOOP_PATH, entries, 8, &count) != 0 ||
        ext2_entry_named(entries, count, "file.txt") == 0 ||
        ext2_entry_named(entries, count, "self") != 0) {
        return fail("ext2_cycle_rejected");
    }
    if (vfs_lookup(vfs, "/mnt/ext2/loop/self") != 0) {
        return fail("ext2_cycle_exposed");
    }

    count = 0;
    if (vfs_list(vfs, "/mnt/ext2/inject", entries, 8, &count) != 0 ||
        count != 0u) {
        return fail("ext2_control_name_rejected");
    }

    count = 0;
    if (vfs_list(vfs, L5_EXT2_BADREC_PATH, entries, 8, &count) != 0 ||
        count != 0u) {
        return fail("ext2_malformed_reclen_rejected");
    }

    large_count = 0;
    if (vfs_list(vfs, L5_EXT2_LARGE_PATH, entries, 8, &large_count) != 0 ||
        large_count != L5_EXT2_LARGE_CAP) {
        return fail("ext2_large_dir_cap");
    }
    for (uint32_t index = 0; index < 8; ++index) {
        if (ext2_entry_named(entries, 8, large_names[index]) == 0) {
            return fail("ext2_large_dir_subset");
        }
    }
    serial_puts("RBOS_L5_EXT2_LARGE_CAP ENTRIES=");
    serial_write_hex(large_count);
    serial_puts("\n");

    blocks_before = stats->dir_blocks_skipped;
    incomplete_before = stats->dir_incomplete_scans;
    count = 0;
    if (vfs_list(vfs, L5_EXT2_SKIP_PATH, entries, 8, &count) != 0 ||
        count == 0u) {
        return fail("ext2_skipdir_list");
    }
    blocks_after = stats->dir_blocks_skipped;
    if (blocks_after <= blocks_before) {
        return fail("ext2_skipdir_block_skip");
    }
    count = 0;
    if (vfs_list(vfs, L5_EXT2_SKIP_PATH, entries, 8, &count) != 0 ||
        count == 0u) {
        return fail("ext2_skipdir_retry_list");
    }
    if (stats->dir_blocks_skipped <= blocks_after ||
        stats->dir_incomplete_scans <= incomplete_before) {
        return fail("ext2_skipdir_retry");
    }
    serial_puts("RBOS_L5_EXT2_SKIP_RETRY BLOCKS=");
    serial_write_hex(stats->dir_blocks_skipped - blocks_before);
    serial_puts(" INCOMPLETE=");
    serial_write_hex(stats->dir_incomplete_scans - incomplete_before);
    serial_puts("\n");

    if (vfs_lookup(vfs, L5_EXT2_LINK_PATH) != 0) {
        return fail("ext2_symlink_exposed");
    }
    if (vfs_lookup(vfs, L5_EXT2_FIFO_PATH) != 0) {
        return fail("ext2_fifo_exposed");
    }
    serial_puts("RBOS_L5_EXT2_SPECIAL_SKIPPED SYMLINK=0 FIFO=0\n");

    length = 99;
    if (vfs_read_file(vfs, L5_EXT2_EMPTY_PATH, ext2_range_buffer,
                      sizeof(ext2_range_buffer), &length) != 0 ||
        length != 0u) {
        return fail("ext2_empty_file");
    }
    serial_puts("RBOS_L5_EXT2_EMPTY_OK\n");

    length = 0;
    if (vfs_read_file(vfs, L5_EXT2_UNICODE_PATH, ext2_range_buffer,
                      sizeof(ext2_range_buffer), &length) != 0 ||
        length != sizeof(ext2_motd) - 1u ||
        memcmp(ext2_range_buffer, ext2_motd, length) != 0) {
        return fail("ext2_unicode_name");
    }
    serial_puts("RBOS_L5_EXT2_UNICODE_OK\n");

    length = 0;
    if (vfs_read_file(vfs, L5_EXT2_BADBLOCK_PATH, ext2_range_buffer,
                      sizeof(ext2_range_buffer), &length) != 0 ||
        length != L5_EXT2_BADBLOCK_BYTES) {
        return fail("ext2_bad_block_read");
    }
    for (uint32_t index = 0; index < 1024u; ++index) {
        if (ext2_range_buffer[index] != ext2_pattern_byte(index)) {
            return fail("ext2_bad_block_prefix");
        }
        if (ext2_range_buffer[1024u + index] != 0) {
            return fail("ext2_bad_block_hole");
        }
    }
    serial_puts("RBOS_L5_EXT2_BADBLOCK_HOLE_OK BAD=");
    serial_write_hex(stats->bad_block_reads);
    serial_puts("\n");

    serial_puts("RBOS_L5_EXT2_HARDENING_OK SKIPPED=");
    serial_write_hex(stats->dir_entries_skipped);
    serial_puts(" TRUNCATED=");
    serial_write_hex(stats->dir_entries_truncated);
    serial_puts(" BLOCKS_SKIPPED=");
    serial_write_hex(stats->dir_blocks_skipped);
    serial_puts(" LARGE_ENTRIES=");
    serial_write_hex(large_count);
    serial_puts(" SPECIAL=");
    serial_write_hex(stats->special_entries_skipped);
    serial_puts(" INCOMPLETE=");
    serial_write_hex(stats->dir_incomplete_scans);
    serial_puts("\n");

    return 0;
}

static int test_ext2(struct vfs *vfs)
{
    const struct ext2_stats *stats;
    struct vfs_dirent entries[8];
    struct vfs_node *first;
    struct vfs_node *second;
    uint32_t count = 0;
    uint32_t length = 0;
    uint64_t misses_before;
    uint64_t misses_after;
    uint8_t buffer[128];
    int read_only = 0;
    int present;

    present = ext2_probe();
    if (present == 0) {
        serial_puts("RBOS_L5_EXT2_ABSENT\n");
        return 0;
    }
    if (present < 0) {
        return fail("ext2_probe");
    }

    if (ext2_mount(vfs, "/mnt/ext2", &read_only) != 0) {
        serial_puts("RBOS_L5_EXT2_MOUNT_UNSUPPORTED\n");
        return 0;
    }
    if (read_only == 0) {
        return fail("ext2_readonly_flag");
    }

    stats = ext2_get_stats();
    serial_puts("RBOS_L5_EXT2_MOUNT_OK READONLY=1 BLOCK_SIZE=");
    serial_write_hex(stats->block_size);
    serial_puts(" INODES=");
    serial_write_hex(stats->inodes_count);
    serial_puts(" GROUPS=");
    serial_write_hex(stats->groups);
    serial_puts("\n");

    if (vfs_list(vfs, "/mnt/ext2", entries, 8, &count) != 0 || count < 3) {
        return fail("ext2_list_root");
    }
    for (uint32_t index = 0; index < count && index < 8; ++index) {
        serial_puts("RBOS_L5_EXT2_ENTRY /");
        serial_puts_escaped(entries[index].name);
        serial_puts(" TYPE=");
        serial_write_hex((uint64_t)entries[index].type);
        serial_puts(" SIZE=");
        serial_write_hex(entries[index].size);
        serial_puts("\n");
    }
    if (ext2_entry_named(entries, count, "etc") == 0 ||
        ext2_entry_named(entries, count, "usr") == 0 ||
        ext2_entry_named(entries, count, "var") == 0) {
        return fail("ext2_list_root_names");
    }

    if (vfs_read_file(vfs, L5_EXT2_PATH, buffer, sizeof(buffer), &length) !=
        0) {
        return fail("ext2_read_motd");
    }
    if (length != sizeof(ext2_motd) - 1u ||
        memcmp(buffer, ext2_motd, length) != 0) {
        return fail("ext2_compare_motd");
    }
    serial_puts("RBOS_L5_EXT2_READ_OK PATH=/etc/motd SIZE=");
    serial_write_hex(length);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum32(buffer, length));
    serial_puts("\n");

    misses_before = stats->lookup_misses;
    first = vfs_lookup(vfs, L5_EXT2_NESTED_PATH);
    if (first == 0) {
        return fail("ext2_lookup_nested");
    }
    misses_after = stats->lookup_misses;
    if (misses_after <= misses_before) {
        return fail("ext2_dcache_miss");
    }
    second = vfs_lookup(vfs, L5_EXT2_NESTED_PATH);
    if (second != first || stats->lookup_misses != misses_after) {
        return fail("ext2_dcache_hit");
    }
    serial_puts("RBOS_L5_EXT2_DCACHE_OK MISSES=");
    serial_write_hex(misses_after);
    serial_puts(" SCANS=");
    serial_write_hex(stats->dir_scans);
    serial_puts(" INODES=");
    serial_write_hex(stats->inode_loads);
    serial_puts(" CACHED=");
    serial_write_hex(stats->nodes_cached);
    serial_puts("\n");

    length = 0;
    if (vfs_read_file(vfs, L5_EXT2_NESTED_PATH, buffer, sizeof(buffer),
                      &length) != 0) {
        return fail("ext2_read_nested");
    }
    if (length != sizeof(ext2_nested) - 1u ||
        memcmp(buffer, ext2_nested, length) != 0) {
        return fail("ext2_compare_nested");
    }
    serial_puts("RBOS_L5_EXT2_NESTED_OK PATH=/usr/share/rbos/data.txt SIZE=");
    serial_write_hex(length);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum32(buffer, length));
    serial_puts("\n");

    memset(ext2_indirect_buffer, 0, sizeof(ext2_indirect_buffer));
    length = 0;
    if (vfs_read_file(vfs, L5_EXT2_INDIRECT_PATH, ext2_indirect_buffer,
                      sizeof(ext2_indirect_buffer), &length) != 0) {
        return fail("ext2_read_indirect");
    }
    if (length != L5_EXT2_INDIRECT_BYTES ||
        verify_ext2_indirect(ext2_indirect_buffer, length) != 0) {
        return fail("ext2_verify_indirect");
    }
    serial_puts("RBOS_L5_EXT2_INDIRECT_OK SIZE=");
    serial_write_hex(length);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum32(ext2_indirect_buffer, length));
    serial_puts("\n");

    if (test_ext2_edge_reads(vfs) != 0) {
        return -1;
    }
    if (test_ext2_hardening(vfs) != 0) {
        return -1;
    }

    if (vfs_write_file(vfs, L5_EXT2_PATH, "x", 1) == 0) {
        return fail("ext2_write_allowed");
    }
    if (vfs_unlink(vfs, L5_EXT2_PATH) == 0) {
        return fail("ext2_unlink_allowed");
    }
    if (vfs_create(vfs, "/mnt/ext2/blocked.txt", 0644u) == 0) {
        return fail("ext2_create_allowed");
    }
    serial_puts("RBOS_L5_EXT2_READONLY_OK WRITE=0 UNLINK=0 CREATE=0\n");

    serial_puts("RBOS_L5_EXT2_OK ENTRIES=");
    serial_write_hex(count);
    serial_puts(" INODE_LOADS=");
    serial_write_hex(stats->inode_loads);
    serial_puts(" BYTES_READ=");
    serial_write_hex(stats->bytes_read);
    serial_puts(" SKIPPED=");
    serial_write_hex(stats->dir_entries_skipped);
    serial_puts(" TRUNCATED=");
    serial_write_hex(stats->dir_entries_truncated);
    serial_puts("\n");

    return 0;
}

static int test_simplefs(struct vfs *vfs)
{
    int fresh = 0;
    struct vfs_dirent entries[8];
    uint32_t count = 0;
    uint32_t length = 0;
    uint32_t written = 0;
    uint8_t buffer[128];
    int fd = -1;

    if (block_ready() == 0) {
        serial_puts("RBOS_L5_SIMPLEFS_ABSENT\n");
        return 0;
    }

    serial_puts("RBOS_L5_SIMPLEFS_BACKEND=");
    serial_puts(block_backend());
    serial_puts(" SECTOR=");
    serial_write_hex(block_device_sector_size());
    serial_puts(" CAPACITY=");
    serial_write_hex(block_capacity());
    serial_puts("\n");

    if (block_capacity() < 12u) {
        serial_puts("RBOS_L5_SIMPLEFS_ABSENT\n");
        return 0;
    }

    if (simplefs_mount(vfs, "/mnt/simplefs", &fresh) != 0) {
        return fail("simplefs_mount");
    }

    if (fresh != 0) {
        if (vfs_write_file(vfs, L5_SIMPLEFS_PATH, simplefs_payload,
                           (uint32_t)(sizeof(simplefs_payload) - 1u)) != 0) {
            return fail("simplefs_write");
        }
        if (check_simplefs_payload(vfs, "simplefs_read") != 0) {
            return -1;
        }

        serial_puts("RBOS_L5_SIMPLEFS_FORMAT_OK\n");
        serial_puts("RBOS_L5_SIMPLEFS_WRITE_OK SIZE=");
        serial_write_hex((uint64_t)(sizeof(simplefs_payload) - 1u));
        serial_puts("\n");
        serial_puts("RBOS_L5_SIMPLEFS_READ_OK SIZE=");
        serial_write_hex((uint64_t)(sizeof(simplefs_payload) - 1u));
        serial_puts(" CHECKSUM=");
        serial_write_hex(checksum32(simplefs_payload,
                                    (uint32_t)(sizeof(simplefs_payload) - 1u)));
        serial_puts("\n");
    } else {
        if (check_simplefs_payload(vfs, "simplefs_persist") != 0) {
            return -1;
        }

        serial_puts("RBOS_L5_SIMPLEFS_REMOUNT_OK\n");
        serial_puts("RBOS_L5_SIMPLEFS_PERSIST_OK SIZE=");
        serial_write_hex((uint64_t)(sizeof(simplefs_payload) - 1u));
        serial_puts(" CHECKSUM=");
        serial_write_hex(checksum32(simplefs_payload,
                                    (uint32_t)(sizeof(simplefs_payload) - 1u)));
        serial_puts("\n");

        if (vfs_write_file(vfs, L5_SIMPLEFS_PATH, simplefs_payload,
                           (uint32_t)(sizeof(simplefs_payload) - 1u)) != 0) {
            return fail("simplefs_rewrite");
        }
        serial_puts("RBOS_L5_SIMPLEFS_WRITE_OK SIZE=");
        serial_write_hex((uint64_t)(sizeof(simplefs_payload) - 1u));
        serial_puts("\n");

        if (vfs_open(vfs, L5_SIMPLEFS_PATH, VFS_O_READ, &fd) != 0) {
            return fail("simplefs_open");
        }
        if (vfs_read_fd(vfs, fd, buffer, sizeof(buffer), &length) != 0) {
            return fail("simplefs_read_fd");
        }
        if (vfs_close(vfs, fd) != 0) {
            return fail("simplefs_close");
        }
        if (length != sizeof(simplefs_payload) - 1u ||
            memcmp(buffer, simplefs_payload, length) != 0) {
            return fail("simplefs_fd_compare");
        }
        serial_puts("RBOS_L5_SIMPLEFS_READ_OK SIZE=");
        serial_write_hex(length);
        serial_puts(" CHECKSUM=");
        serial_write_hex(checksum32(buffer, length));
        serial_puts("\n");
    }

    fill_simplefs_large(simplefs_large_source, L5_SIMPLEFS_LARGE_BYTES);
    if (fresh != 0) {
        if (vfs_write_file(vfs, L5_SIMPLEFS_LARGE_PATH,
                           simplefs_large_source,
                           L5_SIMPLEFS_LARGE_BYTES) != 0) {
            return fail("simplefs_large_write");
        }
        if (check_simplefs_large(vfs, "simplefs_large_read") != 0) {
            return -1;
        }
        serial_puts("RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1 SIZE=");
        serial_write_hex(L5_SIMPLEFS_LARGE_BYTES);
        serial_puts(" CHECKSUM=");
        serial_write_hex(checksum32(simplefs_large_source,
                                    L5_SIMPLEFS_LARGE_BYTES));
        serial_puts("\n");

        {
            int remount_fresh = 1;

            if (simplefs_mount(vfs, "/mnt/simplefs", &remount_fresh) != 0) {
                return fail("simplefs_large_remount");
            }
            if (check_simplefs_large(vfs,
                                     "simplefs_large_remount_read") != 0) {
                return -1;
            }
            if (check_simplefs_payload(vfs,
                                       "simplefs_large_remount_small") != 0) {
                return -1;
            }
            serial_puts("RBOS_L5_SIMPLEFS_LARGE_REMOUNT_OK SIZE=");
            serial_write_hex(L5_SIMPLEFS_LARGE_BYTES);
            serial_puts("\n");
        }
    } else {
        if (check_simplefs_large(vfs, "simplefs_large_persist") != 0) {
            return -1;
        }
        serial_puts("RBOS_L5_SIMPLEFS_LARGE_PERSIST_OK SIZE=");
        serial_write_hex(L5_SIMPLEFS_LARGE_BYTES);
        serial_puts("\n");

        if (vfs_write_file(vfs, L5_SIMPLEFS_LARGE_PATH,
                           simplefs_large_source,
                           L5_SIMPLEFS_LARGE_BYTES) != 0) {
            return fail("simplefs_large_rewrite");
        }
        if (check_simplefs_large(vfs, "simplefs_large_rewrite_read") != 0) {
            return -1;
        }
        serial_puts("RBOS_L5_SIMPLEFS_LARGE_REWRITE_OK SIZE=");
        serial_write_hex(L5_SIMPLEFS_LARGE_BYTES);
        serial_puts("\n");
    }

    if (vfs_list(vfs, "/mnt/simplefs", entries, 8, &count) != 0 || count < 1) {
        return fail("simplefs_list");
    }
    for (uint32_t index = 0; index < count && index < 8; ++index) {
        if (vfs_streq(entries[index].name, "rbos012.txt")) {
            written = 1;
        }
    }
    if (written == 0) {
        return fail("simplefs_list_name");
    }

    serial_puts("RBOS_L5_SIMPLEFS_LIST_OK ENTRIES=");
    serial_write_hex(count);
    serial_puts("\n");
    serial_puts("RBOS_L5_SIMPLEFS_OK FRESH=");
    serial_write_hex(fresh != 0 ? 1u : 0u);
    serial_puts("\n");

    return 0;
}

int fs_selftest(void)
{
    struct vfs vfs;

    vfs_init(&vfs, "rbos");

    if (test_ramfs(&vfs) != 0) {
        return -1;
    }
    if (test_devfs(&vfs) != 0) {
        return -1;
    }
    if (test_procfs(&vfs) != 0) {
        return -1;
    }
    if (test_sysfs(&vfs) != 0) {
        return -1;
    }
    if (test_tarfs(&vfs) != 0) {
        return -1;
    }
    if (test_ext2(&vfs) != 0) {
        return -1;
    }

    serial_puts("RBOS_L5_PROC_SYSFS_OK\n");

    serial_puts("RBOS_L5_VFS_MOUNT_OK MOUNTS=");
    serial_write_hex(vfs.stats.mounts);
    serial_puts("\n");

    if (ext2_ready() != 0) {
        serial_puts("RBOS_L5_SIMPLEFS_SKIP_EXT2\n");
    } else if (test_simplefs(&vfs) != 0) {
        return -1;
    }

    serial_puts("RBOS_L5_BOOT_OK\n");
    serial_flush();

    return 0;
}
