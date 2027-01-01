#include "tmpfs.h"
#include "vfs_internal.h"

#include "entropy.h"
#include "heap.h"
#include "memutil.h"
#include "serial.h"

#define TMPFS_MAX_FILE_BYTES TMPFS_MAX_BYTES_LIMIT
#define TMPFS_BLOCK_SIZE 4096u
#define TMPFS_RADIX_SLOTS 64u
#define TMPFS_RADIX_MASK (TMPFS_RADIX_SLOTS - 1u)
#define TMPFS_RADIX_SHIFT 6u
#define TMPFS_RADIX_ROOT_SHIFT 12u
#define TMPFS_HEAP_RESERVE (32u * 1024u)
#define TMPFS_BLOCK_MAGIC 0x544D504653424C4BULL
#define TMPFS_RADIX_MAGIC 0x544D504653524458ULL
#define TMPFS_INODE_MAGIC 0x544D504653494E4FULL
#define TMPFS_BLOCK_DATA_MAGIC 0x544D504653444154ULL
#define TMPFS_STATE_MAGIC 0x544D504653535441ULL
#define TMPFS_RESERVATION_MAGIC 0x544D504653525356ULL


struct tmpfs_block;
struct tmpfs_inode;
struct tmpfs_radix;
struct tmpfs_reservation;
static int tmpfs_radix_node_empty(struct tmpfs_radix *node);

struct tmpfs_block_data {
    uint64_t magic;
    uint64_t state_owner_id;
    uint64_t owner_id;
    struct tmpfs_block *owner;
    struct tmpfs_inode *inode_owner;
};

struct tmpfs_block {
    uint64_t index;
    uint8_t *data;
    struct tmpfs_block *next;
    uint64_t owner_id;
    uint64_t state_owner_id;
    uint64_t magic;
    struct tmpfs_inode *inode_owner;
};

struct tmpfs_radix {
    void *slots[TMPFS_RADIX_SLOTS];
    uint64_t owner_id;
    uint64_t base_index;
    uint32_t level;
    uint32_t reserved;
    uint64_t state_owner_id;
    uint64_t magic;
    struct tmpfs_inode *inode_owner;
};

struct tmpfs_inode {
    struct tmpfs_radix *root;
    uint64_t owner_id;
    uint64_t inode_id;
    struct vfs_node *node;
    uint64_t state_owner_id;
    uint64_t magic;
    uint64_t sparse_holes;
    uint64_t extents;
};

struct tmpfs_reservation {
    uint64_t magic;
    uint64_t state_owner_id;
    uint64_t generation;
    struct vfs_node *child;
    struct tmpfs_reservation *next;
    uint64_t tag_low;
    uint64_t tag_high;
};

struct tmpfs_state {
    uint64_t max_bytes;
    uint64_t bytes_used;
    uint64_t bytes_peak;
    uint64_t max_inodes;
    uint64_t inodes_used;
    uint64_t physical_blocks;
    uint64_t physical_bytes;
    uint64_t physical_radix_nodes;
    uint64_t physical_inode_structs;
    uint64_t refs;
    uint64_t owner_id;
    uint32_t visit_epoch;
    struct vfs_node *root;
    struct vfs_node *nodes;
    struct vfs_node *detached;
    uint64_t magic;
    uint64_t mutation_version;
    uint64_t validated_version;
    struct vfs_node *validation_cursor;
    struct vfs_node *detached_validation_cursor;
    uint64_t pending_reservations;
    uint64_t validation_scan_version;
    uint64_t validation_block_cursor;
    uint64_t validation_registry_checked;
    uint64_t validation_detached_checked;
    uint64_t auth_key;
    uint64_t auth_key_high;
    uint64_t quarantine_serial;
    uint32_t validation_failed;
    uint32_t quarantine_cleanup;
    uint32_t root_anchored;
    uint64_t generation;
    struct tmpfs_reservation *reservations;
};

#define TMPFS_VALIDATE_FAST_BLOCKS 32u
#define TMPFS_VALIDATE_FAST_RADIX 128u
#define TMPFS_VALIDATE_SCAN_NODES 16u
#define TMPFS_VALIDATE_SCAN_BLOCKS 64u

/*
 * Concurrency contract: every tmpfs ops callback and every exported tmpfs
 * entry point acquires the recursive global VFS state lock via
 * VFS_LOCK_GUARD().  All accounting, quota, registry, and detached-list
 * mutations therefore run serialized under that lock.  The helpers below
 * check lock ownership explicitly so a future unguarded caller fails closed
 * instead of racing read-modify-write state.
 */
static int tmpfs_lock_guard_held(void)
{
    return vfs_lock_held() != 0;
}

#include "tmpfs_test_layout.h"

#define TMPFS_LAYOUT_MATCH(real_type, test_type, field)                     \
    _Static_assert(offsetof(struct real_type, field) ==                     \
                       offsetof(struct test_type, field),                    \
                   #real_type "." #field " test mirror drift")
#define TMPFS_LAYOUT_SIZE_MATCH(real_type, test_type)                       \
    _Static_assert(sizeof(struct real_type) == sizeof(struct test_type),    \
                   #real_type " test mirror size drift")

TMPFS_LAYOUT_MATCH(tmpfs_block_data, tmpfs_test_block_data, magic);
TMPFS_LAYOUT_MATCH(tmpfs_block_data, tmpfs_test_block_data, state_owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_block_data, tmpfs_test_block_data, owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_block_data, tmpfs_test_block_data, owner);
TMPFS_LAYOUT_MATCH(tmpfs_block_data, tmpfs_test_block_data, inode_owner);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_block_data, tmpfs_test_block_data);

TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, index);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, data);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, next);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, state_owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, magic);
TMPFS_LAYOUT_MATCH(tmpfs_block, tmpfs_test_block, inode_owner);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_block, tmpfs_test_block);

TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, slots);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, base_index);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, level);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, reserved);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, state_owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, magic);
TMPFS_LAYOUT_MATCH(tmpfs_radix, tmpfs_test_radix, inode_owner);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_radix, tmpfs_test_radix);

TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, root);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, inode_id);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, node);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, state_owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, magic);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, sparse_holes);
TMPFS_LAYOUT_MATCH(tmpfs_inode, tmpfs_test_inode, extents);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_inode, tmpfs_test_inode);

TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, max_bytes);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, bytes_used);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, bytes_peak);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, max_inodes);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, inodes_used);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, physical_blocks);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, physical_bytes);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, physical_radix_nodes);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, physical_inode_structs);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, refs);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, visit_epoch);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, root);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, nodes);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, detached);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, magic);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, mutation_version);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, validated_version);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, validation_cursor);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state,
                   detached_validation_cursor);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, pending_reservations);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, validation_scan_version);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, validation_block_cursor);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state,
                   validation_registry_checked);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state,
                   validation_detached_checked);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, auth_key);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, auth_key_high);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, quarantine_serial);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, validation_failed);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, quarantine_cleanup);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, root_anchored);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, generation);
TMPFS_LAYOUT_MATCH(tmpfs_state, tmpfs_test_state, reservations);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_state, tmpfs_test_state);

TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation, magic);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation,
                   state_owner_id);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation,
                   generation);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation, child);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation, next);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation, tag_low);
TMPFS_LAYOUT_MATCH(tmpfs_reservation, tmpfs_test_reservation, tag_high);
TMPFS_LAYOUT_SIZE_MATCH(tmpfs_reservation, tmpfs_test_reservation);

#undef TMPFS_LAYOUT_MATCH
#undef TMPFS_LAYOUT_SIZE_MATCH

static volatile uint64_t tmpfs_owner_serial;
static volatile uint64_t tmpfs_generation_serial;
static volatile uint64_t tmpfs_quarantine_serial;
#ifdef RBOS_TMPFS_TEST_HOOKS
static volatile uint32_t tmpfs_test_rollback_remove_failures;
static volatile uint32_t tmpfs_test_truncate_failures;
static volatile uint64_t tmpfs_test_full_audit_calls;
static volatile uint64_t tmpfs_test_work_total;

static void tmpfs_work_add(uint64_t units)
{
    uint64_t current;

    if (units == 0) {
        return;
    }
    current = __atomic_load_n(&tmpfs_test_work_total, __ATOMIC_RELAXED);
    for (;;) {
        uint64_t next = current > ~(uint64_t)0 - units
                            ? ~(uint64_t)0
                            : current + units;

        if (__atomic_compare_exchange_n(&tmpfs_test_work_total, &current,
                                        next, 0, __ATOMIC_RELAXED,
                                        __ATOMIC_RELAXED) != 0) {
            return;
        }
    }
}

static void tmpfs_test_note_full_audit(void)
{
    __atomic_add_fetch(&tmpfs_test_full_audit_calls, 1u, __ATOMIC_RELAXED);
}

static int tmpfs_test_consume_rollback_remove_failure(void)
{
    uint32_t expected =
        __atomic_load_n(&tmpfs_test_rollback_remove_failures,
                        __ATOMIC_RELAXED);

    while (expected != 0u &&
           __atomic_compare_exchange_n(&tmpfs_test_rollback_remove_failures,
                                       &expected, expected - 1u, 0,
                                       __ATOMIC_ACQ_REL,
                                       __ATOMIC_RELAXED) == 0) {
    }
    return expected != 0u;
}

static int tmpfs_test_consume_truncate_failure(void)
{
    uint32_t expected =
        __atomic_load_n(&tmpfs_test_truncate_failures, __ATOMIC_RELAXED);

    while (expected != 0u &&
           __atomic_compare_exchange_n(&tmpfs_test_truncate_failures,
                                       &expected, expected - 1u, 0,
                                       __ATOMIC_ACQ_REL,
                                       __ATOMIC_RELAXED) == 0) {
    }
    return expected != 0u;
}

void tmpfs_test_reset_validation_stats(void)
{
    __atomic_store_n(&tmpfs_test_full_audit_calls, 0, __ATOMIC_RELAXED);
    __atomic_store_n(&tmpfs_test_work_total, 0, __ATOMIC_RELAXED);
}

uint64_t tmpfs_test_full_audits(void)
{
    return __atomic_load_n(&tmpfs_test_full_audit_calls, __ATOMIC_RELAXED);
}

uint64_t tmpfs_test_work_units(void)
{
    return __atomic_load_n(&tmpfs_test_work_total, __ATOMIC_RELAXED);
}
#else
static void tmpfs_work_add(uint64_t units)
{
    (void)units;
}

static void tmpfs_test_note_full_audit(void)
{
}

static int tmpfs_test_consume_rollback_remove_failure(void)
{
    return 0;
}

static int tmpfs_test_consume_truncate_failure(void)
{
    return 0;
}
#endif

static uint64_t tmpfs_next_owner_id(void)
{
    uint64_t current =
        __atomic_load_n(&tmpfs_owner_serial, __ATOMIC_RELAXED);

    for (;;) {
        uint64_t next = current + 1u;

        if (next == 0u || next == ~(uint64_t)0) {
            next = 1u;
        }
        if (__atomic_compare_exchange_n(&tmpfs_owner_serial, &current,
                                        next, 0, __ATOMIC_ACQ_REL,
                                        __ATOMIC_RELAXED) != 0) {
            return next;
        }
    }
}

static uint64_t tmpfs_next_generation(void)
{
    uint64_t current =
        __atomic_load_n(&tmpfs_generation_serial, __ATOMIC_RELAXED);

    for (;;) {
        uint64_t next = current + 1u;

        if (next == 0u || next == ~(uint64_t)0) {
            next = 1u;
        }
        if (__atomic_compare_exchange_n(&tmpfs_generation_serial, &current,
                                        next, 0, __ATOMIC_ACQ_REL,
                                        __ATOMIC_RELAXED) != 0) {
            return next;
        }
    }
}

/*
 * Compiler-resistant zeroization primitive.  The volatile byte accesses and
 * trailing compiler barrier keep dead-store elimination from removing the
 * writes, while noinline prevents callers from optimizing through the wipe.
 */
__attribute__((noinline))
static void tmpfs_secret_wipe(void *buffer, size_t length)
{
    volatile uint8_t *bytes = (volatile uint8_t *)buffer;

    if (bytes == 0) {
        return;
    }
    __asm__ volatile("" : : "r"(buffer) : "memory");
    while (length != 0u) {
        *bytes++ = 0u;
        length--;
    }
    __asm__ volatile("" : : "r"(buffer) : "memory");
}

static uint64_t tmpfs_rotl64(uint64_t value, unsigned int shift)
{
    return (value << shift) | (value >> (64u - shift));
}

static uint64_t tmpfs_load_le64(const uint8_t *bytes)
{
    return (uint64_t)bytes[0] |
           ((uint64_t)bytes[1] << 8) |
           ((uint64_t)bytes[2] << 16) |
           ((uint64_t)bytes[3] << 24) |
           ((uint64_t)bytes[4] << 32) |
           ((uint64_t)bytes[5] << 40) |
           ((uint64_t)bytes[6] << 48) |
           ((uint64_t)bytes[7] << 56);
}

static void tmpfs_store_le64(uint8_t *bytes, uint64_t value)
{
    uint32_t index;

    for (index = 0; index < 8u; ++index) {
        bytes[index] = (uint8_t)((value >> (index * 8u)) & 0xFFu);
    }
}

struct tmpfs_siphash_work {
    uint64_t v0;
    uint64_t v1;
    uint64_t v2;
    uint64_t v3;
    uint64_t last;
    uint64_t word;
};

static void tmpfs_siphash_round(struct tmpfs_siphash_work *work)
{
    work->v0 += work->v1;
    work->v1 = tmpfs_rotl64(work->v1, 13u);
    work->v1 ^= work->v0;
    work->v0 = tmpfs_rotl64(work->v0, 32u);
    work->v2 += work->v3;
    work->v3 = tmpfs_rotl64(work->v3, 16u);
    work->v3 ^= work->v2;
    work->v0 += work->v3;
    work->v3 = tmpfs_rotl64(work->v3, 21u);
    work->v3 ^= work->v0;
    work->v2 += work->v1;
    work->v1 = tmpfs_rotl64(work->v1, 17u);
    work->v1 ^= work->v2;
    work->v2 = tmpfs_rotl64(work->v2, 32u);
}

/*
 * Keyed SipHash-2-4 PRF; the key never leaves the mount state.  The output
 * is written directly through the caller-provided pointer and every
 * key-derived working/spill value is wiped by a noinline primitive before
 * return so no residual result copy is left on the stack.
 */
__attribute__((noinline))
static void tmpfs_siphash24(uint64_t key_low, uint64_t key_high,
                            const uint8_t *data, size_t length,
                            uint64_t *out)
{
    struct tmpfs_siphash_work work;
    size_t blocks = length / 8u;
    size_t remainder = length % 8u;
    size_t index;

    if (out == 0) {
        return;
    }
    memset(&work, 0, sizeof(work));
    work.v0 = 0x736F6D6570736575ULL ^ key_low;
    work.v1 = 0x646F72616E646F6DULL ^ key_high;
    work.v2 = 0x6C7967656E657261ULL ^ key_low;
    work.v3 = 0x7465646279746573ULL ^ key_high;
    work.last = ((uint64_t)length & 0xFFu) << 56;

    for (index = 0; index < blocks; ++index) {
        work.word = tmpfs_load_le64(data + index * 8u);
        work.v3 ^= work.word;
        tmpfs_siphash_round(&work);
        tmpfs_siphash_round(&work);
        work.v0 ^= work.word;
        tmpfs_secret_wipe(&work.word, sizeof(work.word));
    }
    for (index = 0; index < remainder; ++index) {
        work.last |= (uint64_t)data[blocks * 8u + index] << (index * 8u);
    }
    work.v3 ^= work.last;
    tmpfs_siphash_round(&work);
    tmpfs_siphash_round(&work);
    work.v0 ^= work.last;
    work.v2 ^= 0xFFULL;
    tmpfs_siphash_round(&work);
    tmpfs_siphash_round(&work);
    tmpfs_siphash_round(&work);
    tmpfs_siphash_round(&work);
    *out = work.v0 ^ work.v1 ^ work.v2 ^ work.v3;
    tmpfs_secret_wipe(&work, sizeof(work));
    tmpfs_secret_wipe(&key_low, sizeof(key_low));
    tmpfs_secret_wipe(&key_high, sizeof(key_high));
    __asm__ volatile("" : : "r"(out) : "memory");
}

#define TMPFS_REGISTRY_TAG_VERSION 0x544D504653544148ULL
#define TMPFS_REGISTRY_DOMAIN_LOW 0x52424F5354504154ULL
#define TMPFS_REGISTRY_DOMAIN_HIGH 0x52424F5354504148ULL
#define TMPFS_RESERVATION_TAG_VERSION 0x544D504653525431ULL
#define TMPFS_RESERVATION_DOMAIN_LOW 0x52424F5354505253ULL
#define TMPFS_RESERVATION_DOMAIN_HIGH 0x52424F5354505248ULL
#define TMPFS_REGISTRY_TAG_BASE (232u)
#define TMPFS_REGISTRY_TAG_SIZE (TMPFS_REGISTRY_TAG_BASE + 2u * VFS_NAME_MAX)

/*
 * Constant-time 128-bit equality.  The XOR/OR accumulation and zero-test are
 * branchless and mask based; noinline plus a compiler barrier keep the
 * optimizer from introducing data-dependent control flow or short circuit.
 */
__attribute__((noinline))
static int tmpfs_constant_time_equal_u128(uint64_t left_low,
                                          uint64_t left_high,
                                          uint64_t right_low,
                                          uint64_t right_high)
{
    uint64_t difference;
    uint64_t nonzero;
    uint64_t equal_mask;

    __asm__ volatile("" : : : "memory");
    difference = (left_low ^ right_low) | (left_high ^ right_high);
    difference |= difference >> 32;
    difference |= difference >> 16;
    difference |= difference >> 8;
    difference |= difference >> 4;
    difference |= difference >> 2;
    difference |= difference >> 1;
    /* Bit 63 of (difference | -difference) is 1 iff difference != 0. */
    nonzero = (difference | ((~difference) + 1u)) >> 63;
    equal_mask = nonzero ^ 1u;
    __asm__ volatile("" : : "r"(equal_mask) : "memory");
    return (int)(equal_mask & 1u);
}

static int tmpfs_name_padding_clean(const char *name)
{
    uint32_t index;
    int terminated = 0;

    if (name == 0) {
        return 0;
    }
    for (index = 0; index < VFS_NAME_MAX; ++index) {
        if (terminated != 0) {
            if (name[index] != '\0') {
                return 0;
            }
        } else if (name[index] == '\0') {
            terminated = 1;
        }
    }
    return terminated;
}

/*
 * Pending reservations are concrete, individually authenticated records
 * bound to the exact candidate child node.  The MAC covers the record
 * identity, mount owner/generation, child pointer and intrusive list link so
 * a forged or transplanted record cannot be consumed as quota.
 */
static void tmpfs_reservation_tag(struct tmpfs_state *state,
                                  const struct tmpfs_reservation *reservation,
                                  uint64_t *low_out, uint64_t *high_out)
{
    uint8_t message[56];
    uint64_t low = 0u;
    uint64_t high = 0u;

    if (low_out != 0) {
        *low_out = 0u;
    }
    if (high_out != 0) {
        *high_out = 0u;
    }
    if (state == 0 || reservation == 0 || low_out == 0 || high_out == 0 ||
        tmpfs_lock_guard_held() == 0 ||
        state->owner_id == 0u || state->generation == 0u ||
        state->auth_key == 0u || state->auth_key_high == 0u) {
        return;
    }
    memset(message, 0, sizeof(message));
    tmpfs_store_le64(message, TMPFS_RESERVATION_DOMAIN_LOW);
    tmpfs_store_le64(message + 8u, TMPFS_RESERVATION_TAG_VERSION);
    tmpfs_store_le64(message + 16u, (uint64_t)reservation->magic);
    tmpfs_store_le64(message + 24u, (uint64_t)state->owner_id);
    tmpfs_store_le64(message + 32u, (uint64_t)state->generation);
    tmpfs_store_le64(message + 40u,
                     (uint64_t)(uintptr_t)reservation->child);
    tmpfs_store_le64(message + 48u,
                     (uint64_t)(uintptr_t)reservation->next);
    tmpfs_siphash24(state->auth_key, state->auth_key_high,
                    message, sizeof(message), &low);
    tmpfs_store_le64(message, TMPFS_RESERVATION_DOMAIN_HIGH);
    tmpfs_siphash24(state->auth_key, state->auth_key_high,
                    message, sizeof(message), &high);
    tmpfs_secret_wipe(message, sizeof(message));
    if (low == 0u && high == 0u) {
        low = 1u;
    }
    *low_out = low;
    *high_out = high;
    tmpfs_secret_wipe(&low, sizeof(low));
    tmpfs_secret_wipe(&high, sizeof(high));
}

static void tmpfs_reservation_set_tag(struct tmpfs_state *state,
                                      struct tmpfs_reservation *reservation)
{
    uint64_t low = 0u;
    uint64_t high = 0u;

    if (reservation == 0) {
        return;
    }
    tmpfs_reservation_tag(state, reservation, &low, &high);
    reservation->tag_low = low;
    reservation->tag_high = high;
    tmpfs_secret_wipe(&low, sizeof(low));
    tmpfs_secret_wipe(&high, sizeof(high));
}

static int tmpfs_reservation_record_valid(
    struct tmpfs_state *state, const struct tmpfs_reservation *reservation)
{
    uint64_t expected_low = 0u;
    uint64_t expected_high = 0u;
    int valid;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->owner_id == 0u || state->generation == 0u ||
        state->auth_key == 0u || state->auth_key_high == 0u ||
        reservation == 0 ||
        heap_pointer_valid(reservation, sizeof(*reservation)) == 0 ||
        reservation->magic != TMPFS_RESERVATION_MAGIC ||
        reservation->state_owner_id != state->owner_id ||
        reservation->generation != state->generation ||
        reservation->child == 0 ||
        (reservation->next != 0 &&
         heap_pointer_valid(reservation->next,
                            sizeof(*reservation->next)) == 0) ||
        (reservation->tag_low == 0u && reservation->tag_high == 0u)) {
        return 0;
    }
    tmpfs_reservation_tag(state, reservation,
                          &expected_low, &expected_high);
    valid = tmpfs_constant_time_equal_u128(
        reservation->tag_low, reservation->tag_high,
        expected_low, expected_high);
    tmpfs_secret_wipe(&expected_low, sizeof(expected_low));
    tmpfs_secret_wipe(&expected_high, sizeof(expected_high));
    return valid;
}

static int tmpfs_reservation_binding_valid(
    struct tmpfs_state *state, const struct tmpfs_reservation *reservation)
{
    struct vfs_node *child;

    if (tmpfs_reservation_record_valid(state, reservation) == 0) {
        return 0;
    }
    child = reservation->child;
    if (child == state->root ||
        heap_pointer_valid(child, sizeof(*child)) == 0 ||
        child->root_node != 0u ||
        child->fs_data != state ||
        child->ops != tmpfs_ops() ||
        child->fs_registered != 0u ||
        child->fs_quota_counted > 1u ||
        child->fs_detached != 0u ||
        child->fs_prev != 0 || child->fs_next != 0 ||
        child->fs_detached_prev != 0 ||
        child->fs_detached_next != 0 ||
        child->parent != 0 || child->next_sibling != 0) {
        return 0;
    }
    return 1;
}

static int tmpfs_reservation_list_valid_mode(
    struct tmpfs_state *state, int require_binding)
{
    struct tmpfs_reservation *cursor;
    struct vfs_node **table = 0;
    uint64_t capacity = 0;
    uint64_t pending;
    uint64_t guard = 0;
    int valid = 1;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->pending_reservations > state->max_inodes ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if ((state->pending_reservations == 0u) !=
        (state->reservations == 0)) {
        return 0;
    }
    pending = state->pending_reservations;
    if (require_binding != 0 && pending > 1u) {
        capacity = 2u;
        while (capacity < pending * 2u) {
            if (capacity > ~(uint64_t)0 / 2u) {
                return 0;
            }
            capacity <<= 1;
        }
        if (capacity > (uint64_t)(~(size_t)0) / sizeof(*table) ||
            capacity > ~(uint64_t)0 / sizeof(*table)) {
            return 0;
        }
        table = (struct vfs_node **)kmalloc(
            (size_t)capacity * sizeof(*table));
        if (table == 0) {
            return 0;
        }
        memset(table, 0, (size_t)capacity * sizeof(*table));
    }
    cursor = state->reservations;
    while (cursor != 0) {
        if (guard >= pending || guard >= state->max_inodes ||
            (require_binding != 0
                 ? tmpfs_reservation_binding_valid(state, cursor)
                 : tmpfs_reservation_record_valid(state, cursor)) == 0) {
            valid = 0;
            break;
        }
        if (table != 0) {
            uint64_t slot =
                (((uint64_t)(uintptr_t)cursor->child) >> 4) *
                11400714819323198485ULL & (capacity - 1u);
            uint64_t probes = 0;

            while (table[slot] != 0) {
                if (table[slot] == cursor->child) {
                    valid = 0;
                    break;
                }
                slot = (slot + 1u) & (capacity - 1u);
                probes++;
                if (probes >= capacity) {
                    valid = 0;
                    break;
                }
            }
            if (valid == 0) {
                break;
            }
            table[slot] = cursor->child;
        }
        cursor = cursor->next;
        guard++;
    }
    if (valid != 0 &&
        (cursor != 0 || guard != pending)) {
        valid = 0;
    }
    if (table != 0) {
        tmpfs_secret_wipe(table, (size_t)capacity * sizeof(*table));
        kfree(table);
    }
    return valid;
}

/*
 * Locate a reservation bound to `child` while validating every record in the
 * list individually.  Returns 0 if the list, any record, or any MAC is
 * corrupt; returns 1 with *match_out set to 0 when no record matches the
 * requested child.
 */
