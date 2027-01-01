#ifndef RBOS_FS_TMPFS_H
#define RBOS_FS_TMPFS_H

#include <stdint.h>

#include "vfs.h"

#define TMPFS_DEFAULT_MAX_BYTES (1024u * 1024u)
#define TMPFS_DEFAULT_MAX_INODES 256u
#define TMPFS_MAX_BYTES_LIMIT (1024ULL * 1024ULL * 1024ULL)
#define TMPFS_MAX_INODES_LIMIT 1024ULL
#define TMPFS_MAX_IO_BYTES (64u * 1024u)
#define TMPFS_MAX_FILE_EXTENTS 256u
#define TMPFS_MAX_EXTENTS TMPFS_MAX_FILE_EXTENTS
#define TMPFS_VALIDATE_MAX_BLOCKS 263168ULL
#define TMPFS_VALIDATE_MAX_DEPTH VFS_MAX_DEPTH
#define TMPFS_VALIDATE_MAX_RADIX 525312ULL

const struct vfs_ops *tmpfs_ops(void);
struct vfs_node *tmpfs_create_root(uint64_t max_bytes);
struct vfs_node *tmpfs_create_root_with_limits(uint64_t max_bytes,
                                                uint64_t max_inodes);
uint64_t tmpfs_bytes_used(struct vfs_node *root);
uint64_t tmpfs_inodes_used(struct vfs_node *root);
uint64_t tmpfs_max_bytes(struct vfs_node *root);
uint64_t tmpfs_max_inodes(struct vfs_node *root);
void tmpfs_registry_refresh(struct vfs_node *node);
int tmpfs_registry_node_tag_valid(struct vfs_node *node);
#ifdef RBOS_TMPFS_TEST_HOOKS
void tmpfs_test_inject_rollback_remove_failure(void);
void tmpfs_test_inject_truncate_failure(void);
void tmpfs_test_reset_validation_stats(void);
uint64_t tmpfs_test_full_audits(void);
uint64_t tmpfs_test_work_units(void);
int tmpfs_test_radix_insert_direct(struct vfs_node *node, uint64_t index);
int tmpfs_test_radix_remove_direct(struct vfs_node *node, uint64_t index);
#endif

#endif
