#include "fs_selftest.h"

#include "devfs.h"
#include "initrd.h"
#include "memutil.h"
#include "ramfs.h"
#include "serial.h"
#include "simplefs.h"
#include "tarfs.h"
#include "vfs.h"
#include "block.h"

#define L5_RAMFS_PATH "/tmp/l5/ramfs.txt"
#define L5_FD_PATH "/tmp/l5/fd.txt"
#define L5_SIMPLEFS_PATH "/mnt/simplefs/rbos012.txt"
#define L5_SIMPLEFS_LARGE_PATH "/mnt/simplefs/rbos015-large.bin"
#define L5_SIMPLEFS_LARGE_BYTES (12u * 1024u)

static const char ramfs_payload[] = "RBOS Layer 5 RAMFS payload\n";
static const char fd_payload[] = "RBOS Layer 5 descriptor write\n";
static const char tarfs_motd[] = "Welcome to Redblue Sovereign OS\n";
static const char simplefs_payload[] =
    "RBOS_L5_SIMPLEFS_PERSISTENT_PAYLOAD\n";

static uint8_t simplefs_large_source[L5_SIMPLEFS_LARGE_BYTES];
static uint8_t simplefs_large_buffer[L5_SIMPLEFS_LARGE_BYTES];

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
        vfs_lookup(vfs, "/dev/null") == 0) {
        return fail("devfs_lookup");
    }
    if (vfs_write_file(vfs, "/dev/null", "discard", 7) != 0) {
        return fail("devfs_null_write");
    }
    if (vfs_read_file(vfs, "/dev/null", buffer, sizeof(buffer), &length) != 0 ||
        length != 0) {
        return fail("devfs_null_read");
    }

    serial_puts("RBOS_L5_DEVFS_OK NODES=2\n");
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
    if (test_tarfs(&vfs) != 0) {
        return -1;
    }

    serial_puts("RBOS_L5_VFS_MOUNT_OK MOUNTS=");
    serial_write_hex(vfs.stats.mounts);
    serial_puts("\n");

    if (test_simplefs(&vfs) != 0) {
        return -1;
    }

    serial_puts("RBOS_L5_BOOT_OK\n");
    serial_flush();

    return 0;
}