static int tmpfs_reservation_locate(struct tmpfs_state *state,
                                    struct vfs_node *child,
                                    struct tmpfs_reservation **prev_out,
                                    struct tmpfs_reservation **match_out)
{
    struct tmpfs_reservation *cursor;
    struct tmpfs_reservation *previous = 0;
    struct tmpfs_reservation *match = 0;
    struct tmpfs_reservation *match_prev = 0;
    uint64_t guard = 0;

    if (prev_out != 0) {
        *prev_out = 0;
    }
    if (match_out != 0) {
        *match_out = 0;
    }
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->pending_reservations > state->max_inodes ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT ||
        (state->pending_reservations == 0u) !=
            (state->reservations == 0)) {
        return 0;
    }
    cursor = state->reservations;
    while (cursor != 0) {
        if (guard >= state->pending_reservations ||
            guard >= state->max_inodes) {
            return 0;
        }
        if (tmpfs_reservation_binding_valid(state, cursor) == 0) {
            return 0;
        }
        if (child != 0 && cursor->child == child) {
            if (match != 0) {
                return 0;
            }
            match = cursor;
            match_prev = previous;
        }
        previous = cursor;
        cursor = cursor->next;
        guard++;
    }
    if (guard != state->pending_reservations) {
        return 0;
    }
    if (prev_out != 0) {
        *prev_out = match_prev;
    }
    if (match_out != 0) {
        *match_out = match;
    }
    return 1;
}

/*
 * 128-bit keyed registry MAC.  Two independent domain-separated SipHash
 * outputs cover the mount generation, mount owner, node identity, all
 * authenticated metadata and the canonical name/target byte arrays.  Tags
 * are never exported; callers can only verify them via the node validity
 * helper.
 */
static void tmpfs_node_registry_tag(struct tmpfs_state *state,
                                    struct vfs_node *node,
                                    uint64_t *low_out,
                                    uint64_t *high_out)
{
    uint8_t message[TMPFS_REGISTRY_TAG_SIZE];
    uint64_t low;
    uint64_t high;

    if (low_out != 0) {
        *low_out = 0u;
    }
    if (high_out != 0) {
        *high_out = 0u;
    }
    if (state == 0 || node == 0 || low_out == 0 || high_out == 0 ||
        tmpfs_lock_guard_held() == 0) {
        return;
    }
    tmpfs_store_le64(message, TMPFS_REGISTRY_DOMAIN_LOW);
    tmpfs_store_le64(message + 8u, TMPFS_REGISTRY_TAG_VERSION);
    tmpfs_store_le64(message + 16u, state->generation);
    tmpfs_store_le64(message + 24u, state->owner_id);
    tmpfs_store_le64(message + 32u, (uint64_t)(uintptr_t)node);
    tmpfs_store_le64(message + 40u, (uint64_t)node->type);
    tmpfs_store_le64(message + 48u, (uint64_t)node->mode);
    tmpfs_store_le64(message + 56u, (uint64_t)node->dev_expose);
    tmpfs_store_le64(message + 64u, (uint64_t)node->root_node);
    tmpfs_store_le64(message + 72u, (uint64_t)node->fs_quota_counted);
    tmpfs_store_le64(message + 80u, (uint64_t)node->fs_detached);
    tmpfs_store_le64(message + 88u, node->size);
    tmpfs_store_le64(message + 96u, node->fs_accounted_size);
    tmpfs_store_le64(message + 104u, (uint64_t)(uintptr_t)node->parent);
    tmpfs_store_le64(message + 112u,
                     (uint64_t)(uintptr_t)node->first_child);
    tmpfs_store_le64(message + 120u,
                     (uint64_t)(uintptr_t)node->next_sibling);
    tmpfs_store_le64(message + 128u,
                     (uint64_t)(uintptr_t)node->fs_prev);
    tmpfs_store_le64(message + 136u,
                     (uint64_t)(uintptr_t)node->fs_next);
    tmpfs_store_le64(message + 144u,
                     (uint64_t)(uintptr_t)node->fs_detached_next);
    tmpfs_store_le64(message + 152u,
                     (uint64_t)(uintptr_t)node->fs_detached_prev);
    tmpfs_store_le64(message + 160u,
                     (uint64_t)(uintptr_t)node->private);
    /* Lifecycle/ownership fields are authenticated alongside metadata. */
    tmpfs_store_le64(message + 168u, (uint64_t)node->refs);
    tmpfs_store_le64(message + 176u, (uint64_t)node->fail_closed);
    tmpfs_store_le64(message + 184u, (uint64_t)node->fs_registered);
    tmpfs_store_le64(message + 192u,
                     (uint64_t)(uintptr_t)node->fs_data);
    tmpfs_store_le64(message + 200u,
                     (uint64_t)(uintptr_t)node->ops);
    tmpfs_store_le64(message + 208u, (uint64_t)node->capacity);
    tmpfs_store_le64(message + 216u, (uint64_t)(uintptr_t)node->data);
    tmpfs_store_le64(message + 224u, (uint64_t)node->fs_visit_epoch);
    memset(message + TMPFS_REGISTRY_TAG_BASE, 0, 2u * VFS_NAME_MAX);
    memmove(message + TMPFS_REGISTRY_TAG_BASE, node->target, VFS_NAME_MAX);
    memmove(message + TMPFS_REGISTRY_TAG_BASE + VFS_NAME_MAX, node->name,
            VFS_NAME_MAX);
    low = 0u;
    high = 0u;
    tmpfs_siphash24(state->auth_key, state->auth_key_high,
                    message, sizeof(message), &low);
    tmpfs_store_le64(message, TMPFS_REGISTRY_DOMAIN_HIGH);
    tmpfs_siphash24(state->auth_key, state->auth_key_high,
                    message, sizeof(message), &high);
    tmpfs_secret_wipe(message, sizeof(message));
    if (low == 0u && high == 0u) {
        low = 1u;
    }
    *low_out = low;
    *high_out = high;
    tmpfs_secret_wipe(&low, sizeof(low));
    tmpfs_secret_wipe(&high, sizeof(high));
}

static int tmpfs_state_base_owned_valid(struct tmpfs_state *state)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->magic != TMPFS_STATE_MAGIC ||
        state->owner_id == 0u || state->generation == 0u ||
        state->auth_key == 0u || state->auth_key_high == 0u ||
        state->quarantine_cleanup != 0u ||
        state->quarantine_serial != 0u ||
        state->validation_failed != 0u ||
        state->root == 0 ||
        heap_pointer_valid(state->root, sizeof(*state->root)) == 0 ||
        state->root->fs_data != state ||
        state->root->ops != tmpfs_ops() ||
        state->root->fs_registered != 1u ||
        state->root->root_node != 1u) {
        return 0;
    }
    return 1;
}

static void tmpfs_set_registry_tag(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    if (state == 0 || node == 0 || tmpfs_lock_guard_held() == 0) {
        return;
    }
    tmpfs_node_registry_tag(state, node, &node->fs_registry_tag,
                            &node->fs_registry_tag_high);
}

static void tmpfs_set_visit_epoch(struct tmpfs_state *state,
                                  struct vfs_node *node, uint32_t epoch)
{
    if (tmpfs_lock_guard_held() == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    node->fs_visit_epoch = epoch;
    if (state != 0 &&
        heap_pointer_valid(state, sizeof(*state)) != 0 &&
        node->fs_data == state && node->ops == tmpfs_ops() &&
        node->fs_registered == 1u &&
        state->auth_key != 0u && state->auth_key_high != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
}

static int tmpfs_state_quarantine_valid(struct tmpfs_state *state);

static void tmpfs_refresh_registry_tag_node(struct vfs_node *node)
{
    struct tmpfs_state *state;

    if (tmpfs_lock_guard_held() == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_registered != 1u || node->ops != tmpfs_ops() ||
        node->fs_data == 0) {
        return;
    }
    state = (struct tmpfs_state *)node->fs_data;
    if (tmpfs_state_base_owned_valid(state) == 0 &&
        (state == 0 ||
         heap_pointer_valid(state, sizeof(*state)) == 0 ||
         tmpfs_state_quarantine_valid(state) == 0)) {
        return;
    }
    tmpfs_node_registry_tag(state, node, &node->fs_registry_tag,
                            &node->fs_registry_tag_high);
}

static void tmpfs_link_changed(struct vfs_node *node)
{
    tmpfs_refresh_registry_tag_node(node);
}

static int tmpfs_registry_tag_matches(struct tmpfs_state *state,
                                      struct vfs_node *node)
{
    uint64_t expected_low;
    uint64_t expected_high;

    if (tmpfs_lock_guard_held() == 0 ||
        state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->owner_id == 0u || state->generation == 0u ||
        state->auth_key == 0u || state->auth_key_high == 0u ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u ||
        (node->fs_registry_tag == 0u &&
         node->fs_registry_tag_high == 0u)) {
        return 0;
    }
    tmpfs_node_registry_tag(state, node, &expected_low, &expected_high);
    {
        int valid = tmpfs_constant_time_equal_u128(
            node->fs_registry_tag, node->fs_registry_tag_high,
            expected_low, expected_high);

        tmpfs_secret_wipe(&expected_low, sizeof(expected_low));
        tmpfs_secret_wipe(&expected_high, sizeof(expected_high));
        return valid;
    }
}

static int tmpfs_registry_tag_valid(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    if (tmpfs_lock_guard_held() == 0 ||
        tmpfs_state_base_owned_valid(state) == 0) {
        return 0;
    }
    return tmpfs_registry_tag_matches(state, node);
}

static uint64_t tmpfs_physical_limit(void)
{
    uint64_t max_blocks =
        (TMPFS_MAX_FILE_BYTES / TMPFS_BLOCK_SIZE) +
        TMPFS_MAX_INODES_LIMIT;

    return TMPFS_MAX_FILE_BYTES +
           max_blocks *
               (TMPFS_BLOCK_SIZE + sizeof(struct tmpfs_block) +
                sizeof(struct tmpfs_block_data)) +
           (max_blocks + 3u * TMPFS_MAX_INODES_LIMIT) *
               sizeof(struct tmpfs_radix) +
           TMPFS_MAX_INODES_LIMIT * sizeof(struct tmpfs_inode) +
           TMPFS_MAX_INODES_LIMIT * sizeof(struct tmpfs_reservation);
}

/*
 * Per-mount physical quota: logical bytes cover block payload capacity for
 * dense files, with bounded metadata/block-rounding headroom proportional to
 * the mount byte limit plus a fixed small-file allowance.  This prevents
 * thousands of 1-byte files from amplifying heap usage far past max_bytes.
 */
static uint64_t tmpfs_mount_physical_limit(struct tmpfs_state *state)
{
    uint64_t max_bytes;
    uint64_t overhead;

    if (state == 0) {
        return 0;
    }
    max_bytes = state->max_bytes;
    if (max_bytes > TMPFS_MAX_BYTES_LIMIT) {
        return 0;
    }
    overhead = max_bytes / 4u + 64u * 1024u;
    if (max_bytes > ~(uint64_t)0 - overhead) {
        return ~(uint64_t)0;
    }
    max_bytes += overhead;
    if (max_bytes > tmpfs_physical_limit()) {
        max_bytes = tmpfs_physical_limit();
    }
    return max_bytes;
}

/*
 * Combined per-mount heap budget.  In addition to the explicit physical
 * metadata/payload accounting, charge every registered vfs_node against the
 * mount's derived physical limit so low max_bytes/high max_inodes mounts
 * cannot amplify node allocations without bound.
 */
static int tmpfs_combined_budget_can_add(struct tmpfs_state *state,
                                         uint64_t extra_bytes,
                                         uint64_t extra_nodes)
{
    uint64_t limit;
    uint64_t nodes;
    uint64_t node_bytes;
    uint64_t used;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT ||
        state->inodes_used > state->max_inodes ||
        extra_nodes > state->max_inodes - state->inodes_used) {
        return 0;
    }
    limit = tmpfs_mount_physical_limit(state);
    if (limit == 0 || limit > tmpfs_physical_limit()) {
        return 0;
    }
    /*
     * Node allocations are bounded by the mount's explicit inode limit.
     * Reserve that configured allowance on top of the physical limit so a
     * legitimate high max_inodes / small max_bytes mount (used by
     * large-directory stress tests) is not rejected, while allocations
     * remain bounded by max_inodes and the global physical ceiling.
     */
    if (state->max_inodes >
        (~(uint64_t)0 - limit) / sizeof(struct vfs_node)) {
        return 0;
    }
    limit += state->max_inodes * sizeof(struct vfs_node);
    if (state->physical_bytes > ~(uint64_t)0 - extra_bytes ||
        state->physical_bytes + extra_bytes > limit) {
        return 0;
    }
    used = state->physical_bytes + extra_bytes;
    nodes = state->inodes_used + extra_nodes;
    if (nodes > ~(uint64_t)0 / sizeof(struct vfs_node)) {
        return 0;
    }
    node_bytes = nodes * sizeof(struct vfs_node);
    if (node_bytes > limit - used) {
        return 0;
    }
    return 1;
}

static int tmpfs_physical_can_add(struct tmpfs_state *state, uint64_t bytes,
                                  uint64_t blocks)
{
    uint64_t limit;

    if (state == 0) {
        return 0;
    }
    limit = tmpfs_mount_physical_limit(state);
    if (limit == 0 || limit > tmpfs_physical_limit()) {
        return 0;
    }
    if (blocks > ~(uint64_t)0 - state->physical_blocks ||
        bytes > ~(uint64_t)0 - state->physical_bytes) {
        return 0;
    }
    if (state->physical_blocks + blocks >
        (UINT64_MAX - state->physical_bytes) / TMPFS_BLOCK_SIZE) {
        return 0;
    }
    if (state->physical_bytes + bytes > limit) {
        return 0;
    }
    if ((state->physical_blocks + blocks) * TMPFS_BLOCK_SIZE >
        state->physical_bytes + bytes) {
        return 0;
    }
    if (tmpfs_combined_budget_can_add(state, bytes, 0) == 0) {
        return 0;
    }
    if (bytes > (uint64_t)(~(size_t)0) ||
        (size_t)bytes > (size_t)(~(size_t)0) - (size_t)TMPFS_HEAP_RESERVE ||
        heap_free_space() <
            (size_t)bytes + (size_t)TMPFS_HEAP_RESERVE) {
        return 0;
    }
    return 1;
}

static void tmpfs_physical_add(struct tmpfs_state *state, uint64_t bytes,
                               uint64_t blocks)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0) {
        return;
    }
    if (blocks > ~(uint64_t)0 - state->physical_blocks) {
        state->physical_blocks = ~(uint64_t)0;
    } else {
        state->physical_blocks += blocks;
    }
    if (bytes > ~(uint64_t)0 - state->physical_bytes) {
        state->physical_bytes = ~(uint64_t)0;
    } else {
        state->physical_bytes += bytes;
    }
}

static void tmpfs_state_fail_closed(struct tmpfs_state *state);

static int tmpfs_physical_sub(struct tmpfs_state *state, uint64_t bytes,
                              uint64_t blocks)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        bytes > state->physical_bytes || blocks > state->physical_blocks) {
        if (state != 0 &&
            heap_pointer_valid(state, sizeof(*state)) != 0) {
            tmpfs_state_fail_closed(state);
        }
        return -1;
    }
    state->physical_blocks -= blocks;
    state->physical_bytes -= bytes;
    return 0;
}

static int tmpfs_registry_contains(struct tmpfs_state *state,
                                   struct vfs_node *node);

static struct tmpfs_state *tmpfs_state_of_candidate(struct vfs_node *node)
{
    struct tmpfs_state *state;

    if (tmpfs_lock_guard_held() == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_data == 0 || node->ops != tmpfs_ops()) {
        return 0;
    }
    state = (struct tmpfs_state *)node->fs_data;
    if (tmpfs_state_base_owned_valid(state) == 0 ||
        node->fs_data != state) {
        return 0;
    }
    return state;
}

static struct tmpfs_state *tmpfs_state_of(struct vfs_node *node)
{
    struct tmpfs_state *state;

    if (tmpfs_lock_guard_held() == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_data == 0 || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u) {
        return 0;
    }
    state = (struct tmpfs_state *)node->fs_data;
    /*
     * The per-node MAC authenticates fs_registered, fs_data, ops, the
     * pointer identity and both registry links in O(1).  A full registry
     * walk would make every hot operation O(N) under the global VFS lock;
     * bounded chain walks remain on explicit/full audit and mutation paths.
     */
    if (tmpfs_state_base_owned_valid(state) == 0 ||
        tmpfs_registry_tag_valid(state, node) == 0) {
        return 0;
    }
    return state;
}

static void tmpfs_state_touch(struct tmpfs_state *state)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0) {
        return;
    }
    if (state->mutation_version == ~(uint64_t)0) {
        state->mutation_version = 1;
        state->validated_version = 0;
    } else {
        state->mutation_version++;
    }
}

static void tmpfs_state_fail_closed(struct tmpfs_state *state)
{
    uint64_t serial;

    if (state == 0 || tmpfs_lock_guard_held() == 0) {
        return;
    }
    /*
     * Permanently invalidate this mount.  Magic zero rejects every normal
     * operation through tmpfs_state_of(), while the preserved quarantine
     * identity (owner_id + quarantine_serial) lets release-time cleanup
     * recognize and reclaim the quarantined state without re-enabling it.
     */
    serial = __atomic_add_fetch(&tmpfs_quarantine_serial, 1u,
                                __ATOMIC_ACQ_REL);
    if (serial == 0u) {
        serial = __atomic_add_fetch(&tmpfs_quarantine_serial, 1u,
                                    __ATOMIC_ACQ_REL);
    }
    state->quarantine_serial = serial;
    state->quarantine_cleanup = 1u;
    state->magic = 0;
    state->validated_version = 0;
    state->validation_failed = 1u;
}

static int tmpfs_state_quarantine_valid(struct tmpfs_state *state)
{
    if (state == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        (state->magic != 0u && state->magic != TMPFS_STATE_MAGIC) ||
        state->owner_id == 0u ||
        state->auth_key == 0u || state->auth_key_high == 0u ||
        state->max_bytes == 0u ||
        state->max_bytes > TMPFS_MAX_BYTES_LIMIT ||
        state->max_inodes == 0u ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT ||
        state->inodes_used > state->max_inodes ||
        state->refs == 0u || state->refs == ~(uint64_t)0 ||
        state->quarantine_cleanup == 0u ||
        state->quarantine_serial == 0u ||
        state->validation_failed == 0u) {
        return 0;
    }
    return 1;
}

static int tmpfs_device_name_valid(const char *name)
{
    uint32_t index;

    if (name == 0 || tmpfs_name_padding_clean(name) == 0) {
        return 0;
    }
    for (index = 0; index < VFS_NAME_MAX; ++index) {
        unsigned char value = (unsigned char)name[index];

        if (value == 0) {
            return index != 0 ? 1 : 0;
        }
        if ((value >= 'a' && value <= 'z') ||
            (value >= 'A' && value <= 'Z') ||
            (value >= '0' && value <= '9') ||
            value == '_' || value == '-') {
            continue;
        }
        return 0;
    }
    return 0;
}

static int tmpfs_device_target_valid(const char *target)
{
    uint32_t index;

    if (target == 0 || tmpfs_name_padding_clean(target) == 0) {
        return 0;
    }
    for (index = 0; index < VFS_NAME_MAX; ++index) {
        unsigned char value = (unsigned char)target[index];

        if (value == 0) {
            return index != 0 ? 1 : 0;
        }
        if ((value >= 'a' && value <= 'z') ||
            (value >= 'A' && value <= 'Z') ||
            (value >= '0' && value <= '9') ||
            value == '_' || value == '-') {
            continue;
        }
        return 0;
    }
    return 0;
}

static int tmpfs_block_data_valid(struct tmpfs_state *state,
                                  struct tmpfs_block *block)
{
    const struct tmpfs_block_data *header;
    uintptr_t address;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        block == 0 || heap_pointer_valid_exact(block, sizeof(*block)) == 0 ||
        block->data == 0) {
        return 0;
    }
    address = (uintptr_t)block->data;
    if (address < sizeof(struct tmpfs_block_data)) {
        return 0;
    }
    header = (const struct tmpfs_block_data *)
        (address - sizeof(struct tmpfs_block_data));
    if (heap_pointer_valid_exact(
            header, sizeof(*header) + TMPFS_BLOCK_SIZE) == 0) {
        return 0;
    }
    return header->magic == TMPFS_BLOCK_DATA_MAGIC &&
           header->state_owner_id == state->owner_id &&
           header->owner_id == block->owner_id &&
           header->owner == block &&
           header->inode_owner != 0 &&
           header->inode_owner == block->inode_owner;
}

static int tmpfs_block_owned_valid(struct tmpfs_state *state,
                                   struct tmpfs_block *block,
                                   struct tmpfs_inode *inode)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        block == 0 || inode == 0 ||
        heap_pointer_valid_exact(block, sizeof(*block)) == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        inode->inode_id == 0u ||
        inode->state_owner_id != state->owner_id ||
        inode->owner_id != state->owner_id ||
        inode->magic != TMPFS_INODE_MAGIC) {
        return 0;
    }
    return block->magic == TMPFS_BLOCK_MAGIC &&
           block->state_owner_id == state->owner_id &&
           block->owner_id == inode->inode_id &&
           block->inode_owner == inode &&
           tmpfs_block_data_valid(state, block) != 0;
}

static int tmpfs_radix_node_owned(struct tmpfs_state *state,
                                  struct tmpfs_radix *node,
                                  struct tmpfs_inode *inode)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || inode == 0 ||
        heap_pointer_valid_exact(node, sizeof(*node)) == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        inode->inode_id == 0u ||
        inode->state_owner_id != state->owner_id ||
        inode->owner_id != state->owner_id ||
        inode->magic != TMPFS_INODE_MAGIC) {
        return 0;
    }
    return node->magic == TMPFS_RADIX_MAGIC &&
           node->state_owner_id == state->owner_id &&
           node->owner_id == inode->inode_id &&
           node->inode_owner == inode;
}

static int tmpfs_inode_owned(struct tmpfs_state *state,
                             struct tmpfs_inode *inode)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        inode == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0) {
        return 0;
    }
    return inode->magic == TMPFS_INODE_MAGIC &&
           inode->state_owner_id == state->owner_id &&
           inode->owner_id == state->owner_id &&
           inode->inode_id != 0;
}

static uint64_t tmpfs_inode_id_hash(uint64_t id)
{
    id ^= id >> 33;
    id *= 0xFF51AFD7ED558CCDULL;
    id ^= id >> 33;
    id *= 0xC4CEB9FE1A85EC53ULL;
    return id ^ (id >> 33);
}

static int tmpfs_inode_ids_unique(struct tmpfs_state *state)
{
    struct vfs_node *cursor;
    uint64_t count = 0;
    uint64_t capacity;
    uint64_t *table;
    uint64_t guard = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0) {
        return 0;
    }
    cursor = state->nodes;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)cursor->private;

            if (tmpfs_inode_owned(state, inode) == 0 ||
                inode->inode_id == 0u) {
                return 0;
            }
            count++;
        }
        cursor = cursor->fs_next;
        guard++;
    }
    if (cursor != 0 || count > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if (count <= 8u) {
        struct vfs_node *outer = state->nodes;
        uint64_t outer_guard = 0;

        while (outer != 0 && outer_guard < state->max_inodes) {
            struct tmpfs_inode *outer_inode = 0;

            if (heap_pointer_valid(outer, sizeof(*outer)) == 0) {
                return 0;
            }
            if (outer->type == VFS_NODE_FILE && outer->private != 0) {
                outer_inode = (struct tmpfs_inode *)outer->private;
                if (tmpfs_inode_owned(state, outer_inode) == 0 ||
                    outer_inode->inode_id == 0u) {
                    return 0;
                }
                {
                    struct vfs_node *inner = outer->fs_next;
                    uint64_t inner_guard = 0;

                    while (inner != 0 &&
                           inner_guard < state->max_inodes) {
                        if (heap_pointer_valid(inner, sizeof(*inner)) ==
                            0) {
                            return 0;
                        }
                        if (inner->type == VFS_NODE_FILE &&
                            inner->private != 0) {
                            struct tmpfs_inode *inner_inode =
                                (struct tmpfs_inode *)inner->private;

                            if (tmpfs_inode_owned(state, inner_inode) ==
                                    0 ||
                                inner_inode->inode_id == 0u) {
                                return 0;
                            }
                            if (inner_inode->inode_id ==
                                outer_inode->inode_id) {
                                return 0;
                            }
                        }
                        inner = inner->fs_next;
                        inner_guard++;
                    }
                    if (inner != 0) {
                        return 0;
                    }
                }
            }
            outer = outer->fs_next;
            outer_guard++;
        }
        return outer == 0 ? 1 : 0;
    }
    capacity = 16u;
    while (capacity < count * 2u &&
           capacity < 2u * TMPFS_MAX_INODES_LIMIT) {
        capacity <<= 1;
    }
    if (capacity < count * 2u) {
        return 0;
    }
    table = (uint64_t *)kmalloc((size_t)capacity * sizeof(uint64_t));
    if (table == 0) {
        return 0;
    }
    memset(table, 0, (size_t)capacity * sizeof(uint64_t));
    cursor = state->nodes;
    guard = 0;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            tmpfs_secret_wipe(table, (size_t)capacity * sizeof(uint64_t));
            kfree(table);
            return 0;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)cursor->private;

            if (tmpfs_inode_owned(state, inode) == 0 ||
                inode->inode_id == 0u) {
                tmpfs_secret_wipe(table,
                                  (size_t)capacity * sizeof(uint64_t));
                kfree(table);
                return 0;
            }
            {
                uint64_t id = inode->inode_id;
                uint64_t slot =
                    tmpfs_inode_id_hash(id) & (capacity - 1u);

                for (;;) {
                    if (table[slot] == 0u) {
                        table[slot] = id;
                        break;
                    }
                    if (table[slot] == id) {
                        tmpfs_secret_wipe(
                            table, (size_t)capacity * sizeof(uint64_t));
                        kfree(table);
                        return 0;
                    }
                    slot = (slot + 1u) & (capacity - 1u);
                }
            }
        }
        cursor = cursor->fs_next;
        guard++;
        tmpfs_work_add(1);
    }
    tmpfs_secret_wipe(table, (size_t)capacity * sizeof(uint64_t));
    kfree(table);
    return cursor == 0 ? 1 : 0;
}

