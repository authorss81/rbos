#ifndef RBOS_FS_EXT2_H
#define RBOS_FS_EXT2_H

#include "vfs.h"

struct ext2_stats {
    uint32_t block_size;
    uint32_t inodes_count;
    uint32_t groups;
    uint64_t inode_loads;
    uint64_t dir_scans;
    uint64_t lookup_misses;
    uint64_t nodes_cached;
    uint64_t bytes_read;
    uint64_t dir_entries_skipped;
    uint64_t dir_entries_truncated;
    uint64_t dir_blocks_skipped;
};

int ext2_probe(void);
int ext2_mount(struct vfs *vfs, const char *mountpoint, int *out_readonly);
int ext2_ready(void);
const struct vfs_ops *ext2_ops(void);
const struct ext2_stats *ext2_get_stats(void);

#endif