static int tmpfs_node_fields_valid_mode(struct tmpfs_state *state,
                                        struct vfs_node *node,
                                        int allow_zero_ref);
static int tmpfs_node_links_valid(struct tmpfs_state *state,
                                  struct vfs_node *node);

static int tmpfs_state_sane_mode_internal(struct tmpfs_state *state,
                                          int allow_zero_ref,
                                          int check_reservations)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->magic != TMPFS_STATE_MAGIC) {
        return 0;
    }
    /*
     * Quarantine is permanent for the lifetime of this state.  Restoring
     * magic alone must never resurrect a state that failed validation; only
     * explicit re-initialization (a fresh state object) is allowed.
     */
    if (state->quarantine_cleanup != 0u ||
        state->quarantine_serial != 0u ||
        state->validation_failed != 0u) {
        return 0;
    }
    tmpfs_work_add(1);
    if (state->owner_id == 0 || state->auth_key == 0 ||
        state->auth_key_high == 0 || state->root == 0 ||
        heap_pointer_valid(state->root, sizeof(struct vfs_node)) == 0) {
        return 0;
    }
    /*
     * The root is mandatory on every validation path, including local-mode
     * hot operations.  A live mount with a missing or malformed root must
     * fail closed instead of operating on orphaned non-root nodes.
     */
    if (state->root->type != VFS_NODE_DIR ||
        state->root->root_node != 1u ||
        state->root->name[0] != '/' ||
        state->root->name[1] != '\0' ||
        state->root->parent != 0 || state->root->next_sibling != 0 ||
        state->root->fs_data != state ||
        state->root->ops != tmpfs_ops() ||
        state->root->fs_registered != 1u ||
        state->root->fs_quota_counted != 1u ||
        state->root->fs_detached != 0u ||
        state->root->fs_next != 0 ||
        tmpfs_registry_tag_valid(state, state->root) == 0) {
        return 0;
    }
    if (state->root->fs_prev == 0) {
        if (state->nodes != state->root) {
            return 0;
        }
    } else {
        struct vfs_node *root_prev = state->root->fs_prev;

        if (root_prev == state->root ||
            heap_pointer_valid(root_prev, sizeof(*root_prev)) == 0 ||
            root_prev->fs_data != state ||
            root_prev->ops != tmpfs_ops() ||
            root_prev->fs_quota_counted != 1u ||
            root_prev->fs_registered != 1u ||
            root_prev->fs_next != state->root ||
            tmpfs_node_fields_valid_mode(state, root_prev,
                                         allow_zero_ref) == 0 ||
            tmpfs_registry_tag_valid(state, root_prev) == 0) {
            return 0;
        }
    }
    /*
     * Authenticate the registry head and its immediate successor in O(1).
     * This rejects corrupted head/middle fs_next links that would otherwise
     * let a later local check accept a node reached through a tampered link.
     */
    if (state->nodes == 0 ||
        heap_pointer_valid(state->nodes, sizeof(*state->nodes)) == 0 ||
        state->nodes->fs_data != state ||
        state->nodes->ops != tmpfs_ops() ||
        state->nodes->fs_registered != 1u ||
        state->nodes->fs_prev != 0 ||
        state->nodes->fs_detached > 1u ||
        tmpfs_registry_tag_valid(state, state->nodes) == 0) {
        return 0;
    }
    if (state->nodes->fs_next != 0) {
        struct vfs_node *head_next = state->nodes->fs_next;

        if (head_next == state->nodes ||
            heap_pointer_valid(head_next, sizeof(*head_next)) == 0 ||
            head_next->fs_data != state ||
            head_next->ops != tmpfs_ops() ||
            head_next->fs_registered != 1u ||
            head_next->fs_prev != state->nodes ||
            head_next->fs_detached > 1u ||
            tmpfs_registry_tag_valid(state, head_next) == 0) {
            return 0;
        }
    }
    if (state->max_bytes == 0 ||
        state->max_bytes > TMPFS_MAX_BYTES_LIMIT) {
        return 0;
    }
    if (state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if (state->bytes_used > state->max_bytes ||
        state->bytes_peak < state->bytes_used ||
        state->bytes_peak > state->max_bytes) {
        return 0;
    }
    if (state->inodes_used < 1 || state->inodes_used > state->max_inodes) {
        return 0;
    }
    if (state->refs == 0 || state->refs == ~(uint64_t)0) {
        return 0;
    }
    if (state->pending_reservations > state->max_inodes ||
        state->pending_reservations > ~(uint64_t)0 - state->refs ||
        state->refs + state->pending_reservations != state->inodes_used ||
        (check_reservations != 0 &&
         tmpfs_reservation_list_valid_mode(state, 1) == 0)) {
        return 0;
    }
    if (state->inodes_used == 0) {
        return 0;
    }
    if (state->physical_blocks > ~(uint64_t)0 / TMPFS_BLOCK_SIZE ||
        state->physical_blocks > TMPFS_VALIDATE_MAX_BLOCKS ||
        state->physical_radix_nodes > TMPFS_VALIDATE_MAX_RADIX ||
        state->physical_inode_structs > TMPFS_MAX_INODES_LIMIT ||
        state->physical_bytes > tmpfs_mount_physical_limit(state) ||
        tmpfs_combined_budget_can_add(state, 0u, 0u) == 0) {
        return 0;
    }
    {
        uint64_t expected =
            state->physical_blocks *
                (sizeof(struct tmpfs_block) +
                 sizeof(struct tmpfs_block_data) + TMPFS_BLOCK_SIZE) +
            state->physical_radix_nodes * sizeof(struct tmpfs_radix) +
            state->physical_inode_structs * sizeof(struct tmpfs_inode) +
            state->pending_reservations *
                sizeof(struct tmpfs_reservation);

        if (expected != state->physical_bytes) {
            return 0;
        }
    }
    if (tmpfs_node_fields_valid_mode(state, state->root,
                                     allow_zero_ref) == 0 ||
        tmpfs_node_links_valid(state, state->root) == 0) {
        return 0;
    }
    return 1;
}

static int tmpfs_state_sane_mode(struct tmpfs_state *state)
{
    return tmpfs_state_sane_mode_internal(state, 0, 1);
}

static int tmpfs_state_sane_mode_local(struct tmpfs_state *state,
                                       int allow_zero_ref)
{
    return tmpfs_state_sane_mode_internal(state, allow_zero_ref, 0);
}

static int tmpfs_node_fields_valid_mode(struct tmpfs_state *state,
                                        struct vfs_node *node,
                                        int allow_zero_ref)
{
    if (tmpfs_lock_guard_held() == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    tmpfs_work_add(1);
    if (node->type != VFS_NODE_DIR && node->type != VFS_NODE_FILE &&
        node->type != VFS_NODE_DEV) {
        return 0;
    }
    if (node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_quota_counted != 1u || node->fs_registered != 1u ||
        node->mode > 0777u ||
        (allow_zero_ref == 0 && node->refs == 0u)) {
        return 0;
    }
    if (tmpfs_name_padding_clean(node->name) == 0 ||
        tmpfs_name_padding_clean(node->target) == 0) {
        return 0;
    }
    if (node == state->root) {
        if (node->root_node != 1u || node->type != VFS_NODE_DIR ||
            node->name[0] != '/' || node->name[1] != '\0') {
            return 0;
        }
    } else if (node->root_node != 0u ||
               vfs_name_valid(node->name) == 0 ||
               (node->type == VFS_NODE_DEV &&
                tmpfs_device_name_valid(node->name) == 0)) {
        return 0;
    }
    if (node->type != VFS_NODE_DEV && node->dev_expose != 0u) {
        return 0;
    }
    if (node->type == VFS_NODE_DIR) {
        if (node->target[0] != '\0' || node->size != 0 ||
            node->fs_accounted_size != 0 ||
            node->private != 0 || node->data != 0 ||
            node->capacity != 0) {
            return 0;
        }
    } else if (node->type == VFS_NODE_DEV) {
        if (node->dev_expose > 1u ||
            tmpfs_device_target_valid(node->target) == 0 ||
            node->size != 0 || node->fs_accounted_size != 0 ||
            node->private != 0 || node->data != 0 ||
            node->capacity != 0) {
            return 0;
        }
    } else {
        if (node->target[0] != '\0') {
            return 0;
        }
        if (node->size > TMPFS_MAX_FILE_BYTES ||
            node->fs_accounted_size != node->size ||
            node->fs_accounted_size > state->bytes_used ||
            (node->size > 0u && node->private == 0) ||
            node->data != 0 || node->capacity != 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_node_fields_valid(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    return tmpfs_node_fields_valid_mode(state, node, 0);
}

static struct tmpfs_inode *tmpfs_inode_of(struct vfs_node *node)
{
    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->type != VFS_NODE_FILE ||
        heap_pointer_valid_exact(node->private,
                                 sizeof(struct tmpfs_inode)) == 0 ||
        ((struct tmpfs_inode *)node->private)->magic !=
            TMPFS_INODE_MAGIC) {
        return 0;
    }
    return (struct tmpfs_inode *)node->private;
}

static int tmpfs_radix_valid_local(struct tmpfs_state *state,
                                   struct tmpfs_radix *node, int shift,
                                   uint64_t base_index, uint64_t max_blocks,
                                   struct tmpfs_inode *inode,
                                   uint64_t *block_count,
                                   uint64_t *radix_bytes,
                                   uint64_t *radix_count,
                                   uint64_t *block_bytes,
                                   uint64_t *prev_block,
                                   uint64_t *extent_count)
{
    uint32_t slot;
    uint32_t entries = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || inode == 0 ||
        heap_pointer_valid_exact(node, sizeof(*node)) == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        node->magic != TMPFS_RADIX_MAGIC ||
        node->state_owner_id != state->owner_id ||
        node->owner_id != inode->inode_id ||
        node->inode_owner != inode ||
        node->base_index != base_index ||
        node->level != (uint32_t)shift ||
        prev_block == 0 || extent_count == 0 ||
        *radix_bytes > ~(uint64_t)0 - sizeof(struct tmpfs_radix)) {
        return 0;
    }
    tmpfs_work_add(1);
    *radix_bytes += sizeof(struct tmpfs_radix);
    if (radix_count != 0) {
        (*radix_count)++;
    }
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t index;

        if (entry == 0) {
            continue;
        }
        index = base_index + ((uint64_t)slot << (unsigned)shift);
        if (index >= max_blocks) {
            return 0;
        }
        if (shift == 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (heap_pointer_valid_exact(block, sizeof(*block)) == 0 ||
                block->magic != TMPFS_BLOCK_MAGIC ||
                block->state_owner_id != state->owner_id ||
                block->owner_id != inode->inode_id ||
                block->inode_owner != inode ||
                block->index != index || block->data == 0 ||
                block->next != 0 ||
                tmpfs_block_data_valid(state, block) == 0 ||
                *block_count >= max_blocks ||
                *block_bytes >
                    ~(uint64_t)0 -
                        (sizeof(struct tmpfs_block) +
                         sizeof(struct tmpfs_block_data) +
                         TMPFS_BLOCK_SIZE)) {
                return 0;
            }
            if (*prev_block == ~(uint64_t)0 ||
                index != *prev_block + 1u) {
                if (*extent_count >= TMPFS_MAX_FILE_EXTENTS) {
                    return 0;
                }
                (*extent_count)++;
            }
            *prev_block = index;
            (*block_count)++;
            *block_bytes += sizeof(struct tmpfs_block) +
                            sizeof(struct tmpfs_block_data) +
                            TMPFS_BLOCK_SIZE;
        } else if (shift != (int)TMPFS_RADIX_ROOT_SHIFT &&
                   shift != (int)TMPFS_RADIX_SHIFT) {
            return 0;
        } else if (tmpfs_radix_valid_local(
                       state, (struct tmpfs_radix *)entry,
                       shift - (int)TMPFS_RADIX_SHIFT, index,
                       max_blocks, inode, block_count, radix_bytes,
                       radix_count, block_bytes, prev_block,
                       extent_count) == 0) {
            return 0;
        }
        entries++;
    }
    return entries != 0 ? 1 : 0;
}

static uint64_t tmpfs_inode_max_blocks(uint64_t size)
{
    if (size == 0u || size > TMPFS_MAX_FILE_BYTES) {
        return 0u;
    }
    return (size + TMPFS_BLOCK_SIZE - 1u) / TMPFS_BLOCK_SIZE;
}

static int tmpfs_inode_tree_valid(struct tmpfs_state *state,
                                  struct tmpfs_inode *inode,
                                  uint64_t size, uint64_t *out_bytes,
                                  uint64_t *out_blocks, uint64_t *out_radix)
{
    uint64_t max_blocks;
    uint64_t block_count = 0;
    uint64_t radix_bytes = 0;
    uint64_t radix_count = 0;
    uint64_t block_bytes = 0;
    uint64_t prev_block = ~(uint64_t)0;
    uint64_t extent_count = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        inode == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        inode->root == 0 || size == 0u ||
        size > TMPFS_MAX_FILE_BYTES) {
        return 0;
    }
    max_blocks = (size + TMPFS_BLOCK_SIZE - 1u) / TMPFS_BLOCK_SIZE;
    if (max_blocks == 0 ||
        tmpfs_radix_valid_local(state, inode->root,
                                (int)TMPFS_RADIX_ROOT_SHIFT, 0,
                                max_blocks, inode,
                                &block_count, &radix_bytes, &radix_count,
                                &block_bytes, &prev_block,
                                &extent_count) == 0 ||
        block_count == 0 || block_count > max_blocks ||
        inode->sparse_holes != max_blocks - block_count ||
        extent_count == 0 || extent_count > TMPFS_MAX_FILE_EXTENTS ||
        inode->extents != extent_count ||
        radix_bytes > ~(uint64_t)0 - sizeof(struct tmpfs_inode) ||
        radix_bytes + sizeof(struct tmpfs_inode) >
            ~(uint64_t)0 - block_bytes) {
        return 0;
    }
    if (out_bytes != 0) {
        *out_bytes = radix_bytes + sizeof(struct tmpfs_inode) + block_bytes;
    }
    if (out_blocks != 0) {
        *out_blocks = block_count;
    }
    if (out_radix != 0) {
        *out_radix = radix_count;
    }
    return 1;
}

/*
 * O(1) inode header/root check for hot I/O paths.  Callers probing block
 * indices still validate each traversed radix/block node via
 * tmpfs_radix_probe(); full-tree validation is reserved for destructive,
 * accounting and metadata paths.
 */
static int tmpfs_inode_valid_fast(struct tmpfs_state *state,
                                  struct vfs_node *node,
                                  struct tmpfs_inode *inode)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        inode == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        inode->magic != TMPFS_INODE_MAGIC ||
        inode->state_owner_id != state->owner_id ||
        inode->owner_id != state->owner_id ||
        inode->inode_id == 0 || inode->node != node ||
        node->size > TMPFS_MAX_FILE_BYTES) {
        return 0;
    }
    if (node->size == 0u) {
        return (inode->root == 0 && inode->extents == 0u &&
                inode->sparse_holes == 0u) ? 1 : 0;
    }
    if (inode->root == 0) {
        return (inode->sparse_holes == tmpfs_inode_max_blocks(node->size) &&
                inode->extents == 0u) ? 1 : 0;
    }
    if (inode->sparse_holes > tmpfs_inode_max_blocks(node->size)) {
        return 0;
    }
    if (inode->extents == 0u ||
        inode->extents > (uint64_t)TMPFS_MAX_FILE_EXTENTS ||
        tmpfs_radix_node_owned(state, inode->root, inode) == 0 ||
        inode->root->level != TMPFS_RADIX_ROOT_SHIFT ||
        inode->root->base_index != 0u ||
        tmpfs_radix_node_empty(inode->root) != 0) {
        return 0;
    }
    tmpfs_work_add(1);
    return 1;
}

static int tmpfs_inode_valid_local(struct tmpfs_state *state,
                                   struct vfs_node *node,
                                   struct tmpfs_inode *inode,
                                   uint64_t *out_bytes,
                                   uint64_t *out_blocks,
                                   uint64_t *out_radix)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        inode == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0 ||
        inode->magic != TMPFS_INODE_MAGIC ||
        inode->state_owner_id != state->owner_id ||
        inode->owner_id != state->owner_id ||
        inode->inode_id == 0 || inode->node != node ||
        node->size > TMPFS_MAX_FILE_BYTES) {
        return 0;
    }
    if (node->size == 0u) {
        if (inode->root != 0 || inode->extents != 0u ||
            inode->sparse_holes != 0u) {
            return 0;
        }
        tmpfs_work_add(1);
        if (out_bytes != 0) {
            *out_bytes = sizeof(struct tmpfs_inode);
        }
        if (out_blocks != 0) {
            *out_blocks = 0;
        }
        if (out_radix != 0) {
            *out_radix = 0;
        }
        return 1;
    }
    if (inode->root == 0) {
        if (inode->sparse_holes != tmpfs_inode_max_blocks(node->size) ||
            inode->extents != 0u) {
            return 0;
        }
        tmpfs_work_add(1);
        if (out_bytes != 0) {
            *out_bytes = sizeof(struct tmpfs_inode);
        }
        if (out_blocks != 0) {
            *out_blocks = 0;
        }
        if (out_radix != 0) {
            *out_radix = 0;
        }
        return 1;
    }
    return tmpfs_inode_tree_valid(state, inode, node->size, out_bytes,
                                  out_blocks, out_radix);
}

/*
 * O(radix-depth) probe used by hot I/O paths.  Returns 0 for a valid block
 * or an unallocated hole, and -1 when an existing radix/block node fails
 * ownership, geometry, index or data-header validation.  A malformed entry
 * is never confused with a sparse hole.
 */
static int tmpfs_radix_probe_block(struct tmpfs_state *state,
                                   struct tmpfs_inode *inode, uint64_t index,
                                   struct tmpfs_block **block_out)
{
    struct tmpfs_radix *node;
    struct tmpfs_radix *mid;
    struct tmpfs_radix *leaf;
    struct tmpfs_block *block;

    if (block_out != 0) {
        *block_out = 0;
    }
    if (state == 0 || inode == 0 ||
        tmpfs_inode_owned(state, inode) == 0) {
        return -1;
    }
    tmpfs_work_add(1);
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return -1;
    }
    if (inode->root == 0) {
        return 0;
    }
    node = inode->root;
    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != TMPFS_RADIX_ROOT_SHIFT || node->base_index != 0) {
        return -1;
    }
    tmpfs_work_add(1);
    {
        uint64_t slot =
            (index >> TMPFS_RADIX_ROOT_SHIFT) & TMPFS_RADIX_MASK;
        uint32_t shift = TMPFS_RADIX_ROOT_SHIFT - TMPFS_RADIX_SHIFT;
        uint32_t mid_slot;

        mid = (struct tmpfs_radix *)node->slots[slot];
        if (mid == 0) {
            return 0;
        }
        if (tmpfs_radix_node_owned(state, mid, inode) == 0 ||
            mid->level != shift ||
            mid->base_index != ((uint64_t)slot << TMPFS_RADIX_ROOT_SHIFT)) {
            return -1;
        }
        tmpfs_work_add(1);
        mid_slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);
        leaf = (struct tmpfs_radix *)mid->slots[mid_slot];
        if (leaf == 0) {
            return 0;
        }
        if (tmpfs_radix_node_owned(state, leaf, inode) == 0 ||
            leaf->level != 0 ||
            leaf->base_index !=
                (mid->base_index + ((uint64_t)mid_slot << shift))) {
            return -1;
        }
        tmpfs_work_add(1);
        block = (struct tmpfs_block *)
            leaf->slots[(uint32_t)(index & TMPFS_RADIX_MASK)];
    }
    if (block == 0) {
        return 0;
    }
    if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
        block->index != index || block->next != 0) {
        return -1;
    }
    tmpfs_work_add(1);
    if (block_out != 0) {
        *block_out = block;
    }
    return 0;
}

static int tmpfs_radix_probe(struct tmpfs_state *state,
                             struct tmpfs_inode *inode, uint64_t index)
{
    return tmpfs_radix_probe_block(state, inode, index, 0);
}

static int tmpfs_node_links_valid(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    struct vfs_node *parent;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    tmpfs_work_add(1);
    if (node == state->root) {
        if (node->root_node != 1u || node->parent != 0 ||
            node->next_sibling != 0) {
            return 0;
        }
    } else {
        if (node->root_node != 0u) {
            return 0;
        }
        parent = node->parent;
        if (parent != 0) {
            if (parent == node ||
                heap_pointer_valid(parent, sizeof(*parent)) == 0 ||
                parent->type != VFS_NODE_DIR ||
                parent->ops != tmpfs_ops() ||
                parent->fs_data != state ||
                parent->fs_registered != 1u ||
                parent->fs_quota_counted != 1u) {
                return 0;
            }
            if (parent->first_child == 0 ||
                heap_pointer_valid(parent->first_child,
                                   sizeof(*parent->first_child)) == 0) {
                return 0;
            }
        } else if (node->next_sibling != 0) {
            return 0;
        }
    }
    if (node->next_sibling != 0 &&
        heap_pointer_valid(node->next_sibling,
                           sizeof(*node->next_sibling)) == 0) {
        return 0;
    }
    if (node->first_child != 0 &&
        (node->type != VFS_NODE_DIR ||
         heap_pointer_valid(node->first_child,
                            sizeof(*node->first_child)) == 0)) {
        return 0;
    }
    return 1;
}

static int tmpfs_registry_contains(struct tmpfs_state *state,
                                   struct vfs_node *node);

static int tmpfs_detached_fail_closed(struct tmpfs_state *state)
{
    if (state != 0 && heap_pointer_valid(state, sizeof(*state)) != 0) {
        tmpfs_state_fail_closed(state);
    }
    return -1;
}

static int tmpfs_detached_node_owned(struct tmpfs_state *state,
                                     struct vfs_node *node,
                                     int require_unlinked)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->magic != TMPFS_STATE_MAGIC ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node == state->root || node->fs_data != state ||
        node->ops != tmpfs_ops() || node->fs_registered != 1u ||
        node->fs_detached != 1u || node->root_node != 0u ||
        tmpfs_registry_tag_valid(state, node) == 0) {
        return 0;
    }
    if (require_unlinked != 0 &&
        (node->parent != 0 || node->next_sibling != 0 ||
         node->first_child != 0)) {
        return 0;
    }
    return 1;
}

static int tmpfs_detached_candidate_valid(struct tmpfs_state *state,
                                          struct vfs_node *node)
{
    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->magic != TMPFS_STATE_MAGIC ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node == state->root || node->fs_data != state ||
        node->ops != tmpfs_ops() || node->fs_registered != 1u ||
        node->fs_detached != 0u || node->root_node != 0u ||
        node->fs_detached_prev != 0 || node->fs_detached_next != 0 ||
        tmpfs_registry_tag_valid(state, node) == 0) {
        return 0;
    }
    return 1;
}

static int tmpfs_detached_add(struct tmpfs_state *state,
                              struct vfs_node *node)
{
    struct vfs_node *head;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0) {
        return -1;
    }
    if (state->magic != TMPFS_STATE_MAGIC) {
        return -1;
    }
    if (tmpfs_detached_candidate_valid(state, node) == 0) {
        return tmpfs_detached_fail_closed(state);
    }
    head = state->detached;
    if (head != 0 &&
        (head == node || head->fs_detached_prev != 0 ||
         tmpfs_detached_node_owned(state, head, 1) == 0)) {
        return tmpfs_detached_fail_closed(state);
    }
    node->fs_detached = 1u;
    node->fs_detached_prev = 0;
    node->fs_detached_next = head;
    tmpfs_set_registry_tag(state, node);
    if (head != 0) {
        head->fs_detached_prev = node;
        tmpfs_refresh_registry_tag_node(head);
    }
    state->detached = node;
    state->detached_validation_cursor = 0;
    tmpfs_state_touch(state);
    return 0;
}

static int tmpfs_detached_locate_node(struct tmpfs_state *state,
                                      struct vfs_node *node,
                                      struct vfs_node **previous_out,
                                      struct vfs_node **next_out);

static int tmpfs_detached_remove(struct tmpfs_state *state,
                                 struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0) {
        return -1;
    }
    if (state->magic != TMPFS_STATE_MAGIC) {
        return -1;
    }
    if (tmpfs_detached_node_owned(state, node, 1) == 0 ||
        tmpfs_detached_locate_node(state, node,
                                   &previous, &next) == 0) {
        return tmpfs_detached_fail_closed(state);
    }
    if (previous != 0) {
        previous->fs_detached_next = next;
    } else {
        state->detached = next;
    }
    if (next != 0) {
        next->fs_detached_prev = previous;
    }
    node->fs_detached = 0u;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
    if (node->fs_registered != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->detached_validation_cursor = 0;
    tmpfs_state_touch(state);
    return 0;
}

static int tmpfs_detached_valid(struct tmpfs_state *state)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint64_t count = 0;
    uint64_t bytes = 0;
    uint64_t blocks = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    cursor = state->detached;
    while (cursor != 0) {
        if (count >= state->max_inodes ||
            state->max_inodes == 0 ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_data != state ||
            cursor->ops != tmpfs_ops() ||
            cursor->fs_detached != 1u ||
            cursor->fs_detached_prev != previous ||
            cursor->fs_registered != 1u ||
            tmpfs_registry_tag_matches(state, cursor) == 0 ||
            state->nodes == 0 ||
            cursor == state->root ||
            cursor->root_node != 0u ||
            cursor->parent != 0 ||
            cursor->next_sibling != 0 ||
            cursor->first_child != 0 ||
            (cursor->fs_detached_next != 0 &&
             heap_pointer_valid(cursor->fs_detached_next,
                                sizeof(*cursor->fs_detached_next)) == 0) ||
            tmpfs_node_fields_valid(state, cursor) == 0 ||
            tmpfs_node_links_valid(state, cursor) == 0) {
            return 0;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            uint64_t node_bytes = 0;
            uint64_t node_blocks = 0;

            if (tmpfs_inode_valid_local(
                    state, cursor,
                    (struct tmpfs_inode *)cursor->private,
                    &node_bytes, &node_blocks, 0) == 0 ||
                node_bytes > ~(uint64_t)0 - bytes ||
                node_blocks > ~(uint64_t)0 - blocks) {
                return 0;
            }
            bytes += node_bytes;
            blocks += node_blocks;
        }
        previous = cursor;
        cursor = cursor->fs_detached_next;
        count++;
    }
    if (bytes > state->physical_bytes ||
        blocks > state->physical_blocks) {
        return 0;
    }
    return 1;
}

static int tmpfs_state_valid_full_mode(struct tmpfs_state *state);
static int tmpfs_registry_contains(struct tmpfs_state *state,
                                   struct vfs_node *node);

static int tmpfs_parent_link_valid_mode(struct tmpfs_state *state,
                                        struct vfs_node *node,
                                        int allow_zero_ref,
                                        int require_full_chain)
{
    struct vfs_node *parent;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (node->parent == 0) {
        return node->next_sibling == 0 ? 1 : 0;
    }
    parent = node->parent;
    if (parent == node ||
        heap_pointer_valid(parent, sizeof(*parent)) == 0 ||
        tmpfs_registry_tag_valid(state, parent) == 0 ||
        tmpfs_node_fields_valid_mode(state, parent,
                                     allow_zero_ref) == 0 ||
        tmpfs_node_links_valid(state, parent) == 0 ||
        parent->type != VFS_NODE_DIR ||
        parent->first_child == 0 ||
        heap_pointer_valid(parent->first_child,
                           sizeof(*parent->first_child)) == 0) {
        return 0;
    }
    if (require_full_chain == 0) {
        /*
         * Hot path: the node MAC authenticates its parent pointer, and the
         * parent's authenticated fields/links are checked above.  Keep the
         * O(number of siblings) membership walk off hot I/O; full audits and
         * metadata paths still verify the complete sibling chain below.
         */
        if (parent->first_child == node) {
            return 1;
        }
        {
            struct vfs_node *first = parent->first_child;

            if (first == node ||
                heap_pointer_valid(first, sizeof(*first)) == 0 ||
                first->fs_data != state ||
                first->ops != tmpfs_ops() ||
                first->fs_registered != 1u ||
                first->fs_quota_counted != 1u ||
                first->root_node != 0u ||
                first->parent != parent ||
                first->fs_detached != 0u ||
                tmpfs_registry_tag_valid(state, first) == 0) {
                return 0;
            }
            return 1;
        }
    }
    /*
     * Verify bounded sibling-chain membership.  The registry tag only binds
     * the node to this state and name; it does not prove the claimed parent
     * actually owns the node.  Walk the parent's child list with strict
     * pointer/ownership checks and require reaching this node.
     */
    {
        struct vfs_node *child = parent->first_child;
        uint32_t scanned = 0;

        while (child != 0) {
            if (scanned >= VFS_MAX_DIR_ENTRIES ||
                heap_pointer_valid(child, sizeof(*child)) == 0 ||
                child->fs_data != state ||
                child->ops != tmpfs_ops() ||
                child->fs_registered != 1u ||
                child->fs_quota_counted != 1u ||
                child->root_node != 0u ||
                child->parent != parent ||
                tmpfs_registry_tag_valid(state, child) == 0) {
                return 0;
            }
            tmpfs_work_add(1);
            if (child == node) {
                return 1;
            }
            if (child->next_sibling == child) {
                return 0;
            }
            child = child->next_sibling;
            scanned++;
        }
    }
    return 0;
}

static int tmpfs_parent_link_valid(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    return tmpfs_parent_link_valid_mode(state, node, 0, 1);
}

/*
 * Full corruption audit.  This is intentionally NOT called from hot I/O
 * operations: it walks every registered node, detached node, radix node and
 * data block, so it is reserved for explicit query/checkpoint paths.
 */
static int tmpfs_state_valid_full_node_mode(struct tmpfs_state *state,
                                            struct vfs_node *node)
{
    uint64_t bytes = 0;
    uint64_t blocks = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0) {
        return 0;
    }
    if (tmpfs_state_valid_full_mode(state) == 0 ||
        node == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        tmpfs_node_fields_valid(state, node) == 0 ||
        tmpfs_node_links_valid(state, node) == 0 ||
        tmpfs_parent_link_valid(state, node) == 0 ||
        tmpfs_registry_contains(state, node) == 0) {
        return 0;
    }
    if (node->type == VFS_NODE_FILE && node->private != 0) {
        if (tmpfs_inode_valid_local(state, node,
                                    (struct tmpfs_inode *)node->private,
                                    &bytes, &blocks, 0) == 0) {
            return 0;
        }
    }
    (void)bytes;
    (void)blocks;
    return 1;
}

/*
 * Bounded local validation for hot operations.  It checks O(1) state
 * invariants, the target node links/fields and local registry-link
 * consistency.  Hot I/O uses the fast inode root check (validating touched
 * radix/block paths separately); destructive, accounting, metadata and
 * write paths pass full_tree != 0 to validate the target file's complete
 * radix/block tree before mutating.  Whole-state audits remain explicit
 * above.
 */
static int tmpfs_state_valid_checked_mode_internal(
    struct tmpfs_state *state, struct vfs_node *node,
    int full_tree, int allow_zero_ref, int hot_local)
{
    if (tmpfs_lock_guard_held() == 0 ||
        tmpfs_state_sane_mode_internal(
            state, allow_zero_ref, hot_local == 0 ? 1 : 0) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        tmpfs_registry_tag_valid(state, node) == 0 ||
        tmpfs_node_fields_valid_mode(state, node, allow_zero_ref) == 0 ||
        tmpfs_node_links_valid(state, node) == 0 ||
        tmpfs_parent_link_valid_mode(
            state, node, allow_zero_ref,
            hot_local == 0 ? 1 : 0) == 0) {
        return 0;
    }
    if (node->fs_prev != 0 &&
        (node->fs_prev == node ||
         heap_pointer_valid(node->fs_prev,
                            sizeof(*node->fs_prev)) == 0 ||
         node->fs_prev->fs_data != state ||
         node->fs_prev->ops != tmpfs_ops() ||
         node->fs_prev->fs_registered != 1u ||
         node->fs_prev->fs_next != node ||
         tmpfs_registry_tag_valid(state, node->fs_prev) == 0)) {
        return 0;
    }
    if (node->fs_next != 0 &&
        (node->fs_next == node ||
         heap_pointer_valid(node->fs_next,
                            sizeof(*node->fs_next)) == 0 ||
         node->fs_next->fs_data != state ||
         node->fs_next->ops != tmpfs_ops() ||
         node->fs_next->fs_registered != 1u ||
         node->fs_next->fs_prev != node ||
         tmpfs_registry_tag_valid(state, node->fs_next) == 0)) {
        return 0;
    }
    if ((state->nodes == node) != (node->fs_prev == 0)) {
        return 0;
    }
    if (node->fs_detached > 1u) {
        return 0;
    }
    if (state->detached != 0 &&
        tmpfs_detached_node_owned(state, state->detached, 1) == 0) {
        return 0;
    }
    if (node->fs_detached != 0u) {
        if (node->fs_detached_prev != 0 &&
            (node->fs_detached_prev == node ||
             tmpfs_detached_node_owned(
                 state, node->fs_detached_prev, 1) == 0 ||
             node->fs_detached_prev->fs_detached_next != node)) {
            return 0;
        }
        if (node->fs_detached_next != 0 &&
            (node->fs_detached_next == node ||
             tmpfs_detached_node_owned(
                 state, node->fs_detached_next, 1) == 0 ||
             node->fs_detached_next->fs_detached_prev != node)) {
            return 0;
        }
        if ((state->detached == node) !=
            (node->fs_detached_prev == 0)) {
            return 0;
        }
    } else if (node->fs_detached_prev != 0 ||
               node->fs_detached_next != 0) {
        return 0;
    }
    if (node->type == VFS_NODE_FILE) {
        if (node->private != 0) {
            if (full_tree != 0) {
                /*
                 * Always verify the complete inode/radix/block tree before
                 * mutating metadata or accounting.  No mutation-version cache
                 * may bypass corruption that sits outside the next I/O window.
                 */
                if (tmpfs_inode_valid_local(
                        state, node, (struct tmpfs_inode *)node->private,
                        0, 0, 0) == 0) {
                    return 0;
                }
            } else if (tmpfs_inode_valid_fast(
                           state, node,
                           (struct tmpfs_inode *)node->private) == 0) {
                return 0;
            }
        }
    } else if (node->private != 0) {
        return 0;
    }
    return 1;
}

static int tmpfs_state_valid_hot_mode(struct tmpfs_state *state,
                                      struct vfs_node *node,
                                      int full_tree)
{
    return tmpfs_state_valid_checked_mode_internal(
        state, node, full_tree, 0, 1);
}

static int tmpfs_state_valid_strict_mode(struct tmpfs_state *state,
                                         struct vfs_node *node)
{
    return tmpfs_state_valid_checked_mode_internal(
        state, node, 1, 0, 0);
}

/*
 * VFS drops the final node reference to zero before invoking ->release().
 * Release-time validation therefore accepts an authenticated zero refcount
 * on teardown nodes while ordinary operations continue to reject it.
 * The MAC tag authenticates the zero value itself (VFS refreshes the tag
 * after decrementing), so an unauthenticated refs=0 still fails closed.
 */
static int tmpfs_state_valid_release_mode(struct tmpfs_state *state,
                                          struct vfs_node *node)
{
    return tmpfs_state_valid_checked_mode_internal(
        state, node, 1, 1, 0);
}



static int tmpfs_node_names_equal(const char *left, const char *right)
{
    uint32_t index;

    for (index = 0; index < VFS_NAME_MAX; ++index) {
        if (left[index] != right[index]) {
            return 0;
        }
        if (left[index] == '\0') {
            return 1;
        }
    }
    return 0;
}

static uint64_t tmpfs_node_name_hash(struct tmpfs_state *state,
                                     const char *name)
{
    uint8_t message[VFS_NAME_MAX];
    uint64_t hash;

    if (state == 0 || name == 0) {
        return 0;
    }
    memset(message, 0, sizeof(message));
    memmove(message, name, sizeof(message));
    hash = 0u;
    tmpfs_siphash24(state->auth_key, state->auth_key_high,
                    message, sizeof(message), &hash);
    tmpfs_secret_wipe(message, sizeof(message));
    return hash;
}

/*
 * Validate one directory's child chain and reject duplicate sibling names in
 * O(k) expected time.  The chain links and bounded child count are checked
 * first; only directories with more than one child allocate a temporary
 * open-addressed hash table.  Probe work is explicitly charged and capped so
 * deliberately colliding names cannot amplify full-audit CPU time.
 */
static int tmpfs_validate_children(struct tmpfs_state *state,
                                   struct vfs_node *current,
                                   uint32_t depth,
                                   struct vfs_node **descend_out)
{
    struct vfs_node *child;
    struct vfs_node *descend = 0;
    struct vfs_node **table;
    uint64_t capacity;
    uint64_t probes;
    uint64_t probe_budget;
    uint32_t children = 0;

    if (state == 0 || current == 0 || descend_out == 0) {
        return 0;
    }
    child = current->first_child;
    while (child != 0) {
        if (depth >= TMPFS_VALIDATE_MAX_DEPTH ||
            heap_pointer_valid(child, sizeof(*child)) == 0 ||
            child->parent != current ||
            child->root_node != 0u ||
            child->fs_detached != 0u ||
            children >= VFS_MAX_DIR_ENTRIES) {
            return 0;
        }
        if (descend == 0) {
            descend = child;
        }
        children++;
        tmpfs_work_add(1);
        child = child->next_sibling;
        if (child != 0 &&
            heap_pointer_valid(child, sizeof(*child)) == 0) {
            return 0;
        }
    }
    if (children <= 1u) {
        *descend_out = descend;
        return 1;
    }
    capacity = 2u;
    while (capacity < (uint64_t)children * 2u) {
        capacity <<= 1;
    }
    if (capacity > 2u * VFS_MAX_DIR_ENTRIES ||
        capacity > ~(uint64_t)0 / sizeof(*table)) {
        return 0;
    }
    table = (struct vfs_node **)kmalloc(
        (size_t)capacity * sizeof(*table));
    if (table == 0) {
        return 0;
    }
    memset(table, 0, (size_t)capacity * sizeof(*table));
    probe_budget = (uint64_t)children * 8u;
    if (probe_budget < 16u) {
        probe_budget = 16u;
    }
    for (child = current->first_child; child != 0;
         child = child->next_sibling) {
        uint64_t slot;

        if (heap_pointer_valid(child, sizeof(*child)) == 0 ||
            child->parent != current ||
            child->root_node != 0u ||
            child->fs_detached != 0u) {
            tmpfs_secret_wipe(table,
                              (size_t)capacity * sizeof(*table));
            kfree(table);
            return 0;
        }
        slot = tmpfs_node_name_hash(state, child->name) & (capacity - 1u);
        for (probes = 0;; ++probes) {
            if (table[slot] == 0) {
                table[slot] = child;
                break;
            }
            if (tmpfs_node_names_equal(table[slot]->name,
                                       child->name) != 0) {
                tmpfs_secret_wipe(
                    table, (size_t)capacity * sizeof(*table));
                kfree(table);
                return 0;
            }
            if (probes >= probe_budget) {
                tmpfs_secret_wipe(
                    table, (size_t)capacity * sizeof(*table));
                kfree(table);
                return 0;
            }
            tmpfs_work_add(1);
            slot = (slot + 1u) & (capacity - 1u);
        }
    }
    tmpfs_secret_wipe(table, (size_t)capacity * sizeof(*table));
    kfree(table);
    *descend_out = descend;
    return 1;
}

/*
 * Iterative pre-order traversal using parent/next_sibling links.  The
 * recursion depth is bounded by TMPFS_VALIDATE_MAX_DEPTH but no C stack is
 * consumed per tree level, so a malformed/deep tree cannot exhaust the
 * small kernel stack.  Each visited node is marked with fs_visit_epoch.
 */
static int tmpfs_tree_visit(struct tmpfs_state *state,
                            struct vfs_node *node, uint32_t epoch,
                            uint32_t initial_depth, uint64_t *visited)
{
    struct vfs_node *root = node;
    struct vfs_node *current = node;
    uint32_t depth = 0;
    uint64_t steps = 0;

    if (state == 0 || node == 0 || visited == 0 ||
        initial_depth > TMPFS_VALIDATE_MAX_DEPTH ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_visit_epoch == epoch ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_quota_counted != 1u ||
        node->fs_detached != 0u ||
        *visited >= state->inodes_used ||
        *visited >= state->max_inodes) {
        return 0;
    }

    for (;;) {
        struct vfs_node *descend = 0;

        if (current == 0 ||
            steps >= state->max_inodes ||
            heap_pointer_valid(current, sizeof(*current)) == 0 ||
            current->fs_visit_epoch == epoch ||
            current->fs_data != state || current->ops != tmpfs_ops() ||
            current->fs_registered != 1u ||
            current->fs_quota_counted != 1u ||
            current->fs_detached != 0u ||
            *visited >= state->inodes_used ||
            *visited >= state->max_inodes) {
            return 0;
        }
        if (tmpfs_registry_tag_valid(state, current) == 0) {
            return 0;
        }
        steps++;
        tmpfs_set_visit_epoch(state, current, epoch);
        (*visited)++;
        tmpfs_work_add(1);

        if (tmpfs_validate_children(state, current, depth,
                                    &descend) == 0) {
            return 0;
        }

        if (descend != 0) {
            current = descend;
            depth++;
            continue;
        }

        for (;;) {
            struct vfs_node *sibling;

            if (current == root) {
                return 1;
            }
            sibling = current->next_sibling;
            if (sibling != 0) {
                if (heap_pointer_valid(sibling, sizeof(*sibling)) == 0 ||
                    sibling->fs_detached != 0u) {
                    return 0;
                }
            }
            if (sibling != 0) {
                current = sibling;
                break;
            }
            current = current->parent;
            if (current == 0 || depth == 0) {
                return 0;
            }
            depth--;
        }
    }
}

static int tmpfs_reset_visit_epochs(struct tmpfs_state *state,
                                    int require_valid_tags)
{
    struct vfs_node *cursor;
    uint64_t guard = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->max_inodes == 0) {
        return 0;
    }
    cursor = state->nodes;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            (require_valid_tags != 0 &&
             tmpfs_registry_tag_valid(state, cursor) == 0)) {
            return 0;
        }
        tmpfs_set_visit_epoch(state, cursor, 0u);
        cursor = cursor->fs_next;
        guard++;
    }
    if (cursor != 0) {
        return 0;
    }
    guard = 0;
    cursor = state->detached;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            (require_valid_tags != 0 &&
             tmpfs_registry_tag_valid(state, cursor) == 0)) {
            return 0;
        }
        tmpfs_set_visit_epoch(state, cursor, 0u);
        cursor = cursor->fs_detached_next;
        guard++;
    }
    return cursor == 0 ? 1 : 0;
}

static int tmpfs_state_valid_full_mode(struct tmpfs_state *state)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint32_t epoch;
    uint64_t registered = 0;
    uint64_t bytes_sum = 0;
    uint64_t logical_sum = 0;
    uint64_t blocks_sum = 0;
    uint64_t radix_sum = 0;
    uint64_t inode_structs = 0;
    uint64_t visited = 0;
    uint64_t detached_flagged = 0;
    uint64_t detached_listed = 0;

    if (tmpfs_state_sane_mode(state) == 0 ||
        tmpfs_reservation_list_valid_mode(state, 1) == 0) {
        return 0;
    }
    tmpfs_test_note_full_audit();
    tmpfs_work_add(1);
    if (state->visit_epoch == ~(uint32_t)0) {
        if (tmpfs_reset_visit_epochs(state, 1) == 0) {
            return 0;
        }
        state->visit_epoch = 1;
    } else {
        state->visit_epoch++;
    }
    epoch = state->visit_epoch;

    registered = 0;
    {
        uint64_t detached_seen = 0;

        cursor = state->detached;
        while (cursor != 0) {
            if (detached_seen >= state->max_inodes ||
                heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->fs_data != state ||
                cursor->ops != tmpfs_ops() ||
                cursor->fs_detached != 1u ||
                cursor->fs_registered != 1u ||
                tmpfs_registry_tag_valid(state, cursor) == 0 ||
                cursor == state->root ||
                cursor->root_node != 0u ||
                cursor->parent != 0 ||
                cursor->next_sibling != 0 ||
                cursor->first_child != 0 ||
                cursor->fs_visit_epoch == epoch) {
                return 0;
            }
            tmpfs_set_visit_epoch(state, cursor, epoch);
            detached_seen++;
            cursor = cursor->fs_detached_next;
        }
    }
    cursor = state->nodes;
    while (cursor != 0) {
        uint64_t node_bytes = 0;
        uint64_t node_blocks = 0;
        uint64_t node_radix = 0;

        if (registered >= state->inodes_used ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_prev != previous ||
            cursor->fs_registered != 1u ||
            tmpfs_registry_tag_valid(state, cursor) == 0 ||
            tmpfs_node_fields_valid(state, cursor) == 0 ||
            tmpfs_node_links_valid(state, cursor) == 0) {
            return 0;
        }
        if (cursor->root_node !=
            (cursor == state->root ? 1u : 0u)) {
            return 0;
        }
        if (cursor->fs_detached != 0u) {
            if (cursor->fs_visit_epoch != epoch) {
                return 0;
            }
            detached_flagged++;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            if (tmpfs_inode_valid_local(
                    state, cursor,
                    (struct tmpfs_inode *)cursor->private,
                    &node_bytes, &node_blocks, &node_radix) == 0) {
                return 0;
            }
            inode_structs++;
        }
        if (cursor->fs_accounted_size > ~(uint64_t)0 - logical_sum ||
            node_bytes > ~(uint64_t)0 - bytes_sum ||
            node_blocks > ~(uint64_t)0 - blocks_sum ||
            node_radix > ~(uint64_t)0 - radix_sum) {
            return 0;
        }
        logical_sum += cursor->fs_accounted_size;
        bytes_sum += node_bytes;
        blocks_sum += node_blocks;
        radix_sum += node_radix;
        previous = cursor;
        registered++;
        cursor = cursor->fs_next;
        if (cursor != 0 &&
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
    }
    cursor = state->detached;
    while (cursor != 0) {
        if (detached_listed >= state->max_inodes ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_detached != 1u ||
            cursor->fs_detached_next == cursor) {
            return 0;
        }
        detached_listed++;
        cursor = cursor->fs_detached_next;
    }
    if (detached_listed != detached_flagged ||
        tmpfs_detached_valid(state) == 0) {
        return 0;
    }
    if (registered != state->refs ||
        logical_sum != state->bytes_used ||
        inode_structs != state->physical_inode_structs ||
        blocks_sum != state->physical_blocks ||
        radix_sum != state->physical_radix_nodes ||
        state->pending_reservations >
            (~(uint64_t)0 - bytes_sum) /
                sizeof(struct tmpfs_reservation) ||
        bytes_sum +
                state->pending_reservations *
                    sizeof(struct tmpfs_reservation) !=
            state->physical_bytes) {
        return 0;
    }
    /*
     * Inode IDs are immutable allocation identities: radix and block
     * ownership is bound to the inode object and its ID.  A state must never
     * contain two live inodes sharing one ID, or ownership checks could be
     * confused after an ID is reused/forged.  Use a linear open-addressed
     * hash set (with a constant-bounded fallback for tiny/OOM states) so the
     * full-state query path is O(n), never O(n^2) in file count.
     */
    if (tmpfs_inode_ids_unique(state) == 0) {
        return 0;
    }
    if (state->root == 0 ||
        heap_pointer_valid(state->root, sizeof(*state->root)) == 0 ||
        state->root->root_node != 1u ||
        state->root->parent != 0 ||
        state->root->next_sibling != 0 ||
        tmpfs_registry_contains(state, state->root) == 0 ||
        tmpfs_tree_visit(state, state->root, epoch, 0,
                         &visited) == 0) {
        return 0;
    }
    /*
     * A node whose parent directory was torn down while the node itself
     * still had an open descriptor is released from the tree by VFS before
     * the filesystem release callback runs.  Such orphan roots are valid
     * registered nodes (parent == 0, not in the detached list); validate
     * every one of their subtrees with the same bounded traversal.
     */
    cursor = state->nodes;
    while (cursor != 0) {
        if (cursor->parent == 0 && cursor->fs_detached == 0u &&
            cursor != state->root) {
            if (tmpfs_tree_visit(state, cursor, epoch, 0,
                                 &visited) == 0) {
                return 0;
            }
        }
        cursor = cursor->fs_next;
    }
    if (visited + detached_listed != registered) {
        return 0;
    }
    return 1;
}

static struct tmpfs_radix *tmpfs_radix_alloc(struct tmpfs_state *state,
                                             struct tmpfs_inode *inode,
                                             uint64_t base_index,
                                             uint32_t level)
{
    struct tmpfs_radix *node;

    if (state == 0 || inode == 0 ||
        tmpfs_inode_owned(state, inode) == 0 || inode->inode_id == 0 ||
        tmpfs_physical_can_add(state, sizeof(struct tmpfs_radix), 0) == 0) {
        return 0;
    }
    node = (struct tmpfs_radix *)kzalloc(sizeof(*node));
    if (node != 0) {
        node->owner_id = inode->inode_id;
        node->base_index = base_index;
        node->level = level;
        node->state_owner_id = state->owner_id;
        node->magic = TMPFS_RADIX_MAGIC;
        node->inode_owner = inode;
        tmpfs_physical_add(state, sizeof(*node), 0);
        state->physical_radix_nodes++;
    }
    return node;
}

static int tmpfs_radix_free_node(struct tmpfs_state *state,
                                 struct tmpfs_radix *node,
                                 struct tmpfs_inode *inode)
{
    if (tmpfs_radix_node_owned(state, node, inode) == 0) {
        return 0;
    }
    if (state->physical_radix_nodes == 0 ||
        tmpfs_physical_sub(state, sizeof(*node), 0) != 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    state->physical_radix_nodes--;
    node->state_owner_id = 0;
    node->owner_id = 0;
    node->magic = 0;
    node->inode_owner = 0;
    tmpfs_secret_wipe(node, sizeof(*node));
    kfree(node);
    return 1;
}

static struct tmpfs_block *tmpfs_block_alloc(struct tmpfs_state *state,
                                            uint64_t index,
                                            struct tmpfs_inode *inode)
{
    struct tmpfs_block *block;
    struct tmpfs_block_data *header;
    uint8_t *data;

    if (state == 0 || inode == 0 ||
        tmpfs_inode_owned(state, inode) == 0 || inode->inode_id == 0 ||
        tmpfs_physical_can_add(state, sizeof(struct tmpfs_block) +
                                          sizeof(struct tmpfs_block_data) +
                                          TMPFS_BLOCK_SIZE,
                               1) == 0) {
        return 0;
    }
    block = (struct tmpfs_block *)kzalloc(sizeof(*block));
    if (block == 0) {
        return 0;
    }
    header = (struct tmpfs_block_data *)kzalloc(
        sizeof(*header) + TMPFS_BLOCK_SIZE);
    if (header == 0) {
        kfree(block);
        return 0;
    }
    data = (uint8_t *)(header + 1);
    header->magic = TMPFS_BLOCK_DATA_MAGIC;
    header->state_owner_id = state->owner_id;
    header->owner_id = inode->inode_id;
    header->owner = block;
    header->inode_owner = inode;
    block->index = index;
    block->data = data;
    block->next = 0;
    block->owner_id = inode->inode_id;
    block->state_owner_id = state->owner_id;
    block->magic = TMPFS_BLOCK_MAGIC;
    block->inode_owner = inode;
    tmpfs_physical_add(state, sizeof(*block) +
                                  sizeof(struct tmpfs_block_data) +
                                  TMPFS_BLOCK_SIZE,
                       1);
    return block;
}

static int tmpfs_block_free(struct tmpfs_state *state,
                            struct tmpfs_block *block,
                            struct tmpfs_inode *inode)
{
    struct tmpfs_block_data *header;

    if (tmpfs_block_owned_valid(state, block, inode) == 0) {
        return 0;
    }
    if (tmpfs_physical_sub(state, sizeof(*block) +
                                      sizeof(struct tmpfs_block_data) +
                                      TMPFS_BLOCK_SIZE,
                           1) != 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    header = ((struct tmpfs_block_data *)block->data) - 1;
    header->magic = 0;
    header->state_owner_id = 0;
    header->owner_id = 0;
    header->owner = 0;
    header->inode_owner = 0;
    block->data = 0;
    tmpfs_secret_wipe(header,
                      sizeof(*header) + TMPFS_BLOCK_SIZE);
    kfree(header);
    block->state_owner_id = 0;
    block->owner_id = 0;
    block->magic = 0;
    block->inode_owner = 0;
    tmpfs_secret_wipe(block, sizeof(*block));
    kfree(block);
    return 1;
}

static int tmpfs_block_list_free(struct tmpfs_state *state,
                                 struct tmpfs_block *blocks,
                                 struct tmpfs_inode *inode)
{
    while (blocks != 0) {
        struct tmpfs_block *next;

        if (tmpfs_block_owned_valid(state, blocks, inode) == 0) {
            if (state != 0 &&
                heap_pointer_valid(state, sizeof(*state)) != 0) {
                tmpfs_state_fail_closed(state);
            }
            return 0;
        }
        next = blocks->next;
        if (tmpfs_block_free(state, blocks, inode) == 0) {
            return 0;
        }
        blocks = next;
    }
    return 1;
}

static int tmpfs_radix_in_ancestors(struct tmpfs_radix *ancestors[],
                                    int depth, struct tmpfs_radix *node)
{
    int index;

    for (index = 0; index < depth; ++index) {
        if (ancestors[index] == node) {
            return 1;
        }
    }
    return 0;
}

static int tmpfs_radix_free_tree_rec(struct tmpfs_state *state,
                                     struct tmpfs_radix *node,
                                     int shift, uint64_t base_index,
                                     struct tmpfs_inode *inode,
                                     struct tmpfs_radix *ancestors[],
                                     int depth)
{
    uint32_t slot;

    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != (uint32_t)shift ||
        node->base_index != base_index ||
        depth >= 4 ||
        tmpfs_radix_in_ancestors(ancestors, depth, node) != 0) {
        return 0;
    }
    ancestors[depth] = node;
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t index;

        if (entry == 0) {
            continue;
        }
        index = base_index + ((uint64_t)slot << (unsigned)shift);
        if (shift <= 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
                block->index != index || block->next != 0) {
                return 0;
            }
            /*
             * Keep the slot linked until the block free is confirmed.  If
             * accounting rejects the free, the block remains reachable from
             * the tree for fail-closed quarantine cleanup.
             */
            if (tmpfs_block_free(state, block, inode) == 0) {
                return 0;
            }
            node->slots[slot] = 0;
        } else {
            struct tmpfs_radix *child = (struct tmpfs_radix *)entry;

            if (tmpfs_radix_node_owned(state, child, inode) == 0 ||
                child->level !=
                    (uint32_t)(shift - (int)TMPFS_RADIX_SHIFT) ||
                child->base_index != index) {
                return 0;
            }
            if (tmpfs_radix_free_tree_rec(
                    state, child, shift - (int)TMPFS_RADIX_SHIFT,
                    index, inode, ancestors, depth + 1) == 0) {
                return 0;
            }
            node->slots[slot] = 0;
        }
    }
    return tmpfs_radix_free_node(state, node, inode);
}

static int tmpfs_radix_free_tree(struct tmpfs_state *state,
                                 struct tmpfs_radix *node, int shift,
                                 uint64_t base_index,
                                 struct tmpfs_inode *inode)
{
    struct tmpfs_radix *ancestors[4];

    memset(ancestors, 0, sizeof(ancestors));
    return tmpfs_radix_free_tree_rec(state, node, shift, base_index,
                                     inode, ancestors, 0);
}

static struct tmpfs_inode *tmpfs_inode_alloc(struct tmpfs_state *state)
{
    struct tmpfs_inode *inode;

    if (state == 0 ||
        tmpfs_physical_can_add(state, sizeof(struct tmpfs_inode), 0) == 0) {
        return 0;
    }
    inode = (struct tmpfs_inode *)kzalloc(sizeof(*inode));
    if (inode != 0) {
        inode->owner_id = state->owner_id;
        inode->inode_id = tmpfs_next_owner_id();
        inode->state_owner_id = state->owner_id;
        inode->magic = TMPFS_INODE_MAGIC;
        tmpfs_physical_add(state, sizeof(*inode), 0);
        state->physical_inode_structs++;
    }
    return inode;
}

static int tmpfs_inode_free(struct tmpfs_state *state,
                            struct tmpfs_inode *inode)
{
    if (tmpfs_inode_owned(state, inode) == 0) {
        return 0;
    }
    /*
     * Account for the inode header before touching its tree.  If the tree
     * teardown fails, the header accounting is restored so the still-live
     * inode and every allocation reachable through its remaining tree stay
     * consistently represented for fail-closed quarantine cleanup.
     */
    if (state->physical_inode_structs == 0 ||
        tmpfs_physical_sub(state, sizeof(*inode), 0) != 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    state->physical_inode_structs--;
    if (inode->root != 0) {
        if (tmpfs_radix_free_tree(state, inode->root,
                                  TMPFS_RADIX_ROOT_SHIFT, 0,
                                  inode) == 0) {
            tmpfs_physical_add(state, sizeof(*inode), 0);
            state->physical_inode_structs++;
            tmpfs_state_fail_closed(state);
            return 0;
        }
        inode->root = 0;
        inode->extents = 0;
    }
    inode->state_owner_id = 0;
    inode->owner_id = 0;
    inode->inode_id = 0;
    inode->node = 0;
    inode->magic = 0;
    tmpfs_secret_wipe(inode, sizeof(*inode));
    kfree(inode);
    return 1;
}

static struct tmpfs_block *tmpfs_radix_get_mode(struct tmpfs_state *state,
                                                struct tmpfs_inode *inode,
                                                uint64_t index,
                                                int require_clean_next)
{
    struct tmpfs_radix *node;
    struct tmpfs_radix *mid;
    struct tmpfs_block *block;
    uint32_t shift;
    uint32_t slot;

    if (tmpfs_inode_owned(state, inode) == 0 || inode->root == 0) {
        return 0;
    }
    tmpfs_work_add(1);
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return 0;
    }
    node = inode->root;
    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != TMPFS_RADIX_ROOT_SHIFT || node->base_index != 0) {
        return 0;
    }
    slot = (uint32_t)((index >> TMPFS_RADIX_ROOT_SHIFT) &
                      TMPFS_RADIX_MASK);
    mid = (struct tmpfs_radix *)node->slots[slot];
    if (mid == 0) {
        return 0;
    }
    shift = TMPFS_RADIX_ROOT_SHIFT - TMPFS_RADIX_SHIFT;
    if (tmpfs_radix_node_owned(state, mid, inode) == 0 ||
        mid->level != shift ||
        mid->base_index != ((uint64_t)slot << TMPFS_RADIX_ROOT_SHIFT)) {
        return 0;
    }
    tmpfs_work_add(1);
    slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);
    node = (struct tmpfs_radix *)mid->slots[slot];
    if (node == 0) {
        return 0;
    }
    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != 0 ||
        node->base_index !=
            ((mid->base_index) + ((uint64_t)slot << shift))) {
        return 0;
    }
    tmpfs_work_add(1);
    slot = (uint32_t)(index & TMPFS_RADIX_MASK);
    block = (struct tmpfs_block *)node->slots[slot];
    if (block == 0) {
        return 0;
    }
    if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
        block->index != index ||
        (require_clean_next != 0 && block->next != 0)) {
        return 0;
    }
    tmpfs_work_add(1);
    return block;
}

static struct tmpfs_block *tmpfs_radix_get(struct tmpfs_state *state,
                                           struct tmpfs_inode *inode,
                                           uint64_t index)
{
    return tmpfs_radix_get_mode(state, inode, index, 1);
}

static int tmpfs_radix_block_present(struct tmpfs_state *state,
                                     struct tmpfs_inode *inode,
                                     uint64_t index, int *present)
{
    struct tmpfs_radix *root;
    struct tmpfs_radix *mid;
    struct tmpfs_radix *leaf;
    struct tmpfs_block *block;
    uint64_t root_slot;
    uint64_t mid_slot;
    uint32_t mid_shift;

    if (present == 0) {
        return 0;
    }
    *present = 0;
    if (state == 0 || inode == 0 ||
        tmpfs_inode_owned(state, inode) == 0) {
        return 0;
    }
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return 1;
    }
    if (inode->root == 0) {
        return 1;
    }
    root = inode->root;
    if (tmpfs_radix_node_owned(state, root, inode) == 0 ||
        root->level != TMPFS_RADIX_ROOT_SHIFT || root->base_index != 0u) {
        return 0;
    }
    root_slot = (index >> TMPFS_RADIX_ROOT_SHIFT) & TMPFS_RADIX_MASK;
    mid = (struct tmpfs_radix *)root->slots[root_slot];
    if (mid == 0) {
        return 1;
    }
    mid_shift = TMPFS_RADIX_ROOT_SHIFT - TMPFS_RADIX_SHIFT;
    if (tmpfs_radix_node_owned(state, mid, inode) == 0 ||
        mid->level != mid_shift ||
        mid->base_index != (root_slot << TMPFS_RADIX_ROOT_SHIFT)) {
        return 0;
    }
    mid_slot = (index >> mid_shift) & TMPFS_RADIX_MASK;
    leaf = (struct tmpfs_radix *)mid->slots[mid_slot];
    if (leaf == 0) {
        return 1;
    }
    if (tmpfs_radix_node_owned(state, leaf, inode) == 0 ||
        leaf->level != 0u ||
        leaf->base_index !=
            mid->base_index + (mid_slot << mid_shift)) {
        return 0;
    }
    block = (struct tmpfs_block *)
        leaf->slots[(uint32_t)(index & TMPFS_RADIX_MASK)];
    if (block == 0) {
        return 1;
    }
    /*
     * Ignore the temporary rollback-list link in block->next; only geometric
     * membership matters for extent merging/splitting accounting.  Any
     * malformed entry is reported as corruption rather than as a hole so
     * neighbor extent accounting cannot silently diverge from the tree.
     */
    if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
        block->index != index) {
        return 0;
    }
    *present = 1;
    return 1;
}

static int tmpfs_radix_leaf_valid_at(struct tmpfs_state *state,
                                     struct tmpfs_inode *inode,
                                     uint64_t index)
{
    struct tmpfs_radix *root;
    struct tmpfs_radix *mid;
    struct tmpfs_radix *leaf;
    uint64_t slot;
    uint64_t mid_slot;
    uint32_t mid_shift;
    uint32_t child;

    if (state == 0 || inode == 0 ||
        tmpfs_inode_owned(state, inode) == 0) {
        return 0;
    }
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return 0;
    }
    if (inode->root == 0) {
        return 1;
    }
    root = inode->root;
    if (tmpfs_radix_node_owned(state, root, inode) == 0 ||
        root->level != TMPFS_RADIX_ROOT_SHIFT ||
        root->base_index != 0u) {
        return 0;
    }
    slot = (index >> TMPFS_RADIX_ROOT_SHIFT) & TMPFS_RADIX_MASK;
    mid = (struct tmpfs_radix *)root->slots[slot];
    if (mid == 0) {
        return 1;
    }
    mid_shift = TMPFS_RADIX_ROOT_SHIFT - TMPFS_RADIX_SHIFT;
    if (tmpfs_radix_node_owned(state, mid, inode) == 0 ||
        mid->level != mid_shift ||
        mid->base_index != (slot << TMPFS_RADIX_ROOT_SHIFT)) {
        return 0;
    }
    mid_slot = (index >> mid_shift) & TMPFS_RADIX_MASK;
    leaf = (struct tmpfs_radix *)mid->slots[mid_slot];
    if (leaf == 0) {
        return 1;
    }
    if (tmpfs_radix_node_owned(state, leaf, inode) == 0 ||
        leaf->level != 0u ||
        leaf->base_index !=
            mid->base_index + (mid_slot << mid_shift)) {
        return 0;
    }
    tmpfs_work_add(1);
    for (child = 0; child < TMPFS_RADIX_SLOTS; ++child) {
        struct tmpfs_block *block =
            (struct tmpfs_block *)leaf->slots[child];
        uint64_t expected = leaf->base_index + child;

        if (block == 0) {
            continue;
        }
        if (expected > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE ||
            tmpfs_block_owned_valid(state, block, inode) == 0 ||
            block->index != expected || block->next != 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_radix_node_empty(struct tmpfs_radix *node)
{
    uint32_t slot;

    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        if (node->slots[slot] != 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_radix_insert_rec(struct tmpfs_state *state,
                                  struct tmpfs_radix **nodep,
                                  uint64_t index, int shift,
                                  struct tmpfs_block *block,
                                  struct tmpfs_inode *inode,
                                  uint64_t base_index)
{
    struct tmpfs_radix *node = *nodep;
    int created = 0;
    uint32_t slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);

    if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
        block->index != index || block->next != 0) {
        return -1;
    }
    if (node == 0) {
        node = tmpfs_radix_alloc(state, inode, base_index,
                                 (uint32_t)shift);
        if (node == 0) {
            return -1;
        }
        *nodep = node;
        created = 1;
    } else if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
               node->level != (uint32_t)shift ||
               node->base_index != base_index) {
        return -1;
    }
    if (shift == 0) {
        if (node->slots[slot] != 0) {
            if (created != 0 &&
                tmpfs_radix_free_node(state, node, inode) != 0) {
                *nodep = 0;
            }
            return -1;
        }
        node->slots[slot] = block;
        return 0;
    }
    {
        struct tmpfs_radix *child =
            (struct tmpfs_radix *)node->slots[slot];
        struct tmpfs_radix **childp = &child;
        uint64_t child_base =
            base_index +
            ((uint64_t)slot << (unsigned)shift);

        if (tmpfs_radix_insert_rec(state, childp, index,
                                   shift - (int)TMPFS_RADIX_SHIFT,
                                   block, inode, child_base) != 0) {
            /*
             * If a newly allocated child could not be freed (accounting
             * failure), keep it linked so quarantine cleanup can reach it.
             */
            node->slots[slot] = child;
            if (created != 0 && child == 0 &&
                tmpfs_radix_free_node(state, node, inode) != 0) {
                *nodep = 0;
            }
            return -1;
        }
        node->slots[slot] = child;
    }
    return 0;
}

static int tmpfs_radix_insert(struct tmpfs_state *state,
                              struct tmpfs_inode *inode, uint64_t index,
                              struct tmpfs_block *block)
{
    int left_present = 0;
    int right_present = 0;
    uint64_t new_extents;

    if (tmpfs_inode_owned(state, inode) == 0 || block == 0) {
        return -1;
    }
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return -1;
    }
    if (index > 0u &&
        tmpfs_radix_block_present(state, inode, index - 1u,
                                  &left_present) == 0) {
        return -1;
    }
    if (tmpfs_radix_block_present(state, inode, index + 1u,
                                  &right_present) == 0) {
        return -1;
    }
    /*
     * Precompute the extent invariant before linking the block.  Every
     * failure condition is checked here, so the tree mutation and extent
     * accounting update cannot diverge on an error path.
     */
    new_extents = inode->extents;
    if (left_present == 0 && right_present == 0) {
        if (new_extents == ~(uint64_t)0) {
            return -1;
        }
        new_extents++;
    } else if (left_present != 0 && right_present != 0) {
        if (new_extents == 0u) {
            return -1;
        }
        new_extents--;
    }
    if (new_extents > (uint64_t)TMPFS_MAX_FILE_EXTENTS) {
        return -1;
    }
    if (tmpfs_radix_insert_rec(state, &inode->root, index,
                               TMPFS_RADIX_ROOT_SHIFT, block,
                               inode, 0) != 0) {
        return -1;
    }
    inode->extents = new_extents;
    return 0;
}

static struct tmpfs_block *tmpfs_radix_remove_rec(
    struct tmpfs_state *state, struct tmpfs_radix **nodep,
    uint64_t index, int shift, uint64_t base,
    struct tmpfs_inode *inode)
{
    struct tmpfs_radix *node = *nodep;
    struct tmpfs_block *block;
    uint32_t slot;

    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != (uint32_t)shift ||
        node->base_index != base) {
        return 0;
    }
    slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);
    if (shift == 0) {
        block = (struct tmpfs_block *)node->slots[slot];
        if (block == 0 ||
            tmpfs_block_owned_valid(state, block, inode) == 0 ||
            block->index != index || block->next != 0) {
            return 0;
        }
        node->slots[slot] = 0;
        if (tmpfs_radix_node_empty(node) != 0 &&
            tmpfs_radix_free_node(state, node, inode) != 0) {
            *nodep = 0;
        }
        return block;
    }
    {
        struct tmpfs_radix *child =
            (struct tmpfs_radix *)node->slots[slot];
        uint64_t child_base =
            base + ((uint64_t)slot << (unsigned)shift);

        if (child == 0) {
            return 0;
        }
        block = tmpfs_radix_remove_rec(
            state, &child, index, shift - (int)TMPFS_RADIX_SHIFT,
            child_base, inode);
        if (block == 0) {
            return 0;
        }
        node->slots[slot] = child;
        if (tmpfs_radix_node_empty(node) != 0 &&
            tmpfs_radix_free_node(state, node, inode) != 0) {
            *nodep = 0;
        }
    }
    return block;
}

static struct tmpfs_block *tmpfs_radix_remove(struct tmpfs_state *state,
                                              struct tmpfs_inode *inode,
                                              uint64_t index)
{
    struct tmpfs_block *block;
    uint64_t new_extents;
    int left_present = 0;
    int right_present = 0;

    if (tmpfs_inode_owned(state, inode) == 0 || inode->root == 0) {
        return 0;
    }
    if (index > 0u &&
        tmpfs_radix_block_present(state, inode, index - 1u,
                                  &left_present) == 0) {
        return 0;
    }
    if (tmpfs_radix_block_present(state, inode, index + 1u,
                                  &right_present) == 0) {
        return 0;
    }
    /*
     * Validate the extent accounting before mutating the radix tree.
     * Overflow or underflow means the inode metadata is inconsistent with
     * its tree; fail closed and leave the tree untouched instead of
     * saturating/clamping the counter and deferring detection to an audit.
     */
    new_extents = inode->extents;
    if (left_present != 0 && right_present != 0) {
        if (new_extents == ~(uint64_t)0 ||
            new_extents >= (uint64_t)TMPFS_MAX_FILE_EXTENTS) {
            tmpfs_state_fail_closed(state);
            return 0;
        }
        new_extents++;
    } else if (left_present == 0 && right_present == 0) {
        if (new_extents == 0u) {
            tmpfs_state_fail_closed(state);
            return 0;
        }
        new_extents--;
    } else if (new_extents == 0u) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    block = tmpfs_radix_remove_rec(state, &inode->root, index,
                                   TMPFS_RADIX_ROOT_SHIFT, 0, inode);
    if (block == 0) {
        return 0;
    }
    inode->extents = new_extents;
    return block;
}

struct tmpfs_trim_scan {
    uint64_t removed_extents;
    uint64_t removed_blocks;
    uint64_t first_removed;
    uint64_t previous_removed;
    int has_removed;
};

static void tmpfs_trim_scan_record(struct tmpfs_trim_scan *scan,
                                   uint64_t index)
{
    scan->removed_blocks++;
    if (scan->has_removed == 0 ||
        index != scan->previous_removed + 1u) {
        scan->removed_extents++;
    }
    if (scan->has_removed == 0) {
        scan->first_removed = index;
    }
    scan->previous_removed = index;
    scan->has_removed = 1;
}

static int tmpfs_radix_trim_validate_rec(
    struct tmpfs_state *state, struct tmpfs_radix *node, int shift,
    uint64_t base, uint64_t keep, struct tmpfs_inode *inode,
    struct tmpfs_trim_scan *scan)
{
    uint32_t slot;

    if (tmpfs_radix_node_owned(state, node, inode) == 0 ||
        node->level != (uint32_t)shift ||
        node->base_index != base) {
        return 0;
    }
    tmpfs_work_add(1);
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t entry_index =
            base + ((uint64_t)slot << (unsigned)shift);

        if (entry == 0) {
            continue;
        }
        if (shift == 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (tmpfs_block_owned_valid(state, block, inode) == 0 ||
                block->index != entry_index || block->next != 0) {
                return 0;
            }
            if (entry_index >= keep) {
                tmpfs_trim_scan_record(scan, entry_index);
            }
        } else {
            struct tmpfs_radix *child = (struct tmpfs_radix *)entry;
            uint64_t span = 1ULL << (unsigned)shift;

            if (tmpfs_radix_node_owned(state, child, inode) == 0 ||
                child->level !=
                    (uint32_t)(shift - (int)TMPFS_RADIX_SHIFT) ||
                child->base_index != entry_index) {
                return 0;
            }
            if (entry_index >= keep) {
                if (tmpfs_radix_trim_validate_rec(
                        state, child,
                        shift - (int)TMPFS_RADIX_SHIFT,
                        entry_index, 0u, inode, scan) == 0) {
                    return 0;
                }
            } else if (entry_index + span <= keep) {
                continue;
            } else if (tmpfs_radix_trim_validate_rec(
                           state, child,
                           shift - (int)TMPFS_RADIX_SHIFT,
                           entry_index, keep, inode, scan) == 0) {
                return 0;
            }
        }
    }
    return tmpfs_radix_node_empty(node) == 0 ? 1 : 0;
}

/*
 * Post-preflight trim mutation.  The complete affected subtree has already
 * been validated by tmpfs_radix_trim_validate_rec().  Every slot is severed
 * only after its block or child radix node has been freed successfully; on
 * accounting failure the allocation stays linked from the tree and the
 * caller fail-closes the mount so quarantine scrub can still reach it.
 */
static int tmpfs_radix_trim_rec(struct tmpfs_state *state,
                                struct tmpfs_radix **nodep, int shift,
                                uint64_t base, uint64_t keep,
                                struct tmpfs_inode *inode)
{
    struct tmpfs_radix *node = *nodep;
    int changed = 0;
    uint32_t slot;

    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t entry_index =
            base + ((uint64_t)slot << (unsigned)shift);

        if (entry == 0) {
            continue;
        }
        if (shift == 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (entry_index >= keep) {
                /*
                 * Only sever the slot after the block free is confirmed;
                 * accounting failure leaves the allocation reachable.
                 */
                if (tmpfs_block_free(state, block, inode) == 0) {
                    return 0;
                }
                node->slots[slot] = 0;
                changed = 1;
            }
        } else {
            uint64_t child_base = entry_index;
            uint64_t span = 1ULL << (unsigned)shift;
            struct tmpfs_radix *child = (struct tmpfs_radix *)entry;

            if (child_base >= keep) {
                if (tmpfs_radix_trim_rec(
                        state, &child,
                        shift - (int)TMPFS_RADIX_SHIFT,
                        child_base, 0, inode) == 0) {
                    return 0;
                }
                if (child != 0) {
                    node->slots[slot] = child;
                    return 0;
                }
                node->slots[slot] = 0;
                changed = 1;
            } else if (child_base + span <= keep) {
                continue;
            } else {
                if (tmpfs_radix_trim_rec(
                        state, &child,
                        shift - (int)TMPFS_RADIX_SHIFT,
                        child_base, keep, inode) == 0) {
                    return 0;
                }
                node->slots[slot] = child;
                changed = 1;
            }
        }
    }
    if (changed != 0 && tmpfs_radix_node_empty(node) != 0) {
        if (tmpfs_radix_free_node(state, node, inode) == 0) {
            return 0;
        }
        *nodep = 0;
    }
    return 1;
}

static int tmpfs_radix_trim(struct tmpfs_state *state,
                            struct tmpfs_inode *inode, uint64_t keep,
                            uint64_t *removed_blocks_out)
{
    struct tmpfs_trim_scan scan;
    int boundary_present = 0;
    uint64_t new_extents = 0;

    if (tmpfs_inode_owned(state, inode) == 0) {
        return -1;
    }
    if (removed_blocks_out != 0) {
        *removed_blocks_out = 0u;
    }
    memset(&scan, 0, sizeof(scan));
    if (inode->root != 0) {
        if (tmpfs_radix_trim_validate_rec(
                state, inode->root, TMPFS_RADIX_ROOT_SHIFT, 0,
                keep, inode, &scan) == 0) {
            return -1;
        }
        if (keep > 0u) {
            if (tmpfs_radix_leaf_valid_at(state, inode, keep - 1u) == 0 ||
                tmpfs_radix_block_present(state, inode, keep - 1u,
                                          &boundary_present) == 0) {
                return -1;
            }
        }
        if (scan.has_removed != 0 &&
            inode->extents < scan.removed_extents) {
            return -1;
        }
        new_extents = inode->extents;
        if (scan.has_removed != 0) {
            new_extents -= scan.removed_extents;
            if (keep > 0u && boundary_present != 0 &&
                scan.first_removed == keep) {
                if (new_extents == ~(uint64_t)0) {
                    return -1;
                }
                new_extents++;
            }
        }
        if (keep == 0) {
            if (tmpfs_radix_trim_rec(state, &inode->root,
                                     TMPFS_RADIX_ROOT_SHIFT, 0, 0,
                                     inode) == 0) {
                tmpfs_state_fail_closed(state);
                return -1;
            }
        } else {
            if (tmpfs_radix_trim_rec(state, &inode->root,
                                     TMPFS_RADIX_ROOT_SHIFT, 0, keep,
                                     inode) == 0) {
                tmpfs_state_fail_closed(state);
                return -1;
            }
        }
        inode->extents = new_extents;
        if (removed_blocks_out != 0) {
            *removed_blocks_out = scan.removed_blocks;
        }
    }
    return 0;
}

static int tmpfs_buffer_range_overlap(const void *buffer, uint32_t length,
                                      const void *region,
                                      size_t region_length)
{
    uintptr_t buffer_start;
    uintptr_t buffer_end;
    uintptr_t region_start;
    uintptr_t region_end;

    if (buffer == 0 || region == 0 || length == 0 || region_length == 0) {
        return 0;
    }
    buffer_start = (uintptr_t)buffer;
    region_start = (uintptr_t)region;
    if (buffer_start > UINTPTR_MAX - (uintptr_t)length ||
        region_start > UINTPTR_MAX - (uintptr_t)region_length) {
        return 1;
    }
    buffer_end = buffer_start + (uintptr_t)length;
    region_end = region_start + (uintptr_t)region_length;
    return buffer_start < region_end && region_start < buffer_end;
}

static int tmpfs_out_length_aliases(const void *state, const void *node,
                                    const void *inode, const void *buffer,
                                    uint32_t length,
                                    const uint32_t *out_length)
{
    if (heap_range_intersects_heap(out_length, sizeof(*out_length)) != 0) {
        return 1;
    }
    if (tmpfs_buffer_range_overlap(out_length, sizeof(*out_length), state,
                                   sizeof(struct tmpfs_state)) ||
        tmpfs_buffer_range_overlap(out_length, sizeof(*out_length), node,
                                   sizeof(struct vfs_node)) ||
        (inode != 0 &&
         tmpfs_buffer_range_overlap(out_length, sizeof(*out_length), inode,
                                    sizeof(struct tmpfs_inode))) ||
        (buffer != 0 &&
         tmpfs_buffer_range_overlap(
             out_length, sizeof(*out_length), buffer,
             length != 0 ? length : (uint32_t)sizeof(*out_length)))) {
        return 1;
    }
    return 0;
}

static int tmpfs_buffer_aliases_range(struct tmpfs_state *state,
                                      struct vfs_node *node,
                                      struct tmpfs_inode *inode,
                                      const void *buffer, uint32_t length)
{
    /*
     * Kernel heap allocations include all VFS/tmpfs metadata and file
     * payload blocks.  The only heap-backed I/O buffers accepted are
     * explicitly marked VFS rollback scratch allocations; ordinary stack
     * and static buffers are outside the heap.  Reject heap-touching ranges
     * in O(1) and cross-check the directly addressed metadata objects.
     * External/scratch buffers cannot overlap any tmpfs tree object, so the
     * hot path never walks the full inode radix tree for alias checks.
     */
    if (heap_range_is_external_buffer(buffer, length) == 0) {
        return 1;
    }
    if (tmpfs_buffer_range_overlap(buffer, length, state, sizeof(*state)) ||
        tmpfs_buffer_range_overlap(buffer, length, node, sizeof(*node))) {
        return 1;
    }
    if (inode != 0 &&
        tmpfs_buffer_range_overlap(buffer, length, inode, sizeof(*inode))) {
        return 1;
    }
    return 0;
}

static int tmpfs_read(struct vfs_node *node, uint64_t offset, void *buffer,
                      uint32_t length, uint32_t *out_length)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    uint64_t end;
    uint64_t first_block;
    uint64_t last_block;
    uint64_t block_index;
    struct tmpfs_block *window_blocks[
        TMPFS_MAX_IO_BYTES / TMPFS_BLOCK_SIZE + 1u];
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        out_length == 0) {
        return -1;
    }
    if (node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    /*
     * Hot read path: O(1) state/inode header validation plus per-touched
     * block radix probes.  Full-tree validation is reserved for metadata,
     * accounting and destructive paths.
     */
    if (tmpfs_state_valid_hot_mode(state, node, 0) == 0) {
        return -1;
    }
    inode = tmpfs_inode_of(node);
    if (tmpfs_out_length_aliases(state, node, inode, buffer, length,
                                 out_length) != 0) {
        return -1;
    }
    if (length == 0) {
        *out_length = 0;
        return 0;
    }
    if (buffer == 0) {
        return -1;
    }
    if (offset >= node->size) {
        *out_length = 0;
        return 0;
    }

    if ((uint64_t)length > node->size - offset) {
        length = (uint32_t)(node->size - offset);
    }
    if (length > TMPFS_MAX_IO_BYTES) {
        return -1;
    }
    end = offset + (uint64_t)length;
    first_block = offset / TMPFS_BLOCK_SIZE;
    last_block = (end - 1u) / TMPFS_BLOCK_SIZE;
    if (tmpfs_buffer_aliases_range(state, node, inode, buffer,
                                   length) != 0) {
        return -1;
    }
    if (inode != 0 && inode->root != 0) {
        for (block_index = first_block; block_index <= last_block;
             ++block_index) {
            struct tmpfs_block *block = 0;

            if (tmpfs_radix_probe_block(state, inode, block_index,
                                        &block) != 0) {
                return -1;
            }
            if (block != 0 &&
                (block->data == 0 ||
                 tmpfs_block_data_valid(state, block) == 0)) {
                return -1;
            }
            if (block_index < first_block ||
                block_index - first_block >=
                    TMPFS_MAX_IO_BYTES / TMPFS_BLOCK_SIZE + 1u) {
                return -1;
            }
            window_blocks[block_index - first_block] = block;
        }
    }
    memset(buffer, 0, length);
    if (inode == 0 || inode->root == 0) {
        *out_length = length;
        return 0;
    }
    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            window_blocks[block_index - first_block];
        uint64_t block_start;
        uint64_t read_start;
        uint64_t read_end;

        if (block == 0) {
            continue;
        }
        block_start = block_index * TMPFS_BLOCK_SIZE;
        read_start = block_start > offset ? block_start : offset;
        read_end = block_start + TMPFS_BLOCK_SIZE < end
                       ? block_start + TMPFS_BLOCK_SIZE
                       : end;
        memcpy((uint8_t *)buffer + (read_start - offset),
               block->data + (read_start - block_start),
               (size_t)(read_end - read_start));
    }

    *out_length = length;
    return 0;
}

static void tmpfs_block_chain_detach(struct tmpfs_state *state,
                                     struct tmpfs_block *blocks,
                                     struct tmpfs_inode *inode)
{
    uint64_t guard = 0;

    while (blocks != 0 && guard < TMPFS_VALIDATE_MAX_BLOCKS) {
        struct tmpfs_block *next;

        if (tmpfs_block_owned_valid(state, blocks, inode) == 0) {
            return;
        }
        next = blocks->next;
        blocks->next = 0;
        blocks = next;
        guard++;
    }
}

static int tmpfs_rollback_blocks(struct tmpfs_state *state,
                                 struct tmpfs_inode *inode,
                                 struct tmpfs_block *blocks)
{
    if (tmpfs_inode_owned(state, inode) == 0) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    while (blocks != 0) {
        struct tmpfs_block *next;
        struct tmpfs_block *removed;

        if (tmpfs_block_owned_valid(state, blocks, inode) == 0) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        next = blocks->next;
        /*
         * During write rollback the temporary insertion list reuses
         * block->next.  Detach the link first so the radix removal sees the
         * persisted clean-block invariant instead of rejecting the node and
         * leaving a freed block referenced by a live radix slot.
         */
        blocks->next = 0;
        if (tmpfs_test_consume_rollback_remove_failure() != 0) {
            removed = 0;
        } else if (state->physical_blocks == 0 ||
                   state->physical_bytes <
                       sizeof(struct tmpfs_block) +
                           sizeof(struct tmpfs_block_data) +
                           TMPFS_BLOCK_SIZE +
                           3u * sizeof(struct tmpfs_radix)) {
            tmpfs_state_fail_closed(state);
            removed = 0;
        } else {
            removed = tmpfs_radix_remove(state, inode, blocks->index);
        }
        if (removed != blocks) {
            /*
             * The radix slot could not be confirmed removed.  Never free a
             * block that may still be reachable from the tree, and never
             * free a different block either: fail-close the whole mount and
             * leave all allocations intact for leak-safe containment.
             * Detach the temporary rollback chain links first so the
             * quarantined-state reclaim path can later recognize and free
             * every still-reachable block as a clean tree node.
             */
            tmpfs_block_chain_detach(state, next, inode);
            tmpfs_state_fail_closed(state);
            return -1;
        }
        if (tmpfs_block_free(state, blocks, inode) == 0) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        blocks = next;
    }
    return 0;
}

#define TMPFS_VALIDATE_WRITE_BLOCKS 8u

static int tmpfs_write_window_budget(struct tmpfs_state *state,
                                     struct tmpfs_inode *inode,
                                     uint64_t first_block,
                                     uint64_t last_block)
{
    uint64_t max_index = (TMPFS_MAX_FILE_BYTES - 1u) /
                         TMPFS_BLOCK_SIZE;
    uint64_t window_first;
    uint64_t window_last;
    uint64_t old_extents;
    uint64_t window_extents = 0;
    uint64_t final_extents;
    uint64_t index;
    int previous_present = 0;

    if (state == 0 || first_block > last_block ||
        last_block > max_index) {
        return 0;
    }
    window_first = first_block > 0u ? first_block - 1u : 0u;
    window_last = last_block < max_index ? last_block + 1u : max_index;
    old_extents = inode != 0 ? inode->extents : 0u;
    if (old_extents > (uint64_t)TMPFS_MAX_FILE_EXTENTS) {
        return 0;
    }
    if (inode != 0 &&
        ((inode->root != 0 && old_extents == 0u) ||
         (inode->root == 0 && old_extents != 0u))) {
        return 0;
    }
    if (inode != 0) {
        for (index = window_first; index <= window_last; ++index) {
            int present = 0;

            if (tmpfs_radix_block_present(state, inode, index,
                                          &present) == 0) {
                return 0;
            }
            if (present != 0 && previous_present == 0) {
                window_extents++;
            }
            previous_present = present;
            if (index == window_last) {
                break;
            }
        }
    }
    if (window_extents > old_extents) {
        return 0;
    }
    /*
     * Every block in [first_block, last_block] becomes allocated.  Each
     * existing extent intersecting or immediately adjacent to that interval
     * merges with it into one extent, so final = old - merged + 1.
     */
    final_extents = old_extents - window_extents + 1u;
    return final_extents <= (uint64_t)TMPFS_MAX_FILE_EXTENTS;
}

static int tmpfs_write_discard_provisional(struct tmpfs_state *state,
                                           struct vfs_node *node,
                                           struct tmpfs_inode *inode)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        inode == 0 ||
        heap_pointer_valid_exact(inode, sizeof(*inode)) == 0) {
        return 0;
    }
    if (node->private != inode && inode->node != node) {
        return 0;
    }
    /*
     * Clear the node's back-pointer only after the inode and its tree have
     * been freed.  On failure both references remain intact and the state
     * is quarantined so cleanup can still reach the allocations.
     */
    if (tmpfs_inode_free(state, inode) == 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    if (node->private == inode) {
        node->private = 0;
        tmpfs_refresh_registry_tag_node(node);
    }
    return 1;
}

static int tmpfs_write(struct vfs_node *node, uint64_t offset,
                       const void *buffer, uint32_t length,
                       uint32_t *out_length)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    struct tmpfs_block *prepared = 0;
    struct tmpfs_block *inserted = 0;
    uint64_t old_size;
    uint64_t new_size;
    uint64_t end;
    uint64_t delta;
    uint64_t first_block;
    uint64_t last_block;
    uint64_t block_index;
    uint64_t old_allocated = 0;
    uint64_t inserted_count = 0;
    int new_inode = 0;
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        out_length == 0) {
        return -1;
    }
    if (node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (state == 0) {
        return -1;
    }
    inode = tmpfs_inode_of(node);
    if (tmpfs_out_length_aliases(state, node, inode, buffer, length,
                                 out_length) != 0) {
        return -1;
    }
    if (state->bytes_used > state->max_bytes ||
        node->fs_accounted_size > state->max_bytes ||
        node->size > state->max_bytes) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    if (tmpfs_state_valid_hot_mode(state, node, 1) == 0) {
        return -1;
    }
    if (offset > TMPFS_MAX_FILE_BYTES ||
        (uint64_t)length > TMPFS_MAX_FILE_BYTES - offset) {
        return -1;
    }
    if (length == 0) {
        *out_length = 0;
        return 0;
    }
    if (buffer == 0 || length > TMPFS_MAX_IO_BYTES) {
        return -1;
    }
    if (node->private != 0 && inode == 0) {
        return -1;
    }
    old_size = node->size;
    if (inode != 0) {
        uint64_t old_max = tmpfs_inode_max_blocks(old_size);

        if (inode->sparse_holes > old_max) {
            return -1;
        }
        old_allocated = old_max - inode->sparse_holes;
    }
    end = offset + (uint64_t)length;
    new_size = end > old_size ? end : old_size;
    delta = new_size - old_size;
    if (delta > state->max_bytes - state->bytes_used) {
        return -1;
    }

    first_block = offset / TMPFS_BLOCK_SIZE;
    last_block = (end - 1u) / TMPFS_BLOCK_SIZE;
    if (tmpfs_buffer_aliases_range(state, node, inode, buffer,
                                   length) != 0) {
        return -1;
    }
    if (tmpfs_write_window_budget(state, inode, first_block,
                                  last_block) == 0) {
        return -1;
    }
    if (inode == 0) {
        inode = tmpfs_inode_alloc(state);
        if (inode == 0) {
            return -1;
        }
        new_inode = 1;
        /*
         * Expose the provisional inode through its node immediately so a
         * rollback failure that quarantines the mount still leaves every
         * radix/block allocation reachable by fail-closed scrub cleanup.
         */
        inode->node = node;
        node->private = inode;
        tmpfs_refresh_registry_tag_node(node);
    }

    if (node->private != 0 &&
        tmpfs_inode_of(node) != inode) {
        if (new_inode != 0 &&
            tmpfs_write_discard_provisional(state, node, inode) == 0) {
            tmpfs_state_fail_closed(state);
        }
        return -1;
    }
    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *existing;

        if (tmpfs_radix_probe(state, inode, block_index) != 0) {
            if (tmpfs_block_list_free(state, prepared, inode) == 0) {
                tmpfs_state_fail_closed(state);
            }
            if (new_inode != 0 &&
                tmpfs_write_discard_provisional(state, node, inode) == 0) {
                tmpfs_state_fail_closed(state);
            }
            return -1;
        }
        existing = tmpfs_radix_get(state, inode, block_index);
        if (existing != 0) {
            if (existing->index != block_index ||
                existing->data == 0) {
                if (tmpfs_block_list_free(state, prepared, inode) == 0) {
                    tmpfs_state_fail_closed(state);
                }
                if (new_inode != 0 &&
                    tmpfs_write_discard_provisional(state, node, inode) ==
                        0) {
                    tmpfs_state_fail_closed(state);
                }
                return -1;
            }
            continue;
        }
        {
            struct tmpfs_block *block =
                tmpfs_block_alloc(state, block_index, inode);

            if (block == 0) {
                if (tmpfs_block_list_free(state, prepared, inode) == 0) {
                    tmpfs_state_fail_closed(state);
                }
                if (new_inode != 0 &&
                    tmpfs_write_discard_provisional(state, node, inode) ==
                        0) {
                    tmpfs_state_fail_closed(state);
                }
                return -1;
            }
            block->next = prepared;
            prepared = block;
        }
    }

    while (prepared != 0) {
        struct tmpfs_block *block = prepared;
        struct tmpfs_block *remaining = prepared->next;

        block->next = 0;
        if (tmpfs_radix_insert(state, inode, block->index, block) != 0) {
            int rollback_failed;
            int cleanup_ok = 1;

            if (tmpfs_block_free(state, block, inode) == 0) {
                cleanup_ok = 0;
            }
            if (tmpfs_block_list_free(state, remaining, inode) == 0) {
                cleanup_ok = 0;
            }
            if (cleanup_ok == 0) {
                tmpfs_state_fail_closed(state);
            }
            rollback_failed =
                tmpfs_rollback_blocks(state, inode, inserted);
            if (new_inode != 0 && rollback_failed == 0 &&
                cleanup_ok != 0 &&
                tmpfs_write_discard_provisional(state, node, inode) == 0) {
                tmpfs_state_fail_closed(state);
            }
            return -1;
        }
        block->next = inserted;
        inserted = block;
        inserted_count++;
        prepared = remaining;
    }

    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            tmpfs_radix_get_mode(state, inode, block_index, 0);

        if (block == 0 || block->index != block_index ||
            block->data == 0) {
            int rollback_failed =
                tmpfs_rollback_blocks(state, inode, inserted);

            if (new_inode != 0 && rollback_failed == 0 &&
                tmpfs_write_discard_provisional(state, node, inode) == 0) {
                tmpfs_state_fail_closed(state);
            }
            return -1;
        }
    }

    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            tmpfs_radix_get_mode(state, inode, block_index, 0);
        uint64_t block_start = block_index * TMPFS_BLOCK_SIZE;
        uint64_t write_start =
            block_start > offset ? block_start : offset;
        uint64_t write_end =
            block_start + TMPFS_BLOCK_SIZE < end
                ? block_start + TMPFS_BLOCK_SIZE
                : end;
        uint64_t source = write_start - offset;
        uint64_t target = write_start - block_start;

        memcpy(block->data + target,
               (const uint8_t *)buffer + source,
               (size_t)(write_end - write_start));
    }

    /*
     * The temporary rollback list reused block->next while preparing and
     * inserting blocks.  Persisted radix-tree blocks must always have a
     * cleared link so structural validation can reject malformed chains.
     */
    while (inserted != 0) {
        struct tmpfs_block *next = inserted->next;

        inserted->next = 0;
        inserted = next;
    }

    if (new_inode != 0) {
        inode->node = node;
        node->private = inode;
        tmpfs_refresh_registry_tag_node(node);
    }
    {
        uint64_t new_max = tmpfs_inode_max_blocks(new_size);
        uint64_t allocated = old_allocated + inserted_count;

        if (allocated > new_max) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        inode->sparse_holes = new_max - allocated;
    }
    node->size = new_size;
    node->fs_accounted_size = new_size;
    if (node->fs_registered != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
    if (state->bytes_used > state->max_bytes ||
        delta > state->max_bytes - state->bytes_used) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    state->bytes_used += delta;
    if (state->bytes_used > state->bytes_peak) {
        state->bytes_peak = state->bytes_used;
    }
    tmpfs_state_touch(state);
    *out_length = length;
    return 0;
}
static int tmpfs_truncate(struct vfs_node *node, uint64_t size)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    uint64_t old_size;
    uint64_t allocated_blocks = 0;
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->type != VFS_NODE_FILE ||
        size > TMPFS_MAX_FILE_BYTES) {
        return -1;
    }

    state = tmpfs_state_of(node);
    if (state == 0) {
        return -1;
    }
    if (state->bytes_used > state->max_bytes ||
        node->fs_accounted_size > state->max_bytes ||
        node->size > state->max_bytes) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    if (tmpfs_state_valid_hot_mode(state, node, 1) == 0) {
        return -1;
    }
    old_size = node->size;
    if (size > old_size) {
        uint64_t delta = size - old_size;

        if (delta > state->max_bytes - state->bytes_used) {
            return -1;
        }
    } else if (size < old_size) {
        uint64_t released = old_size - size;

        if (released > state->bytes_used) {
            return -1;
        }
    }
    if (size < old_size && tmpfs_test_consume_truncate_failure() != 0) {
        return -1;
    }

    inode = tmpfs_inode_of(node);
    if (node->private != 0 && inode == 0) {
        return -1;
    }
    if (inode != 0) {
        uint64_t old_max = tmpfs_inode_max_blocks(old_size);

        if (inode->sparse_holes > old_max) {
            return -1;
        }
        allocated_blocks = old_max - inode->sparse_holes;
    }
    if (inode != 0 && old_size > 0) {
        uint64_t last_block = (old_size - 1u) / TMPFS_BLOCK_SIZE;

        if (tmpfs_radix_probe(state, inode, 0) != 0 ||
            tmpfs_radix_probe(state, inode, last_block) != 0) {
            return -1;
        }
    }
    if (size < old_size && inode != 0) {
        uint64_t keep_blocks =
            size == 0 ? 0
                      : (size + TMPFS_BLOCK_SIZE - 1u) /
                            TMPFS_BLOCK_SIZE;
        uint64_t removed_blocks = 0;

        if (tmpfs_radix_trim(state, inode, keep_blocks,
                             &removed_blocks) != 0 ||
            removed_blocks > allocated_blocks ||
            tmpfs_state_sane_mode_local(state, 0) == 0 ||
            (keep_blocks == 0 && inode->root != 0)) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        allocated_blocks -= removed_blocks;
        /*
         * A nonzero shrink that trims every allocated block must retain
         * the sparse inode: freeing it here would require a fresh inode
         * allocation (and could fail OOM) after the tree was already
         * mutated.  Only a final size of zero destroys the inode.
         */
        if (size == 0 && inode->root == 0) {
            if (tmpfs_inode_free(state, inode) == 0) {
                tmpfs_state_fail_closed(state);
                return -1;
            }
            node->private = 0;
            tmpfs_refresh_registry_tag_node(node);
            inode = 0;
            allocated_blocks = 0;
        }
    }
    if (size == 0 && inode != 0 && inode->root == 0) {
        if (tmpfs_inode_free(state, inode) == 0) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        node->private = 0;
        tmpfs_refresh_registry_tag_node(node);
        inode = 0;
        allocated_blocks = 0;
    }

    if (size > 0 && inode == 0) {
        inode = tmpfs_inode_alloc(state);
        if (inode == 0) {
            return -1;
        }
        inode->node = node;
        node->private = inode;
        tmpfs_refresh_registry_tag_node(node);
        allocated_blocks = 0;
    }
    if (size > 0) {
        uint64_t new_max = tmpfs_inode_max_blocks(size);

        if (inode == 0 || allocated_blocks > new_max) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        inode->sparse_holes = new_max - allocated_blocks;
    } else if (inode != 0) {
        inode->sparse_holes = 0u;
    }
    if (size > 0 && (size % TMPFS_BLOCK_SIZE) != 0 && inode != 0) {
        struct tmpfs_block *tail =
            tmpfs_radix_get(state, inode, size / TMPFS_BLOCK_SIZE);

        if (tail != 0 && tail->data != 0) {
            uint32_t offset = (uint32_t)(size % TMPFS_BLOCK_SIZE);

            memset(tail->data + offset, 0, TMPFS_BLOCK_SIZE - offset);
        }
    }
    if (size >= old_size) {
        uint64_t delta = size - old_size;

        if (state->bytes_used > state->max_bytes ||
            delta > state->max_bytes - state->bytes_used) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        state->bytes_used += delta;
    } else {
        uint64_t released = old_size - size;

        if (released > state->bytes_used) {
            tmpfs_state_fail_closed(state);
            return -1;
        }
        state->bytes_used -= released;
    }
    node->size = size;
    node->fs_accounted_size = size;
    if (node->fs_registered != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
    if (state->bytes_used > state->bytes_peak) {
        state->bytes_peak = state->bytes_used;
    }
    tmpfs_state_touch(state);
    return 0;
}

static int tmpfs_remove(struct vfs_node *node)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (tmpfs_state_valid_hot_mode(state, node, 1) == 0) {
        return -1;
    }
    if (node->fs_detached != 0u) {
        return -1;
    }
    if (node->type == VFS_NODE_DIR) {
        if (node->first_child != 0 || node->parent == 0) {
            return -1;
        }
        return tmpfs_detached_add(state, node);
    }
    if (node->type != VFS_NODE_FILE && node->type != VFS_NODE_DEV) {
        return -1;
    }
    if (node->type == VFS_NODE_FILE && node->private != 0) {
        struct tmpfs_inode *inode =
            (struct tmpfs_inode *)node->private;

        if (tmpfs_inode_of(node) == 0) {
            return -1;
        }
        if (node->size > 0) {
            uint64_t last_block =
                (node->size - 1u) / TMPFS_BLOCK_SIZE;

            if (tmpfs_radix_probe(state, inode, 0) != 0 ||
                tmpfs_radix_probe(state, inode, last_block) != 0) {
                return -1;
            }
        }
    }
    return tmpfs_detached_add(state, node);
}

static int tmpfs_reserve_node(struct vfs_node *fs_root,
                              struct vfs_node *child)
{
    struct tmpfs_state *state;
    struct tmpfs_reservation *reservation;
    struct tmpfs_reservation *previous = 0;
    struct tmpfs_reservation *match = 0;
    VFS_LOCK_GUARD();

    if (fs_root == 0 ||
        heap_pointer_valid(fs_root, sizeof(*fs_root)) == 0 ||
        child == 0 || heap_pointer_valid(child, sizeof(*child)) == 0) {
        return -1;
    }
    state = tmpfs_state_of(fs_root);
    if (state == 0 ||
        fs_root->type != VFS_NODE_DIR ||
        tmpfs_state_valid_strict_mode(state, fs_root) == 0) {
        return -1;
    }
    if (child == fs_root || child->root_node != 0u ||
        child->fs_data != state || child->ops != tmpfs_ops() ||
        child->fs_registered != 0u ||
        child->fs_quota_counted != 0u ||
        child->fs_detached != 0u ||
        child->fs_prev != 0 || child->fs_next != 0 ||
        child->fs_detached_prev != 0 ||
        child->fs_detached_next != 0 ||
        child->parent != 0 || child->next_sibling != 0) {
        return -1;
    }
    if (state->inodes_used >= state->max_inodes ||
        state->pending_reservations >= state->max_inodes ||
        state->pending_reservations >= ~(uint64_t)0 ||
        tmpfs_physical_can_add(state,
                               sizeof(struct tmpfs_reservation), 0) == 0 ||
        tmpfs_combined_budget_can_add(
            state, sizeof(struct tmpfs_reservation), 1) == 0) {
        return -1;
    }
    if (tmpfs_reservation_locate(state, child,
                                 &previous, &match) == 0) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    (void)previous;
    if (match != 0) {
        /* A candidate may only own one pending reservation at a time. */
        return -1;
    }
    reservation = (struct tmpfs_reservation *)
        kzalloc(sizeof(*reservation));
    if (reservation == 0) {
        return -1;
    }
    reservation->magic = TMPFS_RESERVATION_MAGIC;
    reservation->state_owner_id = state->owner_id;
    reservation->generation = state->generation;
    reservation->child = child;
    reservation->next = state->reservations;
    reservation->tag_low = 0;
    reservation->tag_high = 0;
    tmpfs_reservation_set_tag(state, reservation);
    if (reservation->tag_low == 0u && reservation->tag_high == 0u) {
        tmpfs_secret_wipe(reservation, sizeof(*reservation));
        kfree(reservation);
        tmpfs_state_fail_closed(state);
        return -1;
    }
    state->reservations = reservation;
    tmpfs_physical_add(state, sizeof(*reservation), 0);
    state->pending_reservations++;
    state->inodes_used++;
    state->validation_cursor = 0;
    state->validation_scan_version = 0;
    tmpfs_state_touch(state);
    return 0;
}

static void tmpfs_unreserve_node(struct vfs_node *fs_root,
                                 struct vfs_node *child)
{
    struct tmpfs_state *state;
    struct tmpfs_state *raw;
    struct tmpfs_reservation *previous = 0;
    struct tmpfs_reservation *match = 0;
    VFS_LOCK_GUARD();

    if (fs_root == 0 ||
        heap_pointer_valid(fs_root, sizeof(*fs_root)) == 0) {
        return;
    }
    state = tmpfs_state_of(fs_root);
    if (state == 0) {
        /*
         * Recover only a positively identified state object (matching root
         * or live magic) so corrupt/unknown pointers are never dereferenced
         * or poisoned.  An already-quarantined state is left untouched.
         */
        raw = (struct tmpfs_state *)fs_root->fs_data;
        if (raw != 0 &&
            heap_pointer_valid(raw, sizeof(*raw)) != 0 &&
            raw->quarantine_cleanup == 0u &&
            raw->quarantine_serial == 0u &&
            raw->validation_failed == 0u &&
            (raw->magic == TMPFS_STATE_MAGIC || raw->root == fs_root)) {
            tmpfs_state_fail_closed(raw);
        }
        return;
    }
    if (heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->magic != TMPFS_STATE_MAGIC ||
        fs_root->type != VFS_NODE_DIR ||
        tmpfs_registry_contains(state, fs_root) == 0 ||
        tmpfs_state_valid_strict_mode(state, fs_root) == 0 ||
        child == 0 || heap_pointer_valid(child, sizeof(*child)) == 0 ||
        child == fs_root ||
        state->pending_reservations == 0 ||
        state->inodes_used <= state->refs ||
        state->inodes_used <= 1) {
        tmpfs_state_fail_closed(state);
        return;
    }
    if (tmpfs_reservation_locate(state, child,
                                 &previous, &match) == 0 ||
        match == 0 ||
        state->physical_bytes < sizeof(*match)) {
        tmpfs_state_fail_closed(state);
        return;
    }
    if (tmpfs_physical_sub(state, sizeof(*match), 0) != 0) {
        return;
    }
    if (previous == 0) {
        state->reservations = match->next;
    } else {
        previous->next = match->next;
        tmpfs_reservation_set_tag(state, previous);
    }
    state->pending_reservations--;
    state->inodes_used--;
    match->magic = 0;
    match->state_owner_id = 0;
    match->generation = 0;
    match->child = 0;
    match->next = 0;
    match->tag_low = 0;
    match->tag_high = 0;
    tmpfs_secret_wipe(match, sizeof(*match));
    kfree(match);
    state->validation_cursor = 0;
    state->validation_scan_version = 0;
    tmpfs_state_touch(state);
}

static void tmpfs_registry_add(struct tmpfs_state *state,
                                struct vfs_node *node)
{
    struct vfs_node *head;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    if (state->magic != TMPFS_STATE_MAGIC ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 0u ||
        node->fs_prev != 0 || node->fs_next != 0) {
        tmpfs_state_fail_closed(state);
        return;
    }
    head = state->nodes;
    if (head != 0 &&
        (head == node ||
         heap_pointer_valid(head, sizeof(*head)) == 0 ||
         head->fs_data != state || head->ops != tmpfs_ops() ||
         head->fs_registered != 1u || head->fs_prev != 0)) {
        tmpfs_state_fail_closed(state);
        return;
    }
    node->fs_prev = 0;
    node->fs_next = head;
    if (head != 0) {
        head->fs_prev = node;
    }
    state->nodes = node;
    node->fs_registered = 1u;
    tmpfs_set_registry_tag(state, node);
    tmpfs_refresh_registry_tag_node(head);
    state->validation_cursor = 0;
    tmpfs_state_touch(state);
}

/*
 * Locate a registered node by walking the bounded registry from its head.
 * The complete path from state->nodes to the target plus the target's next
 * neighbor must validate before any unlink mutation.  Stopping after the
 * target is intentional: unlinking a node modifies only its adjacent links,
 * while tail corruption beyond the confirmed neighbor remains quarantined
 * by full-state validation and scrub preflight.
 */
static int tmpfs_registry_locate_node(struct tmpfs_state *state,
                                      struct vfs_node *node,
                                      struct vfs_node **previous_out,
                                      struct vfs_node **next_out)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint64_t guard = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        previous_out == 0 || next_out == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    cursor = state->nodes;
    while (cursor != 0 && guard < state->max_inodes) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_data != state ||
            cursor->ops != tmpfs_ops() ||
            cursor->fs_registered != 1u ||
            cursor->fs_prev != previous ||
            cursor->fs_detached > 1u ||
            tmpfs_registry_tag_matches(state, cursor) == 0) {
            return 0;
        }
        next = cursor->fs_next;
        if (cursor == node) {
            if (next == node || (next != 0 && next == previous) ||
                (next != 0 &&
                 (heap_pointer_valid(next, sizeof(*next)) == 0 ||
                  next->fs_data != state ||
                  next->ops != tmpfs_ops() ||
                  next->fs_registered != 1u ||
                  next->fs_prev != node ||
                  next->fs_detached > 1u ||
                  tmpfs_registry_tag_matches(state, next) == 0))) {
                return 0;
            }
            *previous_out = previous;
            *next_out = next;
            return 1;
        }
        previous = cursor;
        cursor = next;
        guard++;
    }
    return 0;
}

static int tmpfs_registry_remove(struct tmpfs_state *state,
                                  struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (tmpfs_registry_locate_node(state, node,
                                   &previous, &next) == 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    if (previous != 0) {
        previous->fs_next = next;
    } else {
        state->nodes = next;
    }
    if (next != 0) {
        next->fs_prev = previous;
    }
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_registered = 0u;
    node->fs_registry_tag = 0;
    node->fs_registry_tag_high = 0;
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->validation_cursor = 0;
    tmpfs_state_touch(state);
    return 1;
}

static int tmpfs_registry_contains(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (tmpfs_lock_guard_held() == 0 ||
        state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if (node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u) {
        return 0;
    }
    return tmpfs_registry_locate_node(state, node, &previous, &next);
}

static int tmpfs_detached_contains(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (tmpfs_lock_guard_held() == 0 ||
        state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if (node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_detached != 1u) {
        return 0;
    }
    return tmpfs_detached_locate_node(state, node, &previous, &next);
}

static int tmpfs_registry_unlink_node(struct tmpfs_state *state,
                                      struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (tmpfs_registry_locate_node(state, node,
                                   &previous, &next) == 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    if (previous != 0) {
        previous->fs_next = next;
    } else {
        state->nodes = next;
    }
    if (next != 0) {
        next->fs_prev = previous;
    }
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_registered = 0u;
    node->fs_registry_tag = 0;
    node->fs_registry_tag_high = 0;
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->validation_cursor = 0;
    tmpfs_state_touch(state);
    return 1;
}

/*
 * Quarantine cleanup helper: unlink a node using its own authenticated
 * prev/next links and the authenticated adjacent neighbors, without
 * requiring a walk from state->nodes.  This keeps fail-closed cleanup from
 * leaking accounting when an unrelated earlier link in the registry chain
 * is corrupted.  Every pointer and link is MAC-authenticated before use.
 */
static int tmpfs_registry_unlink_direct(struct tmpfs_state *state,
                                        struct vfs_node *node)
{
    struct vfs_node *previous;
    struct vfs_node *next;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        tmpfs_registry_tag_matches(state, node) == 0 ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_detached > 1u) {
        return 0;
    }
    previous = node->fs_prev;
    next = node->fs_next;
    if ((state->nodes == node) != (previous == 0)) {
        return 0;
    }
    if (previous != 0) {
        if (previous == node ||
            heap_pointer_valid(previous, sizeof(*previous)) == 0 ||
            previous->fs_data != state || previous->ops != tmpfs_ops() ||
            previous->fs_registered != 1u ||
            previous->fs_next != node) {
            return 0;
        }
    }
    if (next != 0) {
        if (next == node || next == previous ||
            heap_pointer_valid(next, sizeof(*next)) == 0 ||
            next->fs_data != state || next->ops != tmpfs_ops() ||
            next->fs_registered != 1u || next->fs_detached > 1u ||
            next->fs_prev != node) {
            return 0;
        }
    }
    if (previous != 0) {
        previous->fs_next = next;
    } else {
        state->nodes = next;
    }
    if (next != 0) {
        next->fs_prev = previous;
    }
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_registered = 0u;
    node->fs_registry_tag = 0;
    node->fs_registry_tag_high = 0;
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->validation_cursor = 0;
    tmpfs_state_touch(state);
    return 1;
}

static int tmpfs_detached_locate_node(struct tmpfs_state *state,
                                      struct vfs_node *node,
                                      struct vfs_node **previous_out,
                                      struct vfs_node **next_out)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint64_t guard = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        previous_out == 0 || next_out == 0 ||
        state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT ||
        node == state->root) {
        return 0;
    }
    cursor = state->detached;
    while (cursor != 0 && guard < state->max_inodes) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_data != state ||
            cursor->ops != tmpfs_ops() ||
            cursor->fs_registered != 1u ||
            cursor->fs_detached != 1u ||
            cursor->fs_detached_prev != previous ||
            cursor == state->root ||
            tmpfs_registry_tag_matches(state, cursor) == 0) {
            return 0;
        }
        next = cursor->fs_detached_next;
        if (cursor == node) {
            if (next == node || (next != 0 && next == previous) ||
                (next != 0 &&
                 (heap_pointer_valid(next, sizeof(*next)) == 0 ||
                  next->fs_data != state ||
                  next->ops != tmpfs_ops() ||
                  next->fs_registered != 1u ||
                  next->fs_detached != 1u ||
                  next->fs_detached_prev != node ||
                  tmpfs_registry_tag_matches(state, next) == 0))) {
                return 0;
            }
            *previous_out = previous;
            *next_out = next;
            return 1;
        }
        previous = cursor;
        cursor = next;
        guard++;
    }
    return 0;
}

static int tmpfs_detached_unlink_node(struct tmpfs_state *state,
                                      struct vfs_node *node)
{
    struct vfs_node *previous = 0;
    struct vfs_node *next = 0;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (tmpfs_detached_locate_node(state, node,
                                   &previous, &next) == 0) {
        tmpfs_state_fail_closed(state);
        return 0;
    }
    if (previous == 0) {
        state->detached = next;
    } else {
        previous->fs_detached_next = next;
    }
    if (next != 0) {
        next->fs_detached_prev = previous;
    }
    node->fs_detached = 0u;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
    if (node->fs_registered != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->detached_validation_cursor = 0;
    tmpfs_state_touch(state);
    return 1;
}

static int tmpfs_detached_unlink_direct(struct tmpfs_state *state,
                                        struct vfs_node *node)
{
    struct vfs_node *previous;
    struct vfs_node *next;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        tmpfs_registry_tag_matches(state, node) == 0 ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_detached != 1u ||
        node == state->root) {
        return 0;
    }
    previous = node->fs_detached_prev;
    next = node->fs_detached_next;
    if ((state->detached == node) != (previous == 0)) {
        return 0;
    }
    if (previous != 0) {
        if (previous == node ||
            heap_pointer_valid(previous, sizeof(*previous)) == 0 ||
            previous->fs_data != state || previous->ops != tmpfs_ops() ||
            previous->fs_registered != 1u ||
            previous->fs_detached != 1u ||
            previous->fs_detached_next != node) {
            return 0;
        }
    }
    if (next != 0) {
        if (next == node || next == previous ||
            heap_pointer_valid(next, sizeof(*next)) == 0 ||
            next->fs_data != state || next->ops != tmpfs_ops() ||
            next->fs_registered != 1u || next->fs_detached != 1u ||
            next->fs_detached_prev != node) {
            return 0;
        }
    }
    if (previous != 0) {
        previous->fs_detached_next = next;
    } else {
        state->detached = next;
    }
    if (next != 0) {
        next->fs_detached_prev = previous;
    }
    node->fs_detached = 0u;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
    if (node->fs_registered != 0u) {
        tmpfs_set_registry_tag(state, node);
    }
    tmpfs_refresh_registry_tag_node(previous);
    tmpfs_refresh_registry_tag_node(next);
    state->detached_validation_cursor = 0;
    tmpfs_state_touch(state);
    return 1;
}

static int tmpfs_inode_unshared(struct tmpfs_state *state,
                                struct tmpfs_inode *inode,
                                struct vfs_node *owner);

static void tmpfs_node_clear_fs_fields(struct vfs_node *node, int clear_private)
{
    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    if (clear_private != 0) {
        node->private = 0;
    }
    node->fs_accounted_size = 0;
    node->fs_quota_counted = 0;
    node->fs_data = 0;
    node->fs_registered = 0;
    node->fs_registry_tag = 0;
    node->fs_registry_tag_high = 0;
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_detached = 0;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
}

static struct vfs_node *tmpfs_scrub_next(struct vfs_node *node,
                                         int detached)
{
    return detached != 0 ? node->fs_detached_next : node->fs_next;
}

static int tmpfs_scrub_node_valid(struct tmpfs_state *state,
                                  struct vfs_node *node, int detached)
{
    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_detached > 1u) {
        return 0;
    }
    if (detached != 0) {
        if (node->fs_detached != 1u ||
            node == state->root || node->root_node != 0u ||
            node->parent != 0 || node->next_sibling != 0 ||
            node->first_child != 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_scrub_chain_complete(struct tmpfs_state *state,
                                      struct vfs_node *head, int detached,
                                      uint64_t *count_out,
                                      uint64_t *detached_flagged)
{
    struct vfs_node *cursor = head;
    struct vfs_node *previous = 0;
    uint64_t count = 0;
    uint64_t flagged = 0;
    uint64_t limit;

    if (count_out == 0 || detached_flagged == 0) {
        return 0;
    }
    limit = state != 0 ? state->max_inodes : 0;
    if (limit == 0 || limit > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    /*
     * Preflight before clearing any node: every chain must terminate inside
     * the inode bound, contain no cycles or malformed links, and every node
     * must still be a live registered tmpfs vfs_node referencing this state.
     * A bounded single pass rejects cycles because they cannot terminate
     * before the limit.  Aborting keeps any remaining node's fs_data alive.
     */
    while (cursor != 0) {
        if (count >= limit ||
            tmpfs_scrub_node_valid(state, cursor, detached) == 0 ||
            (detached != 0 ? cursor->fs_detached_prev
                           : cursor->fs_prev) != previous) {
            return 0;
        }
        if (cursor->fs_detached != 0u) {
            flagged++;
        }
        previous = cursor;
        cursor = tmpfs_scrub_next(cursor, detached);
        count++;
    }
    *count_out = count;
    *detached_flagged = flagged;
    return 1;
}

static int tmpfs_scrub_chain_has(struct tmpfs_state *state,
                                 struct vfs_node *head, int detached,
                                 struct vfs_node *target)
{
    struct vfs_node *cursor = head;
    uint64_t guard = 0;
    uint64_t limit = state == 0 ? 0 : state->max_inodes;

    if (target == 0) {
        return 1;
    }
    if (limit == 0 || limit > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    while (cursor != 0 && guard < limit) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor == target) {
            return 1;
        }
        cursor = tmpfs_scrub_next(cursor, detached);
        guard++;
    }
    return 0;
}

static int tmpfs_scrub_payload_detached(struct tmpfs_state *state,
                                         struct vfs_node *head,
                                         uint64_t *count_out)
{
    struct vfs_node *cursor = head;
    uint64_t count = 0;

    while (cursor != 0) {
        struct vfs_node *next;
        struct tmpfs_inode *inode;

        if (count >= state->max_inodes ||
            tmpfs_scrub_node_valid(state, cursor, 1) == 0) {
            return 0;
        }
        next = cursor->fs_detached_next;
        if (cursor->private != 0) {
            inode = (struct tmpfs_inode *)cursor->private;
            if (cursor->type != VFS_NODE_FILE ||
                inode == 0 ||
                tmpfs_inode_owned(state, inode) == 0 ||
                inode->node != cursor ||
                tmpfs_inode_unshared(state, inode, cursor) == 0) {
                return 0;
            }
            if (tmpfs_inode_free(state, inode) == 0) {
                return 0;
            }
            cursor->private = 0;
            tmpfs_refresh_registry_tag_node(cursor);
        }
        /*
         * Preserve all node metadata and chain links until every inode has
         * been freed.  A failed payload free therefore leaves every
         * remaining allocation reachable for a later cleanup attempt.
         */
        cursor = next;
        count++;
    }
    *count_out = count;
    return cursor == 0 ? 1 : 0;
}

static int tmpfs_scrub_payload_registered(struct tmpfs_state *state,
                                           struct vfs_node *head,
                                           uint64_t *count_out)
{
    struct vfs_node *cursor = head;
    uint64_t count = 0;

    while (cursor != 0) {
        struct vfs_node *next;

        if (count >= state->max_inodes ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        next = cursor->fs_next;
        if (cursor->fs_data == state) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)cursor->private;

            if (cursor->fs_detached != 0u) {
                /*
                 * Detached nodes were handled by the detached pass above;
                 * their payload pointer must already be clear.
                 */
                if (cursor->private != 0) {
                    return 0;
                }
            } else if (cursor->private != 0) {
                if (cursor->type != VFS_NODE_FILE ||
                    inode == 0 ||
                    tmpfs_inode_owned(state, inode) == 0 ||
                    inode->node != cursor ||
                    tmpfs_inode_unshared(state, inode, cursor) == 0) {
                    return 0;
                }
                if (tmpfs_inode_free(state, inode) == 0) {
                    return 0;
                }
                cursor->private = 0;
                tmpfs_refresh_registry_tag_node(cursor);
            }
        } else if (cursor->fs_detached == 0u) {
            return 0;
        }
        cursor = next;
        count++;
    }
    *count_out = count;
    return cursor == 0 ? 1 : 0;
}

static int tmpfs_scrub_clear_registered_links(struct vfs_node *head,
                                               uint64_t expected)
{
    struct vfs_node *cursor = head;
    uint64_t guard = 0;

    while (cursor != 0) {
        struct vfs_node *next;

        if (guard >= expected ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        next = cursor->fs_next;
        cursor->fs_accounted_size = 0;
        cursor->fs_quota_counted = 0;
        cursor->fs_data = 0;
        cursor->fs_registered = 0;
        cursor->fs_registry_tag = 0;
        cursor->fs_registry_tag_high = 0;
        cursor->fs_next = 0;
        cursor->fs_prev = 0;
        cursor->fs_detached = 0;
        cursor->fs_visit_epoch = 0u;
        cursor->private = 0;
        cursor = next;
        guard++;
    }
    return cursor == 0 && guard == expected ? 1 : 0;
}

static int tmpfs_scrub_clear_detached_links(struct vfs_node *head,
                                             uint64_t expected)
{
    struct vfs_node *cursor = head;
    uint64_t guard = 0;

    while (cursor != 0) {
        struct vfs_node *next;

        if (guard >= expected ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        next = cursor->fs_detached_next;
        cursor->fs_detached_next = 0;
        cursor->fs_detached_prev = 0;
        cursor->fs_detached = 0;
        cursor = next;
        guard++;
    }
    return cursor == 0 && guard == expected ? 1 : 0;
}

static int tmpfs_scrub_free_reservations(struct tmpfs_state *state)
{
    struct tmpfs_reservation *cursor;
    uint64_t pending;
    uint64_t bytes;
    uint64_t index;

    if (state == 0 || tmpfs_lock_guard_held() == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        tmpfs_reservation_list_valid_mode(state, 0) == 0) {
        return 0;
    }
    pending = state->pending_reservations;
    if (pending >
        (~(uint64_t)0) / sizeof(struct tmpfs_reservation)) {
        return 0;
    }
    bytes = pending * sizeof(struct tmpfs_reservation);
    if (tmpfs_physical_sub(state, bytes, 0) != 0) {
        return 0;
    }
    cursor = state->reservations;
    for (index = 0; index < pending; ++index) {
        struct tmpfs_reservation *next;

        if (cursor == 0 ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        next = cursor->next;
        cursor->magic = 0;
        cursor->state_owner_id = 0;
        cursor->generation = 0;
        cursor->child = 0;
        cursor->next = 0;
        cursor->tag_low = 0;
        cursor->tag_high = 0;
        tmpfs_secret_wipe(cursor, sizeof(*cursor));
        kfree(cursor);
        cursor = next;
    }
    if (cursor != 0) {
        return 0;
    }
    state->reservations = 0;
    state->pending_reservations = 0;
    return 1;
}

static void tmpfs_state_scrub_and_free(struct tmpfs_state *state)
{
    uint64_t registered_count = 0;
    uint64_t registered_detached = 0;
    uint64_t detached_count = 0;
    uint64_t detached_flagged = 0;
    uint64_t pending_reservations = 0;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0) {
        return;
    }
    if (state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT ||
        state->inodes_used > state->max_inodes) {
        return;
    }
    if (state->magic != TMPFS_STATE_MAGIC && state->magic != 0) {
        return;
    }
    if (tmpfs_scrub_chain_complete(state, state->nodes, 0,
                                   &registered_count,
                                   &registered_detached) == 0 ||
        tmpfs_scrub_chain_complete(state, state->detached, 1,
                                   &detached_count,
                                   &detached_flagged) == 0 ||
        tmpfs_reservation_list_valid_mode(state, 0) == 0) {
        /*
         * Corrupted/cyclic/overflowing registries or reservation lists
         * cannot be traversed within the inode bound.  Keep the state
         * allocation alive so any remaining live fs_data pointers do not
         * dangle.
         */
        return;
    }
    pending_reservations = state->pending_reservations;
    {
        uint64_t registered_expected = state->inodes_used;

        /*
         * Pending reservations have no registered node to scrub, but once
         * every live node has been released their authenticated records and
         * quota accounting must still be reclaimed so the state allocation
         * does not leak forever.
         */
        if (pending_reservations > registered_expected) {
            return;
        }
        registered_expected -= pending_reservations;
        if (registered_count != registered_expected ||
            detached_count != registered_detached ||
            detached_count != detached_flagged ||
            tmpfs_scrub_chain_has(state, state->nodes, 0,
                                  state->root) == 0) {
            return;
        }
    }
    /*
     * Explicitly validate the registry/detached set relationship before
     * mutating any node.  Every detached node must be a registered node
     * marked fs_detached, and every flagged registered node must appear in
     * the detached chain; malformed overlap, duplicate membership, cycles
     * and backpointer corruption all fail closed and keep state alive.
     */
    {
        uint32_t epoch;
        struct vfs_node *cursor;

        if (state->visit_epoch == ~(uint32_t)0) {
            if (tmpfs_reset_visit_epochs(state, 0) == 0) {
                return;
            }
            epoch = 1u;
        } else {
            epoch = state->visit_epoch + 1u;
            if (epoch == 0u) {
                epoch = 1u;
            }
        }
        state->visit_epoch = epoch;
        cursor = state->nodes;
        while (cursor != 0) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->fs_visit_epoch == epoch) {
                return;
            }
            tmpfs_set_visit_epoch(state, cursor, epoch);
            cursor = cursor->fs_next;
        }
        cursor = state->detached;
        while (cursor != 0) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->fs_visit_epoch != epoch) {
                return;
            }
            cursor = cursor->fs_detached_next;
        }
    }
    {
        uint64_t scrubbed_detached = 0;
        uint64_t scrubbed_registered = 0;

        /*
         * Scrub payloads from both chains while preserving every traversal
         * link.  The detached subset is scrubbed first so the registry pass
         * can clear the remaining registered-only nodes without re-freeing
         * shared inodes.
         */
        if (tmpfs_scrub_payload_detached(state, state->detached,
                                         &scrubbed_detached) == 0 ||
            tmpfs_scrub_payload_registered(state, state->nodes,
                                           &scrubbed_registered) == 0 ||
            scrubbed_detached != detached_count ||
            scrubbed_registered != registered_count) {
            return;
        }
        {
            uint64_t registered_after = state->inodes_used;

            if (pending_reservations > registered_after) {
                return;
            }
            registered_after -= pending_reservations;
            if (tmpfs_scrub_clear_registered_links(state->nodes,
                                                   registered_count) == 0 ||
                tmpfs_scrub_clear_detached_links(state->detached,
                                                 detached_count) == 0 ||
                registered_count != registered_after ||
                detached_count != registered_detached ||
                detached_count != detached_flagged) {
                return;
            }
        }
    }
    if (tmpfs_scrub_free_reservations(state) == 0) {
        return;
    }
    state->nodes = 0;
    state->detached = 0;
    state->root = 0;
    tmpfs_secret_wipe(state, sizeof(*state));
    kfree(state);
}

static void tmpfs_detach_from_parent(struct vfs_node *node)
{
    struct vfs_node *parent;
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint32_t guard = 0;

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    parent = node->parent;
    if (parent != 0 &&
        heap_pointer_valid(parent, sizeof(*parent)) != 0) {
        cursor = parent->first_child;
        while (cursor != 0 && guard <= VFS_MAX_DIR_ENTRIES) {
            if (cursor == node) {
                if (previous == 0) {
                    parent->first_child = cursor->next_sibling;
                } else {
                    previous->next_sibling = cursor->next_sibling;
                }
                break;
            }
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                break;
            }
            previous = cursor;
            cursor = cursor->next_sibling;
            guard++;
        }
    }
    node->parent = 0;
    node->next_sibling = 0;
    if (parent != 0 &&
        heap_pointer_valid(parent, sizeof(*parent)) != 0) {
        tmpfs_refresh_registry_tag_node(parent);
    }
    if (previous != 0 &&
        heap_pointer_valid(previous, sizeof(*previous)) != 0) {
        tmpfs_refresh_registry_tag_node(previous);
    }
    tmpfs_refresh_registry_tag_node(node);
}

static struct vfs_node *tmpfs_inode_other_owner(struct tmpfs_state *state,
                                                struct tmpfs_inode *inode,
                                                struct vfs_node *owner)
{
    struct vfs_node *cursor;
    uint64_t guard;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        inode == 0 || owner == 0 ||
        heap_pointer_valid(owner, sizeof(*owner)) == 0 ||
        state->max_inodes == 0 || state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    cursor = state->nodes;
    guard = 0;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor != owner && cursor->private == (void *)inode) {
            return cursor;
        }
        cursor = cursor->fs_next;
        guard++;
    }
    cursor = state->detached;
    guard = 0;
    while (cursor != 0 && guard < state->max_inodes) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor != owner && cursor->private == (void *)inode) {
            return cursor;
        }
        cursor = cursor->fs_detached_next;
        guard++;
    }
    return 0;
}

static int tmpfs_inode_unshared(struct tmpfs_state *state,
                                struct tmpfs_inode *inode,
                                struct vfs_node *owner)
{
    return tmpfs_inode_other_owner(state, inode, owner) == 0;
}
static int tmpfs_retain_rollback(struct tmpfs_state *state,
                                 struct vfs_node *node,
                                 int reservation_consumed)
{
    if (state == 0 || node == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (node->fs_detached != 0u) {
        if (tmpfs_detached_remove(state, node) != 0) {
            tmpfs_state_fail_closed(state);
            return 0;
        }
    }
    if (node->fs_registered != 0u) {
        if (tmpfs_registry_remove(state, node) == 0) {
            tmpfs_state_fail_closed(state);
            return 0;
        }
    }
    tmpfs_detach_from_parent(node);
    node->fs_quota_counted = 0u;
    if (reservation_consumed != 0) {
        /*
         * The reservation was already unlinked: pending_reservations was
         * decremented and state->refs incremented before strict validation.
         * Roll back the reference and node-inode count without touching the
         * reservation counter a second time.
         */
        if (state->refs == 0u || state->inodes_used == 0u) {
            tmpfs_state_fail_closed(state);
            return 0;
        }
        state->refs--;
        state->inodes_used--;
    }
    /*
     * A partially initialized node may already own a tmpfs inode.  Free it
     * only when strict ownership checks prove both the inode and its back
     * pointer belong to this node and state; foreign/malformed pointers are
     * left untouched for the caller's fail-closed path.  The node's private
     * pointer is cleared only after a confirmed inode free.
     */
    if (node->type == VFS_NODE_FILE && node->private != 0) {
        struct tmpfs_inode *inode =
            (struct tmpfs_inode *)node->private;

        if (tmpfs_inode_owned(state, inode) != 0 &&
            inode->node == node &&
            tmpfs_inode_unshared(state, inode, node) != 0) {
            if (tmpfs_inode_free(state, inode) == 0) {
                tmpfs_state_fail_closed(state);
                return 0;
            }
            node->private = 0;
        }
    }
    tmpfs_node_clear_fs_fields(node, 0);
    state->validation_cursor = 0;
    state->detached_validation_cursor = 0;
    state->validation_scan_version = 0;
    tmpfs_state_touch(state);
    return 1;
}

static int tmpfs_retain(struct vfs_node *node)
{
    struct tmpfs_state *state;
    struct tmpfs_reservation *reservation = 0;
    struct tmpfs_reservation *previous = 0;
    struct tmpfs_reservation *match = 0;
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (state == 0 && node->fs_registered == 0u &&
        node->fs_registry_tag == 0u &&
        node->fs_registry_tag_high == 0u) {
        state = tmpfs_state_of_candidate(node);
    }
    if (state == 0 || tmpfs_state_sane_mode(state) == 0) {
        return -1;
    }
    if (node->fs_registered != 0u) {
        /*
         * Duplicate retain of an already-registered node must be a no-op;
         * incrementing state->refs again breaks the refs == inodes_used
         * invariant and leaks the shared filesystem state on final release.
         */
        return tmpfs_state_valid_strict_mode(state, node) != 0
                   ? 0
                   : -1;
    }
    if (node->fs_data != state ||
        node->fs_quota_counted != 1u ||
        node->ops != tmpfs_ops()) {
        /*
         * Undo a concrete pending reservation before failing so the caller
         * cannot leave an orphaned record behind.  A reserved candidate is
         * normally marked quota-counted by VFS before retain; also handle a
         * direct caller that reserved but cleared the quota flag.
         */
        if (node->fs_data == state) {
            if (tmpfs_reservation_locate(state, node,
                                         &previous, &match) == 0) {
                tmpfs_state_fail_closed(state);
                return -1;
            }
            if (match != 0) {
                if (state->pending_reservations == 0 ||
                    state->inodes_used <= state->refs ||
                    state->inodes_used <= 1 ||
                    tmpfs_physical_sub(state, sizeof(*match), 0) != 0) {
                    tmpfs_state_fail_closed(state);
                    return -1;
                }
                if (previous == 0) {
                    state->reservations = match->next;
                } else {
                    previous->next = match->next;
                    tmpfs_reservation_set_tag(state, previous);
                }
                state->pending_reservations--;
                state->inodes_used--;
                match->magic = 0;
                match->state_owner_id = 0;
                match->generation = 0;
                match->child = 0;
                match->next = 0;
                match->tag_low = 0;
                match->tag_high = 0;
                tmpfs_secret_wipe(match, sizeof(*match));
                kfree(match);
                node->fs_quota_counted = 0u;
                tmpfs_node_clear_fs_fields(node, 0);
                state->validation_cursor = 0;
                state->detached_validation_cursor = 0;
                state->validation_scan_version = 0;
                tmpfs_state_touch(state);
            }
        }
        return -1;
    }
    if (tmpfs_reservation_locate(state, node,
                                 &previous, &match) == 0 ||
        match == 0 ||
        state->pending_reservations == 0 ||
        state->pending_reservations > state->max_inodes ||
        state->inodes_used <= state->refs ||
        state->inodes_used <= 1 ||
        state->refs == ~(uint64_t)0 ||
        state->physical_bytes < sizeof(*match)) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    reservation = match;
    if (tmpfs_physical_sub(state, sizeof(*reservation), 0) != 0) {
        return -1;
    }
    if (previous == 0) {
        state->reservations = reservation->next;
    } else {
        previous->next = reservation->next;
        tmpfs_reservation_set_tag(state, previous);
    }
    /*
     * Consume the reservation atomically in accounting terms before any
     * fallible inode allocation or registry insertion: pending becomes a
     * registered reference while inodes_used stays unchanged.  The record
     * itself is wiped/freed below; if strict validation rejects the node the
     * rollback undoes refs/inodes without decrementing pending twice.
     */
    state->pending_reservations--;
    state->refs++;
    reservation->magic = 0;
    reservation->state_owner_id = 0;
    reservation->generation = 0;
    reservation->child = 0;
    reservation->next = 0;
    reservation->tag_low = 0;
    reservation->tag_high = 0;
    tmpfs_secret_wipe(reservation, sizeof(*reservation));
    kfree(reservation);

    if (node->type == VFS_NODE_FILE && node->private == 0 &&
        node->size == 0u && node->fs_accounted_size == 0u) {
        struct tmpfs_inode *inode = tmpfs_inode_alloc(state);

        if (inode == 0) {
            (void)tmpfs_retain_rollback(state, node, 1);
            return -1;
        }
        inode->node = node;
        node->private = inode;
    }
    tmpfs_registry_add(state, node);
    if (tmpfs_state_valid_strict_mode(state, node) == 0) {
        (void)tmpfs_retain_rollback(state, node, 1);
        return -1;
    }
    tmpfs_state_touch(state);
    return 0;
}

static void tmpfs_release_anchor(struct tmpfs_state *state);

static void tmpfs_release_preserve(struct vfs_node *node,
                                   struct tmpfs_state *state)
{
    if (node != 0 &&
        heap_pointer_valid(node, sizeof(*node)) != 0 &&
        node->refs == 0u) {
        /*
         * VFS calls release after dropping the final reference to zero.
         * Re-arm a reference when the node could not be safely unlinked so
         * vfs_node_finalize_locked() keeps the still-linked node allocated
         * instead of freeing it underneath the quarantined state.  Refresh
         * the authenticated tag while the state is still live so the
         * re-armed refcount does not look like MAC tampering.
         */
        node->refs = 1u;
        node->fail_closed = 1u;
        tmpfs_refresh_registry_tag_node(node);
    }
    if (state != 0 &&
        heap_pointer_valid(state, sizeof(*state)) != 0) {
        tmpfs_state_fail_closed(state);
    }
}

/*
 * Free a file node's inode while its node is still reachable from the
 * registry/detached chains.  The node pointer is cleared only after
 * tmpfs_inode_free() confirms the whole radix tree was released.  Returns
 * 1 on success, 0 on failure with the inode reference preserved; `other_out`
 * receives a cross-linked sibling owner when the inode is shared.
 */
static int tmpfs_release_payload_inode(struct vfs_node *node,
                                       struct tmpfs_state *state,
                                       struct vfs_node **other_out)
{
    struct tmpfs_inode *inode;

    if (other_out != 0) {
        *other_out = 0;
    }
    if (node == 0 || state == 0 || node->private == 0 ||
        node->type != VFS_NODE_FILE) {
        return 1;
    }
    inode = (struct tmpfs_inode *)node->private;
    if (tmpfs_inode_owned(state, inode) == 0 ||
        inode->node != node) {
        return 1;
    }
    {
        struct vfs_node *other =
            tmpfs_inode_other_owner(state, inode, node);

        if (other != 0) {
            if (other_out != 0) {
                *other_out = other;
            }
            return 1;
        }
    }
    if (tmpfs_inode_free(state, inode) == 0) {
        return 0;
    }
    node->private = 0;
    tmpfs_refresh_registry_tag_node(node);
    return 1;
}

static void tmpfs_release_fail_closed(struct vfs_node *node,
                                      struct tmpfs_state *state)
{
    uint64_t accounted = 0;
    int registered;
    int detached;

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    if (state == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0) {
        tmpfs_node_clear_fs_fields(node, 0);
        return;
    }
    /*
     * Fail closed: remove the dying node from whatever state queues
     * actually contain it, release its quota/ref share, and free the
     * shared state when the final reference is gone.  Unregistered fake
     * nodes never perturb counters belonging to live filesystem state.
     * All chain walks are bounded pointer-validated walks so corrupted
     * magic/fields cannot cause an unbounded dereference here.
     */
    registered = tmpfs_registry_contains(state, node);
    detached = tmpfs_detached_contains(state, node);
    {
        int authentic = tmpfs_registry_tag_matches(state, node) != 0 &&
            node->fs_data == state && node->ops == tmpfs_ops() &&
            node->fs_registered == 1u && node->fs_detached <= 1u;

        /*
         * If an unrelated link earlier in the chain is corrupt, the bounded
         * walk above cannot reach this authenticated node.  Use the node's
         * own MAC-authenticated links and authenticated immediate neighbors
         * so cleanup still unlinks and accounts instead of leaking.
         */
        if (authentic != 0) {
            /* Every detached node remains a member of the registry chain. */
            registered = 1;
            if (node->fs_detached == 1u) {
                detached = 1;
            }
        }
    }

    if (detached != 0) {
        if (tmpfs_detached_unlink_node(state, node) == 0) {
            (void)tmpfs_detached_unlink_direct(state, node);
        }
    }
    if (registered == 0) {
        if (state->root == node) {
            state->root = 0;
        }
        tmpfs_node_clear_fs_fields(node, 1);
        return;
    }
    if (tmpfs_registry_unlink_node(state, node) == 0) {
        (void)tmpfs_registry_unlink_direct(state, node);
    }
    if (state->root == node) {
        state->root = 0;
    }
    accounted = node->fs_accounted_size;
    if (node->private != 0) {
        struct tmpfs_inode *inode =
            (struct tmpfs_inode *)node->private;

        if (tmpfs_inode_owned(state, inode) != 0 &&
            inode->node == node) {
            struct vfs_node *other =
                tmpfs_inode_other_owner(state, inode, node);

            if (other != 0) {
                inode->node = other;
            } else if (tmpfs_inode_unshared(state, inode, node) != 0) {
                (void)tmpfs_inode_free(state, inode);
            }
        }
    }
    if (state->bytes_used >= accounted) {
        state->bytes_used -= accounted;
    }
    /*
     * Never clamp an underflowed accounting value to zero: preserving the
     * pre-release bytes_used evidence keeps quarantine state observable
     * and avoids hiding corruption behind a normalized counter.
     */
    if (state->inodes_used > 0) {
        state->inodes_used--;
    }
    if (state->refs > 0) {
        state->refs--;
    }
    tmpfs_state_touch(state);
    tmpfs_node_clear_fs_fields(node, 1);
    if (state->refs == 0) {
        tmpfs_state_scrub_and_free(state);
    }
}

static void tmpfs_release_anchor(struct tmpfs_state *state)
{
    struct vfs_node *anchor;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0 ||
        state->root_anchored == 0u || state->refs != 1u ||
        state->inodes_used != 1u || state->detached != 0 ||
        state->root == 0 ||
        heap_pointer_valid(state->root, sizeof(*state->root)) == 0) {
        return;
    }
    anchor = state->root;
    if (state->nodes != anchor || anchor->refs != 1u ||
        anchor->fs_data != state || anchor->ops != tmpfs_ops() ||
        anchor->fs_registered != 1u || anchor->fs_detached != 0u ||
        anchor->fs_prev != 0 || anchor->fs_next != 0 ||
        tmpfs_registry_contains(state, anchor) == 0 ||
        anchor->type != VFS_NODE_DIR || anchor->root_node != 1u ||
        anchor->first_child != 0 || anchor->parent != 0 ||
        anchor->next_sibling != 0 ||
        tmpfs_registry_tag_valid(state, anchor) == 0) {
        return;
    }
    if (tmpfs_registry_remove(state, anchor) == 0) {
        return;
    }
    state->root = 0;
    state->inodes_used = 0;
    state->refs = 0;
    state->root_anchored = 0u;
    tmpfs_node_clear_fs_fields(anchor, 1);
    tmpfs_state_touch(state);
    tmpfs_state_scrub_and_free(state);
    /*
     * The state was scrubbed and freed above; anchor->fs_data is now zero,
     * so this nested release only clears node metadata and frees the VFS
     * node rather than touching the released state.
     */
    vfs_node_release(anchor);
}

static void tmpfs_release(struct vfs_node *node)
{
    struct tmpfs_state *state;
    uint64_t accounted = 0;
    VFS_LOCK_GUARD();

    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    state = tmpfs_state_of(node);
    if (state == 0) {
        struct tmpfs_state *raw =
            (struct tmpfs_state *)node->fs_data;
        int live_owned = raw != 0 && node->ops == tmpfs_ops() &&
            heap_pointer_valid(raw, sizeof(*raw)) != 0 &&
            raw->magic == TMPFS_STATE_MAGIC &&
            raw->owner_id != 0u && raw->generation != 0u &&
            raw->auth_key != 0u && raw->auth_key_high != 0u &&
            raw->quarantine_cleanup == 0u &&
            raw->quarantine_serial == 0u &&
            raw->validation_failed == 0u;

        /*
         * A registered node whose state-of lookup failed (corrupted link,
         * tag or field) must still quarantine its live owning state before
         * fail-closed cleanup.  Unregistered candidate/fake nodes keep the
         * legacy raw cleanup path so they never perturb live mount state.
         */
        if (live_owned != 0 && node->fs_registered == 1u) {
            tmpfs_state_fail_closed(raw);
            tmpfs_release_fail_closed(node, raw);
            return;
        }
        /*
         * A valid pointer with zero magic is a fail-closed mount whose
         * fields were intact when invalidation happened; reclaim it through
         * bounded fail-closed cleanup.  Corrupted/unknown magic or invalid
         * pointers are never dereferenced: clear only this node's fields.
         */
        if (raw == 0 || node->ops != tmpfs_ops() ||
            heap_pointer_valid(raw, sizeof(*raw)) == 0 ||
            (raw->magic != 0u && raw->magic != TMPFS_STATE_MAGIC) ||
            tmpfs_state_quarantine_valid(raw) == 0) {
            tmpfs_node_clear_fs_fields(node, 0);
            return;
        }
        tmpfs_release_fail_closed(node, raw);
        return;
    }
    if (tmpfs_state_valid_release_mode(state, node) == 0) {
        /*
         * Release validation failed on a node owned by this live state.
         * Quarantine unconditionally: requiring registry/detached membership
         * lets earlier chain corruption make the membership probes return 0
         * and silently skip invalidation/decrement.
         */
        if (node->fs_data == state && node->ops == tmpfs_ops()) {
            tmpfs_state_fail_closed(state);
        }
        tmpfs_release_fail_closed(node, state);
        return;
    }
    /*
     * A mount root may be released while open descriptors still keep other
     * nodes registered in this state (mount replacement leaves open
     * descriptors bound to the old filesystem).  Keep the root node alive as
     * the state's registered anchor so local/root validation remains valid;
     * VFS sees the revived reference and skips final kfree.  When the last
     * orphan node leaves, tmpfs_release_anchor() tears the anchor down.
     */
    if (node == state->root && state->refs > 1u) {
        node->refs = 1u;
        tmpfs_refresh_registry_tag_node(node);
        state->root_anchored = 1u;
        tmpfs_state_touch(state);
        return;
    }

    {
        struct vfs_node *previous = 0;
        struct vfs_node *next = 0;
        struct vfs_node *other_owner = 0;

        if (node->fs_detached != 0u &&
            tmpfs_detached_locate_node(state, node,
                                       &previous, &next) == 0) {
            tmpfs_release_preserve(node, state);
            return;
        }
        if (tmpfs_registry_locate_node(state, node,
                                       &previous, &next) == 0) {
            tmpfs_release_preserve(node, state);
            return;
        }
        if (tmpfs_release_payload_inode(node, state,
                                        &other_owner) == 0) {
            tmpfs_release_preserve(node, state);
            return;
        }
        if (node->fs_detached != 0u &&
            tmpfs_detached_remove(state, node) != 0) {
            tmpfs_release_preserve(node, state);
            return;
        }
        if (tmpfs_registry_remove(state, node) == 0) {
            tmpfs_release_preserve(node, state);
            return;
        }
        if (other_owner != 0 && node->private != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)node->private;

            if (tmpfs_inode_owned(state, inode) != 0 &&
                inode->node == node) {
                inode->node = other_owner;
            }
        }
    }
    accounted = node->fs_accounted_size;
    if (state->bytes_used >= accounted) {
        state->bytes_used -= accounted;
    }
    if (state->inodes_used > 0) {
        state->inodes_used--;
    }
    if (state->root == node) {
        state->root = 0;
    }
    tmpfs_node_clear_fs_fields(node, 1);
    if (state->refs > 0) {
        state->refs--;
    }
    tmpfs_state_touch(state);
    if (state->refs == 0) {
        tmpfs_state_scrub_and_free(state);
    } else if (state->root_anchored != 0u && state->refs == 1u &&
               node != state->root) {
        tmpfs_release_anchor(state);
    }
}

static const struct vfs_ops tmpfs_file_ops = {
    tmpfs_read,
    tmpfs_write,
    tmpfs_truncate,
    tmpfs_remove,
    0,
    0,
    tmpfs_retain,
    tmpfs_release,
    tmpfs_reserve_node,
    tmpfs_unreserve_node,
    tmpfs_link_changed
};

const struct vfs_ops *tmpfs_ops(void)
{
    return &tmpfs_file_ops;
}

struct vfs_node *tmpfs_create_root_with_limits(uint64_t max_bytes,
                                                uint64_t max_inodes)
{
    struct tmpfs_state *state;
    struct vfs_node *root;
    VFS_LOCK_GUARD();

    /*
     * Reject out-of-range limits explicitly.  Silently substituting the much
     * smaller defaults hides misconfiguration and creates unexpected quota
     * failures (or downgraded isolation) for the caller.
     */
    if (max_bytes == 0 || max_bytes > TMPFS_MAX_BYTES_LIMIT ||
        max_inodes == 0 || max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }

    state = (struct tmpfs_state *)kzalloc(sizeof(*state));
    if (state == 0) {
        return 0;
    }
    state->max_bytes = max_bytes;
    state->max_inodes = max_inodes;
    state->inodes_used = 1;
    state->refs = 1;
    state->owner_id = tmpfs_next_owner_id();
    state->generation = tmpfs_next_generation();
    {
        uint8_t key_material[16];
        uint32_t attempt;
        int derived = 0;

        for (attempt = 0; attempt < 4u; ++attempt) {
            uint64_t low;
            uint64_t high;

            if (entropy_derive_secret(key_material, sizeof(key_material),
                                      0x544D504653534543ULL) !=
                (int)sizeof(key_material)) {
                break;
            }
            low = tmpfs_load_le64(key_material);
            high = tmpfs_load_le64(key_material + 8u);
            if (low != 0u && high != 0u) {
                state->auth_key = low;
                state->auth_key_high = high;
                derived = 1;
                break;
            }
        }
        tmpfs_secret_wipe(key_material, sizeof(key_material));
        if (derived == 0) {
            tmpfs_secret_wipe(state, sizeof(*state));
            kfree(state);
            return 0;
        }
    }
    state->quarantine_serial = 0;
    state->quarantine_cleanup = 0;
    state->validation_failed = 0;
    state->magic = TMPFS_STATE_MAGIC;
    state->mutation_version = 1;
    state->validated_version = 0;
    state->validation_cursor = 0;
    state->detached_validation_cursor = 0;
    state->pending_reservations = 0;
    state->validation_scan_version = 0;
    state->validation_block_cursor = 0;
    state->validation_registry_checked = 0;
    state->validation_detached_checked = 0;

    root = vfs_node_create_root("/", VFS_NODE_DIR, 0755u);
    if (root == 0) {
        tmpfs_secret_wipe(state, sizeof(*state));
        kfree(state);
        return 0;
    }
    root->ops = &tmpfs_file_ops;
    root->private = 0;
    root->fs_data = state;
    root->fs_quota_counted = 1;
    state->root = root;
    tmpfs_registry_add(state, root);
    return root;
}

struct vfs_node *tmpfs_create_root(uint64_t max_bytes)
{
    return tmpfs_create_root_with_limits(max_bytes,
                                         TMPFS_DEFAULT_MAX_INODES);
}

uint64_t tmpfs_bytes_used(struct vfs_node *root)
{
    struct tmpfs_state *state;
    uint64_t used;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full_node_mode(state, root) == 0) {
        return 0;
    }
    used = state->bytes_used;
    return used;
}

uint64_t tmpfs_inodes_used(struct vfs_node *root)
{
    struct tmpfs_state *state;
    uint64_t used;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full_node_mode(state, root) == 0) {
        return 0;
    }
    used = state->inodes_used;
    return used;
}

uint64_t tmpfs_max_bytes(struct vfs_node *root)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full_node_mode(state, root) == 0) {
        return 0;
    }
    return state->max_bytes;
}

uint64_t tmpfs_max_inodes(struct vfs_node *root)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full_node_mode(state, root) == 0) {
        return 0;
    }
    return state->max_inodes;
}

void tmpfs_registry_refresh(struct vfs_node *node)
{
    VFS_LOCK_GUARD();

    tmpfs_refresh_registry_tag_node(node);
}

int tmpfs_registry_node_tag_valid(struct vfs_node *node)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(node);
    if (state == 0) {
        return 0;
    }
    return tmpfs_registry_tag_valid(state, node);
}

#ifdef RBOS_TMPFS_TEST_HOOKS
void tmpfs_test_inject_rollback_remove_failure(void)
{
    __atomic_add_fetch(&tmpfs_test_rollback_remove_failures, 1u,
                       __ATOMIC_RELAXED);
}

void tmpfs_test_inject_truncate_failure(void)
{
    __atomic_add_fetch(&tmpfs_test_truncate_failures, 1u,
                       __ATOMIC_RELAXED);
}

int tmpfs_test_radix_insert_direct(struct vfs_node *node, uint64_t index)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    struct tmpfs_block *block;
    VFS_LOCK_GUARD();

    if (node == 0 || node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    inode = tmpfs_inode_of(node);
    if (state == 0 || inode == 0) {
        return -1;
    }
    block = tmpfs_block_alloc(state, index, inode);
    if (block == 0) {
        return -1;
    }
    if (tmpfs_radix_insert(state, inode, index, block) != 0) {
        if (tmpfs_block_free(state, block, inode) == 0) {
            tmpfs_state_fail_closed(state);
        }
        return -1;
    }
    return 0;
}

int tmpfs_test_radix_remove_direct(struct vfs_node *node, uint64_t index)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    struct tmpfs_block *block;
    VFS_LOCK_GUARD();

    if (node == 0 || node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    inode = tmpfs_inode_of(node);
    if (state == 0 || inode == 0) {
        return -1;
    }
    block = tmpfs_radix_remove(state, inode, index);
    if (block == 0) {
        return -1;
    }
    if (tmpfs_block_free(state, block, inode) == 0) {
        tmpfs_state_fail_closed(state);
        return -1;
    }
    return 0;
}
#endif
