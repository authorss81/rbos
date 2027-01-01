#include "vfs.h"
#include "vfs_internal.h"

#include "heap.h"
#include "memutil.h"
#include "ramfs.h"
#include "sched.h"
#include "smp.h"
#include "unicode_policy_table.h"

static int mode_executable(uint32_t mode);
static int path_bytes_valid(const char *text, size_t length);
static void vfs_link_changed(struct vfs_node *node);

#define VFS_TX_BACKUP_LIMIT (1024u * 1024u)
#define VFS_TX_CHUNK_BYTES (64u * 1024u)
#define VFS_RELEASE_WORK_LIMIT (VFS_MAX_DIR_ENTRIES * VFS_MAX_DIR_ENTRIES)

/*
 * Compiler-resistant zeroization for VFS snapshots, transaction backups and
 * replaced backing stores.  Volatile stores plus barriers prevent dead-store
 * elimination from leaving plaintext file contents in recycled heap memory.
 */
__attribute__((noinline))
static void vfs_secret_wipe(void *buffer, size_t length)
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

static void vfs_scrub_free(void *buffer, size_t length)
{
    if (buffer == 0) {
        return;
    }
    vfs_secret_wipe(buffer, length);
    kfree(buffer);
}

static int vfs_node_pointer_valid(const struct vfs_node *node)
{
    return node != 0 && heap_pointer_valid(node, sizeof(*node)) != 0;
}

#define VFS_LOCK_OWNER_NONE (~(uint64_t)0)
#define VFS_LOCK_ACQUIRE_FAILED 0ULL
#define VFS_APIC_TOKEN_TAG (1ULL << 32)
#define VFS_TOKENLESS_TOKEN_TAG 0x544C535300000000ULL

static struct smp_spinlock vfs_state_lock_word;
static volatile uint64_t vfs_state_lock_owner = VFS_LOCK_OWNER_NONE;
static volatile uint32_t vfs_state_lock_depth;
static volatile uint64_t vfs_tokenless_serial;

static int vfs_topology_apic_id(uint32_t leaf, uint64_t *out)
{
    uint32_t eax = leaf;
    uint32_t ebx = 0;
    uint32_t ecx = 0;
    uint32_t edx = 0;
    uint32_t level_type;

    /* Topology leaves report the x2APIC ID and level type for subleaf 0. */
    __asm__ volatile("cpuid"
                     : "+a"(eax), "=b"(ebx), "+c"(ecx), "=d"(edx));
    level_type = (ecx >> 8) & 0xFFu;
    if (ebx == 0u || level_type == 0u || level_type > 5u) {
        return 0;
    }
    *out = (uint64_t)edx;
    return 1;
}

/*
 * Recursive lock ownership must identify a logical CPU unambiguously.
 * The primary identity is the per-CPU GS-based identity installed by SMP
 * bring-up.  If that is unavailable, only a validated x2APIC topology ID
 * may be used; the legacy 8-bit APIC byte is never a fallback because it
 * aliases on x2APIC/sparse topologies.  An invalid token (zero) forces the
 * caller onto fail-closed, non-recursive acquisition with a unique
 * per-acquisition owner token carried in the returned flags.
 */
static uint64_t vfs_cpu_token(void)
{
    uint32_t eax = 0;
    uint32_t ebx = 0;
    uint32_t ecx = 0;
    uint32_t edx = 0;
    uint32_t max_leaf;
    uint64_t token = smp_current_cpu_token();
    uint64_t apic_id = 0;

    if (token != 0u) {
        return token;
    }
    __asm__ volatile("cpuid"
                     : "+a"(eax), "=b"(ebx), "=c"(ecx), "=d"(edx));
    max_leaf = eax;
    if (max_leaf >= 0x1Fu &&
        vfs_topology_apic_id(0x1Fu, &apic_id) != 0) {
        token = VFS_APIC_TOKEN_TAG | apic_id;
        return token;
    }
    if (max_leaf >= 0x0Bu &&
        vfs_topology_apic_id(0x0Bu, &apic_id) != 0) {
        token = VFS_APIC_TOKEN_TAG | apic_id;
        return token;
    }
    return 0u;
}

uint64_t vfs_lock_state(void)
{
    uint64_t token;
    uint64_t irq_flags;

    /*
     * Keep scheduling disabled while the recursive global VFS lock is
     * owned.  Hardware interrupts stay enabled during callback work, but
     * every lock-ownership transition runs with interrupts masked so an IRQ
     * cannot observe a half-released owner/depth pair or spin on our own
     * lock during unlock.
     */
    irq_flags = sched_irq_save();
    sched_preempt_disable();
    token = vfs_cpu_token();
    if (token != 0u) {
        if (__atomic_load_n(&vfs_state_lock_owner, __ATOMIC_ACQUIRE) == token &&
            __atomic_load_n(&vfs_state_lock_depth, __ATOMIC_ACQUIRE) != 0u) {
            __atomic_add_fetch(&vfs_state_lock_depth, 1u, __ATOMIC_RELAXED);
            sched_irq_restore(irq_flags);
            return token;
        }
        smp_spin_lock(&vfs_state_lock_word);
        __atomic_store_n(&vfs_state_lock_owner, token, __ATOMIC_RELEASE);
        __atomic_store_n(&vfs_state_lock_depth, 1u, __ATOMIC_RELEASE);
        sched_irq_restore(irq_flags);
        return token;
    }

    /*
     * Without an unambiguous CPU identity, recursive ownership cannot be
     * proven.  Fail closed on an already-held lock (including recursive
     * re-entry and contention) instead of spinning forever or aliasing a
     * shared sentinel.  Successful tokenless acquisitions use a unique
     * owner token returned through flags so only the acquirer can unlock.
     */
    if (__atomic_exchange_n(&vfs_state_lock_word.value, 1u,
                            __ATOMIC_ACQUIRE) != 0u) {
        sched_preempt_enable();
        sched_irq_restore(irq_flags);
        return VFS_LOCK_ACQUIRE_FAILED;
    }
    do {
        token = __atomic_add_fetch(&vfs_tokenless_serial, 1u,
                                   __ATOMIC_RELAXED) & 0xFFFFFFFFULL;
    } while (token == 0u);
    token = VFS_TOKENLESS_TOKEN_TAG | token;
    __atomic_store_n(&vfs_state_lock_owner, token, __ATOMIC_RELEASE);
    __atomic_store_n(&vfs_state_lock_depth, 1u, __ATOMIC_RELEASE);
    sched_irq_restore(irq_flags);
    return token;
}

int vfs_lock_held(void)
{
    uint64_t irq_flags = sched_irq_save();
    uint64_t token = vfs_cpu_token();
    int held = token != 0u &&
               __atomic_load_n(&vfs_state_lock_depth, __ATOMIC_ACQUIRE) != 0u &&
               __atomic_load_n(&vfs_state_lock_owner, __ATOMIC_ACQUIRE) ==
                   token;

    sched_irq_restore(irq_flags);
    return held;
}

void vfs_unlock_state(uint64_t flags)
{
    uint64_t token;
    uint64_t irq_flags;
    uint32_t depth;

    irq_flags = sched_irq_save();
    /*
     * Unlock requires the exact owner token returned by the matching
     * acquisition.  A zero/failed token, a tokenless caller sharing no
     * sentinel, or a different CPU's token can never release this lock.
     */
    if (flags == VFS_LOCK_ACQUIRE_FAILED || flags == VFS_LOCK_OWNER_NONE) {
        sched_irq_restore(irq_flags);
        return;
    }
    if ((flags & 0xFFFFFFFF00000000ULL) ==
        VFS_TOKENLESS_TOKEN_TAG) {
        token = flags;
    } else {
        token = vfs_cpu_token();
        if (token == 0u || token != flags) {
            sched_irq_restore(irq_flags);
            return;
        }
    }
    if (__atomic_load_n(&vfs_state_lock_owner, __ATOMIC_ACQUIRE) != token) {
        /* Unbalanced unlock from a non-owner must not corrupt lock state. */
        sched_irq_restore(irq_flags);
        return;
    }
    depth = __atomic_load_n(&vfs_state_lock_depth, __ATOMIC_ACQUIRE);
    if (depth == 0u) {
        sched_irq_restore(irq_flags);
        return;
    }
    depth--;
    if (depth != 0u) {
        __atomic_store_n(&vfs_state_lock_depth, depth, __ATOMIC_RELEASE);
        sched_irq_restore(irq_flags);
        sched_preempt_enable();
        return;
    }
    __atomic_store_n(&vfs_state_lock_depth, 0u, __ATOMIC_RELEASE);
    __atomic_store_n(&vfs_state_lock_owner, VFS_LOCK_OWNER_NONE,
                     __ATOMIC_RELEASE);
    smp_spin_unlock(&vfs_state_lock_word);
    sched_irq_restore(irq_flags);
    sched_preempt_enable();
}

static size_t copy_string(char *destination, size_t capacity,
                          const char *source)
{
    size_t index = 0;

    if (destination == 0 || capacity == 0) {
        return 0;
    }

    if (source != 0) {
        while (source[index] != '\0' && index + 1 < capacity) {
            destination[index] = source[index];
            ++index;
        }
    }

    destination[index] = '\0';
    return index;
}

/*
 * All user-facing string helpers are deliberately bounded.  A missing NUL
 * within the VFS maximum is treated as an invalid/overlong string rather
 * than walking off the end of the caller's buffer.
 */
static int bounded_string_length(const char *text, size_t maximum,
                                 size_t *out_length)
{
    size_t index;

    if (text == 0 || out_length == 0) {
        return -1;
    }
    for (index = 0; index < maximum; ++index) {
        if (text[index] == '\0') {
            *out_length = index;
            return 0;
        }
    }
    return -1;
}

size_t vfs_strlen(const char *text)
{
    size_t length = 0;

    if (bounded_string_length(text, VFS_PATH_MAX, &length) != 0) {
        return VFS_PATH_MAX;
    }
    return length;
}

int vfs_streq(const char *left, const char *right)
{
    size_t left_length;
    size_t right_length;
    size_t index;

    if (left == 0 || right == 0) {
        return 0;
    }
    if (bounded_string_length(left, VFS_PATH_MAX, &left_length) != 0 ||
        bounded_string_length(right, VFS_PATH_MAX, &right_length) != 0) {
        return 0;
    }
    if (left_length != right_length) {
        return 0;
    }
    for (index = 0; index < left_length; ++index) {
        if (left[index] != right[index]) {
            return 0;
        }
    }
    return 1;
}

/*
 * Canonical Unicode policy for every VFS name and path:
 *
 * Accepted names and paths are exact UTF-8 byte strings in Unicode
 * Normalization Form C (NFC).  Non-canonical input -- NFD decomposition
 * sequences, combining marks, singleton code points whose NFC form differs,
 * Hangul Jamo, controls/formats and other rejected code points -- is
 * rejected rather than silently normalized.  Because the reject table
 * enforces the NFC canonical policy at every entry point, byte-exact
 * comparison is canonical comparison for every accepted name.  There are no
 * NFC/NFD aliases: name validation, name comparison, path normalization and
 * mount-table matching all apply the same policy.
 *
 * Fixed-size node name fields are not guaranteed to be NUL-terminated when
 * corrupted.  Never let a comparison scan past the name array boundary.
 */
static int vfs_name_streq(const char *left, const char *right)
{
    size_t left_length;
    size_t right_length;
    size_t index;

    if (left == 0 || right == 0 ||
        bounded_string_length(left, VFS_NAME_MAX, &left_length) != 0 ||
        bounded_string_length(right, VFS_NAME_MAX, &right_length) != 0 ||
        left_length != right_length) {
        return 0;
    }
    if (path_bytes_valid(left, left_length) == 0 ||
        path_bytes_valid(right, right_length) == 0) {
        return 0;
    }
    for (index = 0; index < left_length; ++index) {
        if (left[index] != right[index]) {
            return 0;
        }
    }
    return 1;
}

static int utf8_continuation(unsigned char value)
{
    return value >= 0x80u && value <= 0xBFu;
}

static int unicode_control_rejected(uint32_t cp)
{
    uint32_t low = 0u;
    uint32_t high = (uint32_t)UNICODE_REJECT_RANGE_COUNT;

    while (low < high) {
        uint32_t mid = low + (high - low) / 2u;
        const struct unicode_reject_range *range = &unicode_reject_ranges[mid];

        if (cp < range->first) {
            high = mid;
        } else if (cp > range->last) {
            low = mid + 1u;
        } else {
            return 1;
        }
    }
    return 0;
}

/*
 * Validate UTF-8 encoding and enforce the generated canonical policy table
 * (see the policy comment above vfs_name_streq).  Both name_valid() and
 * normalize_path_internal() call this helper, so names and full paths share
 * one canonical rule set.
 */
static int path_bytes_valid(const char *text, size_t length)
{
    size_t index = 0;

    while (index < length) {
        unsigned char value = (unsigned char)text[index];
        uint32_t cp;
        size_t width;

        if (value < 0x80u) {
            if (unicode_control_rejected(value) != 0) {
                return 0;
            }
            ++index;
            continue;
        }
        if (value >= 0xC2u && value <= 0xDFu) {
            if (index + 1u >= length ||
                utf8_continuation((unsigned char)text[index + 1u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x1Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 1u] & 0x3Fu);
            width = 2u;
        } else if (value == 0xE0u) {
            unsigned char second;

            if (index + 2u >= length) {
                return 0;
            }
            second = (unsigned char)text[index + 1u];
            if (second < 0xA0u || second > 0xBFu ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x0Fu) << 12) |
                 ((uint32_t)(second & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 2u] & 0x3Fu);
            width = 3u;
        } else if ((value >= 0xE1u && value <= 0xECu) ||
                   (value >= 0xEEu && value <= 0xEFu)) {
            if (index + 2u >= length ||
                utf8_continuation((unsigned char)text[index + 1u]) == 0 ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x0Fu) << 12) |
                 ((uint32_t)((unsigned char)text[index + 1u] & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 2u] & 0x3Fu);
            width = 3u;
        } else if (value == 0xEDu) {
            unsigned char second;

            if (index + 2u >= length) {
                return 0;
            }
            second = (unsigned char)text[index + 1u];
            if (second < 0x80u || second > 0x9Fu ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x0Fu) << 12) |
                 ((uint32_t)(second & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 2u] & 0x3Fu);
            width = 3u;
        } else if (value == 0xF0u) {
            unsigned char second;

            if (index + 3u >= length) {
                return 0;
            }
            second = (unsigned char)text[index + 1u];
            if (second < 0x90u || second > 0xBFu ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0 ||
                utf8_continuation((unsigned char)text[index + 3u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x07u) << 18) |
                 ((uint32_t)(second & 0x3Fu) << 12) |
                 ((uint32_t)((unsigned char)text[index + 2u] & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 3u] & 0x3Fu);
            width = 4u;
        } else if (value >= 0xF1u && value <= 0xF3u) {
            if (index + 3u >= length ||
                utf8_continuation((unsigned char)text[index + 1u]) == 0 ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0 ||
                utf8_continuation((unsigned char)text[index + 3u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x07u) << 18) |
                 ((uint32_t)((unsigned char)text[index + 1u] & 0x3Fu) << 12) |
                 ((uint32_t)((unsigned char)text[index + 2u] & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 3u] & 0x3Fu);
            width = 4u;
        } else if (value == 0xF4u) {
            unsigned char second;

            if (index + 3u >= length) {
                return 0;
            }
            second = (unsigned char)text[index + 1u];
            if (second < 0x80u || second > 0x8Fu ||
                utf8_continuation((unsigned char)text[index + 2u]) == 0 ||
                utf8_continuation((unsigned char)text[index + 3u]) == 0) {
                return 0;
            }
            cp = ((uint32_t)(value & 0x07u) << 18) |
                 ((uint32_t)(second & 0x3Fu) << 12) |
                 ((uint32_t)((unsigned char)text[index + 2u] & 0x3Fu) << 6) |
                 (uint32_t)((unsigned char)text[index + 3u] & 0x3Fu);
            width = 4u;
        } else {
            return 0;
        }
        if (unicode_control_rejected(cp) != 0) {
            return 0;
        }
        index += width;
    }

    return 1;
}

static int name_valid(const char *name)
{
    size_t length;
    size_t index;

    if (bounded_string_length(name, VFS_NAME_MAX, &length) != 0) {
        return 0;
    }
    if (length == 0) {
        return 0;
    }
    if (vfs_streq(name, ".") || vfs_streq(name, "..")) {
        return 0;
    }
    if (path_bytes_valid(name, length) == 0) {
        return 0;
    }
    for (index = 0; index < length; ++index) {
        unsigned char value = (unsigned char)name[index];

        if (value == '/') {
            return 0;
        }
    }

    return 1;
}

int vfs_name_valid(const char *name)
{
    return name_valid(name);
}

static int starts_with(const char *text, const char *prefix)
{
    size_t text_length;
    size_t prefix_length;
    size_t index;

    if (bounded_string_length(text, VFS_PATH_MAX, &text_length) != 0 ||
        bounded_string_length(prefix, VFS_PATH_MAX, &prefix_length) != 0 ||
        prefix_length > text_length) {
        return 0;
    }
    for (index = 0; index < prefix_length; ++index) {
        if (text[index] != prefix[index]) {
            return 0;
        }
    }
    return 1;
}

/*
 * Returns 1 when the segment prefix names a mount boundary, 0 when it does
 * not, and -1 when the mount table cannot be inspected safely.  Callers must
 * hold the recursive VFS lock; a lock-free read fails closed.
 */
static int equals_mount_boundary(struct vfs *vfs,
                                 const char segments[VFS_MAX_SEGMENTS][VFS_NAME_MAX],
                                 int count)
{
    char candidate[VFS_PATH_MAX];
    size_t output = 0;

    if (vfs == 0 || count <= 0) {
        return 0;
    }
    if (vfs_lock_held() == 0) {
        return -1;
    }

    for (int index = 0; index < count; ++index) {
        size_t part_length = vfs_strlen(segments[index]);

        if (output + 1u + part_length >= sizeof(candidate)) {
            /* Overflow must fail closed, never disable mount-boundary checks. */
            return -1;
        }
        candidate[output++] = '/';
        memcpy(candidate + output, segments[index], part_length);
        output += part_length;
    }
    candidate[output] = '\0';

    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        if (vfs->mounts[index].used != 0 &&
            vfs_streq(vfs->mounts[index].path, candidate)) {
            return 1;
        }
    }
    return 0;
}

static int normalize_path_internal(const char *path, size_t length, char *out,
                                   struct vfs *vfs, int reject_escape)
{
    char segments[VFS_MAX_SEGMENTS][VFS_NAME_MAX];
    int count = 0;
    size_t input = 0;
    size_t output = 0;

    if (out == 0 || path == 0 || length == 0 ||
        length >= VFS_PATH_MAX) {
        return -1;
    }
    if (vfs != 0 && vfs_lock_held() == 0) {
        return -1;
    }
    for (size_t index = 0; index < length; ++index) {
        if (path[index] == '\0') {
            return -1;
        }
    }
    if (path_bytes_valid(path, length) == 0) {
        return -1;
    }

    while (input < length) {
        size_t start;
        size_t part_length;

        while (input < length && path[input] == '/') {
            ++input;
        }
        if (input >= length) {
            break;
        }

        start = input;
        while (input < length && path[input] != '/') {
            ++input;
        }
        part_length = input - start;

        if (part_length == 1 && path[start] == '.') {
            continue;
        }
        if (part_length == 2 && path[start] == '.' &&
            path[start + 1] == '.') {
            if (count == 0) {
                if (reject_escape != 0) {
                    return -1;
                }
                continue;
            }
            if (vfs != 0 &&
                equals_mount_boundary(vfs, segments, count) != 0) {
                return -1;
            }
            --count;
            continue;
        }

        if (part_length >= VFS_NAME_MAX) {
            return -1;
        }
        if (count >= VFS_MAX_SEGMENTS) {
            return -1;
        }
        memcpy(segments[count], path + start, part_length);
        segments[count][part_length] = '\0';
        ++count;
    }

    if (count == 0) {
        out[0] = '/';
        out[1] = '\0';
        return 0;
    }

    if (length <= VFS_PATH_MAX) {
        for (int index = 0; index < count; ++index) {
            size_t part_length = vfs_strlen(segments[index]);

            if (output + 1u + part_length >= VFS_PATH_MAX) {
                return -1;
            }
            out[output++] = '/';
            memcpy(out + output, segments[index], part_length);
            output += part_length;
        }
    }
    out[output] = '\0';

    return 0;
}

int vfs_normalize_path_vfs(struct vfs *vfs, const char *path, char *out)
{
    size_t length;
    VFS_LOCK_GUARD();

    if (bounded_string_length(path, VFS_PATH_MAX, &length) != 0) {
        return -1;
    }
    return normalize_path_internal(path, length, out, vfs, 1);
}

int vfs_normalize_path(const char *path, char *out)
{
    return vfs_normalize_path_vfs(0, path, out);
}

/*
 * NUL-bounded normalization for callers that only have a bounded prefix.
 * Scans at most `maximum` bytes (capped at VFS_PATH_MAX) and rejects input
 * without a NUL terminator inside that window.
 */
int vfs_normalize_path_bounded(const char *path, size_t maximum, char *out)
{
    size_t length;
    size_t limit;
    VFS_LOCK_GUARD();

    if (path == 0 || out == 0 || maximum == 0u) {
        return -1;
    }
    limit = maximum > VFS_PATH_MAX ? VFS_PATH_MAX : maximum;
    if (bounded_string_length(path, limit, &length) != 0) {
        return -1;
    }
    return normalize_path_internal(path, length, out, 0, 1);
}

int vfs_normalize_path_len(const char *path, size_t length, char *out)
{
    VFS_LOCK_GUARD();

    if (path == 0 || out == 0 || length == 0u ||
        length >= VFS_PATH_MAX) {
        return -1;
    }
    return normalize_path_internal(path, length, out, 0, 1);
}

static int normalize_vfs_path(struct vfs *vfs, const char *path, char *out)
{
    return vfs_normalize_path_vfs(vfs, path, out);
}

int vfs_path_split_vfs(struct vfs *vfs, const char *path, char *parent,
                       char *name)
{
    char normalized[VFS_PATH_MAX];
    size_t length;
    size_t split;

    if (parent == 0 || name == 0 ||
        vfs_normalize_path_vfs(vfs, path, normalized) != 0) {
        return -1;
    }
    /* vfs_normalize_path_vfs() rejects mount-boundary escapes. */

    length = vfs_strlen(normalized);
    if (length == 0 || vfs_streq(normalized, "/")) {
        return -1;
    }

    split = length;
    while (split > 0 && normalized[split - 1] != '/') {
        --split;
    }

    if (name_valid(normalized + split) == 0) {
        return -1;
    }
    copy_string(name, VFS_NAME_MAX, normalized + split);

    if (split == 1) {
        copy_string(parent, VFS_PATH_MAX, "/");
    } else {
        size_t parent_length = split - 1;

        if (parent_length >= VFS_PATH_MAX) {
            return -1;
        }
        memcpy(parent, normalized, parent_length);
        parent[parent_length] = '\0';
    }

    return 0;
}

int vfs_path_split(const char *path, char *parent, char *name)
{
    return vfs_path_split_vfs(0, path, parent, name);
}

static struct vfs_node *vfs_node_create_internal(const char *name,
                                                 enum vfs_node_type type,
                                                 uint32_t mode,
                                                 int allow_root_name)
{
    struct vfs_node *node;

    if (allow_root_name != 0) {
        size_t root_length;

        if (name == 0 ||
            bounded_string_length(name, VFS_NAME_MAX, &root_length) != 0 ||
            root_length != 1u || name[0] != '/') {
            return 0;
        }
    } else if (name_valid(name) == 0) {
        return 0;
    }
    if (type != VFS_NODE_DIR && type != VFS_NODE_FILE &&
        type != VFS_NODE_DEV) {
        return 0;
    }
    /*
     * Mode validation rejects setuid/setgid/sticky and any other bits
     * outside the owner/group/other permission triplet.  Permission checks
     * below intentionally enforce only the owner triplet (0400/0200/0100)
     * under RBOS's single-user credential model.
     */
    if (mode > 0777u) {
        return 0;
    }

    node = (struct vfs_node *)kzalloc(sizeof(*node));
    if (node == 0) {
        return 0;
    }

    copy_string(node->name, VFS_NAME_MAX, name);
    node->type = type;
    node->mode = mode;
    node->refs = 1;
    node->root_node = allow_root_name != 0 ? 1u : 0u;

    return node;
}

struct vfs_node *vfs_node_create(const char *name, enum vfs_node_type type,
                                 uint32_t mode)
{
    return vfs_node_create_internal(name, type, mode, 0);
}

struct vfs_node *vfs_node_create_root(const char *name,
                                      enum vfs_node_type type,
                                      uint32_t mode)
{
    return vfs_node_create_internal(name, type, mode, 1);
}

int vfs_node_retain(struct vfs_node *node)
{
    uint64_t lock_flags;
    int result = 0;

    if (node == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 ||
        node->refs == 0u || node->refs >= ~(uint32_t)0) {
        result = -1;
    } else {
        node->refs++;
        vfs_link_changed(node);
    }
    vfs_unlock_state(lock_flags);
    return result;
}

static int vfs_sibling_pointer_valid(struct vfs_node *node)
{
    return node != 0 &&
           heap_pointer_valid(node, sizeof(*node)) != 0;
}

static void vfs_break_sibling_cycle(struct vfs_node *head)
{
    struct vfs_node *slow = head;
    struct vfs_node *fast = head;
    uint32_t steps = 0;

    if (head == 0 ||
        heap_pointer_valid(head, sizeof(*head)) == 0) {
        return;
    }
    while (steps <= VFS_MAX_DIR_ENTRIES * 2u) {
        struct vfs_node *next1 = fast->next_sibling;
        struct vfs_node *next2;

        if (next1 == 0 ||
            vfs_sibling_pointer_valid(next1) == 0) {
            return;
        }
        next2 = next1->next_sibling;
        if (next2 == 0 ||
            vfs_sibling_pointer_valid(next2) == 0) {
            return;
        }
        slow = slow->next_sibling;
        fast = next2;
        if (slow == fast) {
            struct vfs_node *entry = head;
            struct vfs_node *previous;
            uint32_t cycle_guard = 0;

            while (entry != fast && cycle_guard < VFS_MAX_DIR_ENTRIES &&
                   vfs_sibling_pointer_valid(entry) != 0) {
                entry = entry->next_sibling;
                cycle_guard++;
            }
            if (entry != fast) {
                return;
            }
            previous = entry;
            cycle_guard = 0;
            while (previous->next_sibling != entry &&
                   cycle_guard < VFS_MAX_DIR_ENTRIES &&
                   vfs_sibling_pointer_valid(previous->next_sibling) != 0) {
                previous = previous->next_sibling;
                cycle_guard++;
            }
            if (previous->next_sibling == entry) {
                previous->next_sibling = 0;
                vfs_link_changed(previous);
            }
            return;
        }
        steps++;
    }
}

static int vfs_node_is_ancestor(struct vfs_node *node,
                                struct vfs_node *candidate)
{
    uint32_t steps = 0;

    while (node != 0 && steps <= VFS_RELEASE_WORK_LIMIT) {
        if (node == candidate) {
            return 1;
        }
        if (vfs_node_pointer_valid(node) == 0) {
            return 0;
        }
        node = node->parent;
        steps++;
    }
    return 0;
}

static void vfs_link_changed(struct vfs_node *node)
{
    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->ops == 0 || node->ops->link_changed == 0) {
        return;
    }
    node->ops->link_changed(node);
}

static void vfs_node_finalize_locked(struct vfs_node *node)
{
    if (node->ops != 0 && node->ops->release != 0) {
        node->ops->release(node);
        /*
         * A filesystem release callback may revive the node (for example,
         * tmpfs keeps a mount root alive while orphaned open descriptors
         * still reference the detached state).  VFS has already detached
         * the tree links before this callback, so preserve the node payload
         * in a quarantined state instead of freeing it underneath a callback
         * that installed a fresh reference, and refresh authenticated state.
         */
        if (node->refs != 0u) {
            node->fail_closed = 1u;
            vfs_link_changed(node);
            return;
        }
    }
    if (node->data != 0) {
        vfs_scrub_free(node->data, node->capacity);
        node->data = 0;
        node->capacity = 0;
    }
    node->size = 0;
    kfree(node);
}

/*
 * Validate one sibling list without mutating it.  Floyd cycle detection
 * bounds malformed chains, while the second pass counts distinct siblings
 * and enforces that every link points back to its owning parent.
 */
static int vfs_release_validate_siblings(struct vfs_node *parent,
                                         struct vfs_node *head,
                                         uint64_t budget,
                                         uint64_t *count_out)
{
    struct vfs_node *slow;
    struct vfs_node *fast;
    struct vfs_node *cursor;
    uint64_t steps = 0;
    uint64_t count = 0;

    if (parent == 0 || count_out == 0) {
        return -1;
    }
    *count_out = 0;
    if (head == 0) {
        return 0;
    }
    if (vfs_node_pointer_valid(head) == 0 ||
        head->parent != parent) {
        return -1;
    }
    slow = head;
    fast = head;
    while (fast != 0) {
        if (vfs_node_pointer_valid(fast) == 0 ||
            fast->parent != parent) {
            return -1;
        }
        fast = fast->next_sibling;
        if (fast == 0) {
            break;
        }
        if (vfs_node_pointer_valid(fast) == 0 ||
            fast->parent != parent) {
            return -1;
        }
        fast = fast->next_sibling;
        if (vfs_node_pointer_valid(slow) == 0) {
            return -1;
        }
        slow = slow->next_sibling;
        if (slow != 0 && slow == fast) {
            return -1;
        }
        steps++;
        if (steps > budget) {
            return -1;
        }
    }
    cursor = head;
    while (cursor != 0) {
        if (vfs_node_pointer_valid(cursor) == 0 ||
            cursor->parent != parent) {
            return -1;
        }
        count++;
        if (count > budget || count > 0xFFFFFFFFULL) {
            return -1;
        }
        cursor = cursor->next_sibling;
    }
    *count_out = count;
    return 0;
}

/*
 * Preflight the entire subtree before any refcount or link is mutated.
 * Traversal uses the parent/sibling links iteratively (no recursion and no
 * fixed depth stack), validates every sibling chain and bounds total work.
 * A cyclic, forged or oversized graph fails closed before teardown begins.
 */
static int vfs_release_preflight(struct vfs_node *root, uint64_t *work_out)
{
    struct vfs_node *current;
    uint64_t work = 0;
    uint64_t siblings = 0;
    uint64_t unwind = 0;

    if (vfs_node_pointer_valid(root) == 0 || work_out == 0) {
        return -1;
    }
    current = root;
    for (;;) {
        if (vfs_node_pointer_valid(current) == 0 ||
            work > VFS_RELEASE_WORK_LIMIT - 3u) {
            return -1;
        }
        work += 3u;
        if (current->first_child != 0 &&
            vfs_release_validate_siblings(
                current, current->first_child,
                VFS_RELEASE_WORK_LIMIT, &siblings) != 0) {
            return -1;
        }
        if (current->first_child != 0) {
            current = current->first_child;
            continue;
        }
        for (;;) {
            struct vfs_node *parent;
            struct vfs_node *sibling;

            if (unwind >= VFS_RELEASE_WORK_LIMIT) {
                return -1;
            }
            unwind++;
            if (current == root) {
                *work_out = work;
                return 0;
            }
            parent = current->parent;
            if (vfs_node_pointer_valid(parent) == 0) {
                return -1;
            }
            sibling = current->next_sibling;
            if (sibling != 0) {
                if (vfs_node_pointer_valid(sibling) == 0 ||
                    sibling->parent != parent) {
                    return -1;
                }
                current = sibling;
                break;
            }
            current = parent;
        }
    }
}

/*
 * Quarantine a reachable graph that cannot be torn down safely.  A per-node
 * traversal stamp makes the bounded walk cycle- and revisit-safe even for
 * forged sibling cycles, child-ancestor edges or shared subtrees.  Every
 * visited node gets refs != 0 and fail_closed set; malformed edges are
 * severed as they are discovered.  If the work budget is exhausted before a
 * complete walk, the root's child edge is severed after poisoning the direct
 * child so unvisited nodes are not left reachable through the root.
 */
static volatile uint64_t vfs_quarantine_epoch;

static uint64_t vfs_quarantine_next_epoch(void)
{
    uint64_t epoch = __atomic_add_fetch(&vfs_quarantine_epoch, 1u,
                                        __ATOMIC_RELAXED);

    if (epoch == 0u) {
        epoch = __atomic_add_fetch(&vfs_quarantine_epoch, 1u,
                                   __ATOMIC_RELAXED);
    }
    return epoch;
}

static void vfs_quarantine_mark(struct vfs_node *node, uint64_t epoch)
{
    node->quarantine_stamp = epoch;
    if (node->refs == 0u) {
        node->refs = 1u;
    }
    node->fail_closed = 1u;
    vfs_link_changed(node);
}

/*
 * Quarantine a reachable graph that cannot be torn down safely.  Two
 * distinct per-walk stamps mark active/visited and completed nodes, so an
 * iterative traversal can return to an ancestor without mistaking a
 * legitimate tree edge for a cycle.  Any edge pointing at a node already
 * visited in this walk is a cycle or shared subtree and is severed as it is
 * discovered.  Every visited node gets refs != 0 and fail_closed set.
 *
 * If the work budget is exhausted before the complete walk, the root's
 * child edge is severed after poisoning the direct child so no unvisited
 * node remains reachable from the root.
 */
static void vfs_quarantine_reachable(struct vfs_node *root)
{
    struct vfs_node *current;
    uint64_t enter_epoch;
    uint64_t done_epoch;
    uint64_t steps;
    int completed = 0;
    int finish_current = 0;

    if (vfs_node_pointer_valid(root) == 0) {
        return;
    }
    enter_epoch = vfs_quarantine_next_epoch();
    done_epoch = vfs_quarantine_next_epoch();
    if (done_epoch == enter_epoch) {
        done_epoch = vfs_quarantine_next_epoch();
    }

    current = root;
    steps = 1u;
    vfs_quarantine_mark(root, enter_epoch);

    for (;;) {
        if (finish_current == 0) {
            struct vfs_node *child = current->first_child;

            if (child != 0) {
                if (vfs_node_pointer_valid(child) == 0 ||
                    child == current ||
                    child->quarantine_stamp == enter_epoch ||
                    child->quarantine_stamp == done_epoch) {
                    current->first_child = 0;
                    vfs_link_changed(current);
                    child = 0;
                }
                if (child != 0) {
                    if (steps >= VFS_RELEASE_WORK_LIMIT) {
                        break;
                    }
                    steps++;
                    if (child->parent != current) {
                        child->parent = current;
                        vfs_link_changed(child);
                    }
                    vfs_quarantine_mark(child, enter_epoch);
                    current = child;
                    continue;
                }
            }
        }
        finish_current = 0;
        current->quarantine_stamp = done_epoch;
        if (current == root) {
            completed = 1;
            break;
        }
        {
            struct vfs_node *sibling = current->next_sibling;
            struct vfs_node *parent;

            if (sibling != 0 &&
                (vfs_node_pointer_valid(sibling) == 0 ||
                 sibling == current ||
                 sibling->quarantine_stamp == enter_epoch ||
                 sibling->quarantine_stamp == done_epoch)) {
                current->next_sibling = 0;
                vfs_link_changed(current);
                sibling = 0;
            }
            if (sibling != 0) {
                if (steps >= VFS_RELEASE_WORK_LIMIT) {
                    break;
                }
                parent = current->parent;
                if (vfs_node_pointer_valid(parent) == 0 ||
                    parent == sibling ||
                    parent->quarantine_stamp != enter_epoch) {
                    current->next_sibling = 0;
                    vfs_link_changed(current);
                    break;
                }
                steps++;
                if (sibling->parent != parent) {
                    sibling->parent = parent;
                    vfs_link_changed(sibling);
                }
                vfs_quarantine_mark(sibling, enter_epoch);
                current = sibling;
                continue;
            }
            parent = current->parent;
            if (vfs_node_pointer_valid(parent) == 0 ||
                parent->quarantine_stamp != enter_epoch) {
                current->parent = 0;
                vfs_link_changed(current);
                break;
            }
            current = parent;
            finish_current = 1;
            continue;
        }
    }
    if (completed == 0) {
        struct vfs_node *child = root->first_child;

        if (child != 0 && vfs_node_pointer_valid(child) != 0) {
            if (child->quarantine_stamp != enter_epoch &&
                child->quarantine_stamp != done_epoch) {
                vfs_quarantine_mark(child, enter_epoch);
            } else if (child->refs == 0u) {
                child->refs = 1u;
                child->fail_closed = 1u;
                vfs_link_changed(child);
            }
            if (child->parent == root) {
                child->parent = 0;
                vfs_link_changed(child);
            }
        }
        root->first_child = 0;
        vfs_quarantine_mark(root, enter_epoch);
    } else {
        root->quarantine_stamp = done_epoch;
    }
}

/*
 * Last-resort invariant repair if a release callback dynamically expanded
 * the graph past the preflighted budget.  Re-arm the active ancestor chain
 * and quarantine it so no live node remains at refs == 0 and every detached
 * edge is restored before the reachable graph is poisoned below.
 */
static void vfs_release_quarantine_chain(struct vfs_node *current,
                                         struct vfs_node *root)
{
    struct vfs_node *node = current;
    struct vfs_node *child = 0;
    uint64_t guard = 0;

    while (node != 0 && guard <= VFS_RELEASE_WORK_LIMIT) {
        struct vfs_node *parent;

        if (vfs_node_pointer_valid(node) == 0) {
            break;
        }
        if (child != 0) {
            child->next_sibling = node->first_child;
            node->first_child = child;
            vfs_link_changed(child);
        }
        if (node->refs == 0u) {
            node->refs = 1u;
        }
        node->fail_closed = 1u;
        vfs_link_changed(node);
        if (node == root) {
            break;
        }
        child = node;
        parent = node->parent;
        node = parent;
        guard++;
    }
}

/*
 * Bounded iterative subtree teardown.  The preflight guarantees that the
 * entire static graph fits within the work and depth limits before any
 * refcount or link is mutated.  Pathological graphs therefore fail closed
 * with refs preserved and fail_closed set instead of stranding refs == 0.
 */
void vfs_node_release(struct vfs_node *node)
{
    struct vfs_node *current;
    uint64_t lock_flags;
    uint64_t planned_work = 0;
    uint32_t work = 0;

    if (vfs_node_pointer_valid(node) == 0) {
        return;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->refs == 0) {
        vfs_unlock_state(lock_flags);
        return;
    }
    if (node->refs == 1u && node->first_child != 0) {
        /*
         * Repair a malformed sibling cycle in the root child list before
         * preflight so an otherwise well-formed subtree can still be torn
         * down completely instead of being quarantined with live nodes.
         */
        vfs_break_sibling_cycle(node->first_child);
    }
    if (node->refs == 1u &&
        vfs_release_preflight(node, &planned_work) != 0) {
        /*
         * Quarantine without consuming the final reference: the node and
         * its reachable subtree remain allocated with refs != 0, poisoned
         * and unreachable through normal VFS operations.
         */
        vfs_quarantine_reachable(node);
        vfs_unlock_state(lock_flags);
        return;
    }
    (void)planned_work;

    node->refs--;
    vfs_link_changed(node);
    if (node->refs != 0) {
        vfs_unlock_state(lock_flags);
        return;
    }

    current = node;
    for (;;) {
        struct vfs_node *child;
        struct vfs_node *parent;
        int is_root;

        if (work >= VFS_RELEASE_WORK_LIMIT) {
            vfs_release_quarantine_chain(current, node);
            vfs_quarantine_reachable(node);
            vfs_unlock_state(lock_flags);
            return;
        }
        work++;

        child = current->first_child;
        if (child != 0) {
            vfs_break_sibling_cycle(child);
            child = current->first_child;
        }
        if (child == 0) {
            parent = current->parent;
            is_root = current == node;
            if (is_root != 0) {
                current->first_child = 0;
            } else {
                current->parent = 0;
            }
            vfs_link_changed(current);
            vfs_node_finalize_locked(current);
            if (is_root != 0) {
                break;
            }
            current = parent;
            continue;
        }
        if (vfs_node_pointer_valid(child) == 0 || child == current ||
            vfs_node_is_ancestor(current, child) != 0) {
            current->first_child = 0;
            vfs_link_changed(current);
            continue;
        }

        current->first_child = child->next_sibling;
        child->next_sibling = 0;
        vfs_link_changed(current);
        vfs_link_changed(child);
        if (child->refs == 0) {
            child->parent = current;
            vfs_link_changed(child);
            current = child;
            continue;
        }
        child->refs--;
        if (child->refs == 0) {
            child->parent = current;
            vfs_link_changed(child);
            current = child;
            continue;
        }
        child->parent = 0;
        vfs_link_changed(child);
    }
    vfs_unlock_state(lock_flags);
}

static int vfs_is_fail_closed(const struct vfs *vfs)
{
    return vfs != 0 && vfs->fail_closed != 0u;
}

static void vfs_mark_fail_closed(struct vfs *vfs, struct vfs_node *node)
{
    struct vfs_node *cursor = node;
    uint32_t guard = 0;

    while (cursor != 0 && guard < VFS_MAX_SEGMENTS) {
        if (vfs_node_pointer_valid(cursor) == 0) {
            break;
        }
        cursor->fail_closed = 1u;
        /*
         * Keep authenticated registry metadata in sync with VFS poisoning;
         * otherwise a legitimate fail-closed transition would itself look
         * like tag tampering to the filesystem callback.
         */
        vfs_link_changed(cursor);
        cursor = cursor->parent;
        guard++;
    }
    if (vfs != 0) {
        vfs->fail_closed = 1u;
    }
}

/*
 * A sibling chain is only safe to traverse when every link is owned by the
 * directory being inspected.  On a forged/cross-parent link, sever the
 * offending edge and poison both endpoints so subsequent traversal fails
 * closed instead of exposing another tree's node.
 */
static void vfs_sibling_parent_mismatch(struct vfs_node *parent,
                                        struct vfs_node *previous,
                                        struct vfs_node *cursor)
{
    if (previous != 0 && vfs_node_pointer_valid(previous) != 0) {
        previous->next_sibling = 0;
        vfs_link_changed(previous);
    } else if (parent != 0 && vfs_node_pointer_valid(parent) != 0) {
        parent->first_child = 0;
        vfs_link_changed(parent);
    }
    if (parent != 0 && vfs_node_pointer_valid(parent) != 0 &&
        parent->fail_closed == 0u) {
        parent->fail_closed = 1u;
        vfs_link_changed(parent);
    }
    if (cursor != 0 && vfs_node_pointer_valid(cursor) != 0 &&
        cursor->fail_closed == 0u) {
        cursor->fail_closed = 1u;
        vfs_link_changed(cursor);
    }
}

static struct vfs_node *vfs_node_find_child_locked(struct vfs_node *parent,
                                                    const char *name)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    size_t name_length;

    if (vfs_node_pointer_valid(parent) == 0 ||
        parent->fail_closed != 0u ||
        parent->type != VFS_NODE_DIR || name == 0 ||
        bounded_string_length(name, VFS_NAME_MAX, &name_length) != 0 ||
        name_length == 0) {
        return 0;
    }
    cursor = parent->first_child;
    {
        struct vfs_node *match = 0;
        uint32_t guard = 0;

        /*
         * Validate the complete sibling chain within the directory bound
         * before returning a match.  A cyclic, truncated or forged-parent
         * chain must not be treated as a healthy lookup just because the
         * requested name happened to appear before the corruption.
         */
        while (cursor != 0) {
            if (guard >= VFS_MAX_DIR_ENTRIES ||
                heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->fail_closed != 0u) {
                return 0;
            }
            if (cursor->parent != parent) {
                vfs_sibling_parent_mismatch(parent, previous, cursor);
                return 0;
            }
            if (match == 0 && vfs_name_streq(cursor->name, name)) {
                match = cursor;
            }
            previous = cursor;
            cursor = cursor->next_sibling;
            guard++;
        }
        return match;
    }
}

int vfs_node_add_child(struct vfs_node *parent, struct vfs_node *child)
{
    struct vfs_node *cursor;
    uint32_t children = 0;
    uint32_t depth;
    uint64_t lock_flags;

    if (vfs_node_pointer_valid(parent) == 0 ||
        vfs_node_pointer_valid(child) == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(parent) == 0 ||
        vfs_node_pointer_valid(child) == 0 || parent == child ||
        parent->fail_closed != 0u || child->fail_closed != 0u ||
        parent->type != VFS_NODE_DIR ||
        (child->type != VFS_NODE_DIR && child->type != VFS_NODE_FILE &&
         child->type != VFS_NODE_DEV) ||
        name_valid(child->name) == 0) {
        vfs_unlock_state(lock_flags);
        return -1;
    }

    /*
     * Reject reparenting and ancestor/descendant cycles before touching
     * quota accounting or sibling links.  A node with a parent is already
     * owned by that directory; re-attaching it would alias the tree.
     */
    if (child->parent != 0 || child->next_sibling != 0 ||
        child->fs_quota_counted != 0u || child->fs_registered != 0u ||
        (parent->ops != 0
             ? child->ops != parent->ops
             : (child->ops != 0 && child->ops->reserve_node != 0)) ||
        (child->fs_data != 0 && child->fs_data != parent->fs_data) ||
        (child->type == VFS_NODE_DEV &&
         (child->size != 0 || child->fs_accounted_size != 0 ||
          (parent->ops != 0 && parent->ops->reserve_node != 0 &&
           child->private != 0)))) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    cursor = parent;
    for (depth = 0; cursor != 0; ++depth) {
        if (vfs_node_pointer_valid(cursor) == 0 ||
            cursor == child || depth >= VFS_MAX_DEPTH) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        cursor = cursor->parent;
    }

    cursor = parent->first_child;
    {
        struct vfs_node *tail = 0;

        while (cursor != 0) {
            size_t cursor_name_length;

            if (children >= VFS_MAX_DIR_ENTRIES ||
                heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                vfs_unlock_state(lock_flags);
                return -1;
            }
            if (cursor->parent != parent) {
                vfs_sibling_parent_mismatch(parent, tail, cursor);
                vfs_unlock_state(lock_flags);
                return -1;
            }
            if (bounded_string_length(cursor->name, VFS_NAME_MAX,
                                      &cursor_name_length) != 0 ||
                vfs_name_streq(cursor->name, child->name)) {
                vfs_unlock_state(lock_flags);
                return -1;
            }
            tail = cursor;
            cursor = cursor->next_sibling;
            ++children;
        }
        if (children >= VFS_MAX_DIR_ENTRIES) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        if (parent->ops != 0 && parent->ops->reserve_node != 0) {
            if (parent->ops->reserve_node(parent, child) != 0) {
                vfs_unlock_state(lock_flags);
                return -1;
            }
            child->fs_quota_counted = 1u;
        }

        /*
         * Run the filesystem retain callback while still detached so a
         * rejected node can roll back without leaving a reachable link or
         * leaked inode quota behind.
         */
        if (child->ops != 0 && child->ops->retain != 0 &&
            child->fs_data != 0) {
            if (child->ops->retain(child) != 0) {
                if (child->fs_quota_counted != 0u) {
                    child->fs_quota_counted = 0u;
                    if (parent->ops != 0 &&
                        parent->ops->unreserve_node != 0) {
                        parent->ops->unreserve_node(parent, child);
                    }
                }
                vfs_unlock_state(lock_flags);
                return -1;
            }
        }

        /*
         * The complete sibling chain was validated, quota reserved and
         * filesystem retention succeeded before linking, so attachment is
         * atomic with respect to every failure path.
         */
        child->parent = parent;
        child->next_sibling = 0;
        if (tail == 0) {
            parent->first_child = child;
        } else {
            tail->next_sibling = child;
        }
        vfs_link_changed(parent);
        vfs_link_changed(child);
        if (tail != 0) {
            vfs_link_changed(tail);
        }
    }
    vfs_unlock_state(lock_flags);
    return 0;
}

struct vfs_node *vfs_node_find_child(struct vfs_node *parent,
                                     const char *name)
{
    struct vfs_node *result;
    uint64_t lock_flags;

    if (vfs_node_pointer_valid(parent) == 0 || name == 0) {
        return 0;
    }

    lock_flags = vfs_lock_state();
    result = vfs_node_find_child_locked(parent, name);
    if (result != 0 && vfs_node_retain(result) != 0) {
        result = 0;
    }
    vfs_unlock_state(lock_flags);
    return result;
}

static struct vfs_node *vfs_node_lookup_locked(struct vfs *vfs,
                                               struct vfs_node *root,
                                               const char *path)
{
    char normalized[VFS_PATH_MAX];
    char segment[VFS_NAME_MAX];
    struct vfs_node *current = root;
    size_t path_length = 0;
    size_t index = 0;

    if (vfs_node_pointer_valid(root) == 0 ||
        root->fail_closed != 0u ||
        bounded_string_length(path, VFS_PATH_MAX, &path_length) != 0 ||
        normalize_path_internal(path, path_length, normalized, vfs, 1) !=
            0) {
        return 0;
    }
    if (vfs_streq(normalized, "/")) {
        return root;
    }

    while (normalized[index] != '\0') {
        size_t start;
        size_t length;

        while (normalized[index] == '/') {
            ++index;
        }
        if (normalized[index] == '\0') {
            break;
        }

        start = index;
        while (normalized[index] != '\0' && normalized[index] != '/') {
            ++index;
        }
        length = index - start;
        if (length >= VFS_NAME_MAX) {
            return 0;
        }
        if (vfs_node_pointer_valid(current) == 0 ||
            current->fail_closed != 0u ||
            current->type != VFS_NODE_DIR ||
            mode_executable(current->mode) == 0) {
            return 0;
        }

        memcpy(segment, normalized + start, length);
        segment[length] = '\0';

        {
            struct vfs_node *directory = current;

            current = vfs_node_find_child_locked(directory, segment);
            if (current == 0 && directory->type == VFS_NODE_DIR &&
                directory->ops != 0 && directory->ops->lookup != 0) {
                if (directory->ops->lookup(directory, segment) == 0) {
                    current = vfs_node_find_child_locked(directory,
                                                         segment);
                }
            }
        }
        if (current == 0) {
            return 0;
        }
    }

    if (vfs_node_pointer_valid(current) == 0 ||
        current->fail_closed != 0u) {
        return 0;
    }
    return current;
}

struct vfs_node *vfs_node_lookup(struct vfs_node *root, const char *path)
{
    struct vfs_node *result;
    uint64_t lock_flags;

    if (vfs_node_pointer_valid(root) == 0 || path == 0) {
        return 0;
    }
    lock_flags = vfs_lock_state();
    result = vfs_node_lookup_locked(0, root, path);
    if (result != 0 && vfs_node_retain(result) != 0) {
        result = 0;
    }
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_set_data_unchecked(struct vfs_node *node,
                                       const void *data, uint32_t length)
{
    uint8_t *buffer = 0;
    uint64_t lock_flags;

    if (node == 0 || length > VFS_MAX_FILE_BYTES) {
        return -1;
    }
    if (length > 0u && data == 0) {
        return -1;
    }

    /*
     * Take the VFS lock before reading the caller's source bytes so a
     * source alias into node->data (or another live node being mutated or
     * freed) is snapshotted while ownership is held, never copied before
     * locking.
     */
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (length > 0u) {
        buffer = (uint8_t *)kmalloc(length);
        if (buffer == 0) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        memcpy(buffer, data, length);
    }
    if (node->data != 0) {
        vfs_scrub_free(node->data, node->capacity);
    }
    node->data = buffer;
    node->capacity = length;
    node->size = length;
    vfs_link_changed(node);
    vfs_unlock_state(lock_flags);
    return 0;
}

/*
 * Stream filesystem I/O in bounded chunks so transaction backup, replacement
 * and rollback work across backends with smaller per-call windows (tmpfs
 * caps each read/write at TMPFS_MAX_IO_BYTES).  A backend may make short
 * progress, but must eventually transfer every byte without overrunning the
 * requested chunk.
 */
static int vfs_tx_read_all(struct vfs_node *node, uint8_t *buffer,
                           uint32_t length)
{
    uint32_t done = 0;

    if (length == 0u) {
        return 0;
    }
    if (node == 0 || node->ops == 0 || node->ops->read == 0 ||
        buffer == 0) {
        return -1;
    }
    while (done < length) {
        uint32_t chunk = length - done;
        uint32_t got = 0;

        if (chunk > VFS_TX_CHUNK_BYTES) {
            chunk = VFS_TX_CHUNK_BYTES;
        }
        if (node->ops->read(node, (uint64_t)done, buffer + done,
                            chunk, &got) != 0 ||
            got == 0u || got > chunk) {
            return -1;
        }
        done += got;
    }
    return 0;
}

static int vfs_tx_write_all(struct vfs_node *node, const uint8_t *buffer,
                            uint32_t length)
{
    uint32_t done = 0;

    if (length == 0u) {
        return 0;
    }
    if (node == 0 || node->ops == 0 || node->ops->write == 0 ||
        buffer == 0) {
        return -1;
    }
    while (done < length) {
        uint32_t chunk = length - done;
        uint32_t wrote = 0;

        if (chunk > VFS_TX_CHUNK_BYTES) {
            chunk = VFS_TX_CHUNK_BYTES;
        }
        if (node->ops->write(node, (uint64_t)done, buffer + done,
                             chunk, &wrote) != 0 ||
            wrote == 0u || wrote > chunk) {
            return -1;
        }
        done += wrote;
    }
    return 0;
}

static int restore_file_content(struct vfs_node *node, uint64_t old_size,
                                const uint8_t *backup, uint32_t backup_length);

static int node_replace_data_locked(struct vfs_node *node, const void *data,
                                    uint32_t length)
{
    const struct vfs_ops *ops;
    uint8_t *backup = 0;
    uint8_t *snapshot = 0;
    uint32_t backup_length = 0;
    uint64_t old_size;

    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u ||
        node->ops == 0 || node->ops->write == 0 ||
        node->ops->truncate == 0 || (length > 0 && data == 0) ||
        length > VFS_MAX_FILE_BYTES) {
        return -1;
    }
    ops = node->ops;
    old_size = node->size;
    if (old_size > 0xFFFFFFFFULL) {
        return -1;
    }
    /*
     * Snapshot caller bytes before any backend mutation.  The source may
     * alias live node data (including this node's storage), so passing it
     * directly into write/rollback would self-overwrite or use freed bytes.
     */
    if (length > 0) {
        snapshot = (uint8_t *)kmalloc_external(length);
        if (snapshot == 0) {
            return -1;
        }
        memcpy(snapshot, data, length);
    }
    {
        backup_length = (uint32_t)old_size;

        /*
         * A shrink replacement can discard the entire old tail through
         * truncate(), so rollback must snapshot all old bytes rather than
         * only the replacement prefix.
         */
        if (old_size > VFS_TX_BACKUP_LIMIT) {
            vfs_scrub_free(snapshot, length);
            return -1;
        }
        if (backup_length > 0) {
            if (ops->read == 0) {
                vfs_scrub_free(snapshot, length);
                return -1;
            }
            backup = (uint8_t *)kmalloc_external(backup_length);
            if (backup == 0) {
                vfs_scrub_free(snapshot, length);
                return -1;
            }
            if (vfs_tx_read_all(node, backup, backup_length) != 0) {
                vfs_scrub_free(backup, backup_length);
                vfs_scrub_free(snapshot, length);
                return -1;
            }
        }
        if (length > 0) {
            if (vfs_tx_write_all(node, snapshot, length) != 0) {
                if (restore_file_content(node, old_size, backup,
                                         backup_length) != 0) {
                    vfs_mark_fail_closed(0, node);
                }
                vfs_scrub_free(snapshot, length);
                vfs_scrub_free(backup, backup_length);
                return -1;
            }
        }
        if (ops->truncate(node, length) != 0) {
            if (restore_file_content(node, old_size, backup,
                                     backup_length) != 0) {
                vfs_mark_fail_closed(0, node);
            }
            vfs_scrub_free(snapshot, length);
            vfs_scrub_free(backup, backup_length);
            return -1;
        }
    }
    vfs_scrub_free(snapshot, length);
    vfs_scrub_free(backup, backup_length);
    return 0;
}

int vfs_node_set_data(struct vfs_node *node, const void *data, uint32_t length)
{
    uint64_t lock_flags;
    int result;

    if (vfs_node_pointer_valid(node) == 0 ||
        length > VFS_MAX_FILE_BYTES) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->ops != 0) {
        result = node_replace_data_locked(node, data, length);
    } else {
        result = vfs_node_set_data_unchecked(node, data, length);
    }
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_read_data_unchecked(struct vfs_node *node, uint64_t offset,
                                 void *buffer, uint32_t length,
                                 uint32_t *out_length)
{
    uint32_t available;
    uint64_t lock_flags;

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs_node_pointer_valid(node) == 0 || out_length == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->size > VFS_MAX_FILE_BYTES ||
        node->capacity > VFS_MAX_FILE_BYTES ||
        node->capacity < node->size ||
        (node->size > 0u && node->data == 0) ||
        (node->capacity > 0u && node->data == 0)) {
        node->fail_closed = 1u;
        vfs_link_changed(node);
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (length == 0) {
        vfs_unlock_state(lock_flags);
        return 0;
    }
    if (buffer == 0) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (offset >= node->size) {
        vfs_unlock_state(lock_flags);
        return 0;
    }

    available = (uint32_t)(node->size - offset);
    if (length > available) {
        length = available;
    }
    if (offset > (uint64_t)node->capacity ||
        (uint64_t)length >
            (uint64_t)node->capacity - offset) {
        node->fail_closed = 1u;
        vfs_link_changed(node);
        vfs_unlock_state(lock_flags);
        return -1;
    }

    {
        uintptr_t data_start = (uintptr_t)node->data;
        uintptr_t data_size = (uintptr_t)node->capacity;
        uintptr_t dest_start = (uintptr_t)buffer;
        uintptr_t dest_size = (uintptr_t)length;
        uintptr_t data_end;
        uintptr_t dest_end;

        if (data_start > UINTPTR_MAX - data_size ||
            dest_start > UINTPTR_MAX - dest_size) {
            node->fail_closed = 1u;
            vfs_link_changed(node);
            vfs_unlock_state(lock_flags);
            return -1;
        }
        data_end = data_start + data_size;
        dest_end = dest_start + dest_size;
        if (dest_size > 0u && data_size > 0u &&
            dest_start < data_end && data_start < dest_end) {
            uint8_t *snapshot = (uint8_t *)kmalloc(length);

            if (snapshot == 0) {
                vfs_unlock_state(lock_flags);
                return -1;
            }
            memcpy(snapshot, node->data + offset, length);
            memcpy(buffer, snapshot, length);
            vfs_scrub_free(snapshot, length);
        } else {
            memcpy(buffer, node->data + offset, length);
        }
    }
    *out_length = length;
    vfs_unlock_state(lock_flags);

    return 0;
}

int vfs_node_read_data(struct vfs_node *node, uint64_t offset, void *buffer,
                       uint32_t length, uint32_t *out_length)
{
    uint64_t lock_flags;
    int result;

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs_node_pointer_valid(node) == 0 || out_length == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->ops != 0) {
        if (node->ops->read == 0) {
            result = -1;
        } else {
            result = node->ops->read(node, offset, buffer, length,
                                     out_length);
        }
    } else {
        result = vfs_node_read_data_unchecked(node, offset, buffer, length,
                                              out_length);
    }
    if (result != 0) {
        *out_length = 0;
    }
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_write_data_unchecked(struct vfs_node *node,
                                         uint64_t offset,
                                         const void *buffer, uint32_t length,
                                         uint32_t *out_length)
{
    uint64_t end;
    uint64_t rounded;
    uint32_t new_capacity;
    uint8_t *grown;
    uint64_t lock_flags;

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs_node_pointer_valid(node) == 0 || out_length == 0) {
        return -1;
    }
    if (buffer == 0 && length > 0u) {
        return -1;
    }
    if (offset > VFS_MAX_FILE_BYTES ||
        (uint64_t)length > VFS_MAX_FILE_BYTES - offset) {
        return -1;
    }
    end = offset + (uint64_t)length;
    if (end > VFS_MAX_FILE_BYTES) {
        return -1;
    }

    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 ||
        node->fail_closed != 0u ||
        node->size > VFS_MAX_FILE_BYTES ||
        node->capacity > VFS_MAX_FILE_BYTES ||
        node->size > node->capacity ||
        (node->size > 0u && node->data == 0) ||
        (node->capacity > 0u && node->data == 0)) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (length == 0u) {
        vfs_unlock_state(lock_flags);
        return 0;
    }

    {
        uint8_t *snapshot = 0;
        const uint8_t *source = (const uint8_t *)buffer;

        if (node->data != 0 && node->capacity > 0u) {
            uintptr_t data_start = (uintptr_t)node->data;
            uintptr_t data_size = (uintptr_t)node->capacity;
            uintptr_t source_start = (uintptr_t)buffer;
            uintptr_t source_size = (uintptr_t)length;
            uintptr_t data_end;
            uintptr_t source_end;

            /* Checked pointer-range arithmetic: reject wrapped ranges. */
            if (data_start > UINTPTR_MAX - data_size ||
                source_start > UINTPTR_MAX - source_size) {
                vfs_unlock_state(lock_flags);
                return -1;
            }
            data_end = data_start + data_size;
            source_end = source_start + source_size;
            if (source_size > 0u && data_size > 0u &&
                source_start < data_end && data_start < source_end) {
                snapshot = (uint8_t *)kmalloc(length);
                if (snapshot == 0) {
                    vfs_unlock_state(lock_flags);
                    return -1;
                }
                memcpy(snapshot, buffer, length);
                source = snapshot;
            }
        }

        if (end > node->capacity) {
            rounded = ((uint64_t)end + 255ULL) & ~255ULL;
            if (rounded > VFS_MAX_FILE_BYTES) {
                vfs_scrub_free(snapshot, length);
                vfs_unlock_state(lock_flags);
                return -1;
            }
            new_capacity = (uint32_t)rounded;
            grown = (uint8_t *)kmalloc(new_capacity);
            if (grown == 0) {
                vfs_scrub_free(snapshot, length);
                vfs_unlock_state(lock_flags);
                return -1;
            }
            memset(grown, 0, new_capacity);
            if (node->data != 0 && node->size > 0) {
                uint64_t copy = node->size;

                if (copy > new_capacity) {
                    copy = new_capacity;
                }
                memcpy(grown, node->data, (size_t)copy);
            }
            if (node->data != 0) {
                vfs_scrub_free(node->data, node->capacity);
            }
            node->data = grown;
            node->capacity = new_capacity;
        }

        if (offset > node->size) {
            memset(node->data + node->size, 0,
                   (size_t)(offset - node->size));
        }
        memcpy(node->data + offset, source, length);
        vfs_scrub_free(snapshot, length);
    }
    if (end > node->size) {
        node->size = end;
    }
    vfs_link_changed(node);
    *out_length = length;
    vfs_unlock_state(lock_flags);

    return 0;
}

int vfs_node_write_data(struct vfs_node *node, uint64_t offset,
                        const void *buffer, uint32_t length,
                        uint32_t *out_length)
{
    uint64_t lock_flags;
    int result;

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs_node_pointer_valid(node) == 0 || out_length == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->ops != 0) {
        if (node->ops->write == 0) {
            result = -1;
        } else {
            result = node->ops->write(node, offset, buffer, length,
                                      out_length);
        }
    } else {
        result = vfs_node_write_data_unchecked(node, offset, buffer, length,
                                               out_length);
    }
    if (result != 0) {
        *out_length = 0;
    }
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_truncate_data_unchecked(struct vfs_node *node,
                                            uint64_t size)
{
    uint64_t lock_flags;

    if (vfs_node_pointer_valid(node) == 0 ||
        size > VFS_MAX_FILE_BYTES) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 ||
        node->fail_closed != 0u ||
        node->size > VFS_MAX_FILE_BYTES ||
        node->capacity > VFS_MAX_FILE_BYTES ||
        node->size > node->capacity ||
        (node->size > 0u && node->data == 0) ||
        (node->capacity > 0u && node->data == 0)) {
        vfs_unlock_state(lock_flags);
        return -1;
    }

    if (size == 0) {
        if (node->data != 0) {
            vfs_scrub_free(node->data, node->capacity);
        }
        node->data = 0;
        node->capacity = 0;
        node->size = 0;
        vfs_link_changed(node);
        vfs_unlock_state(lock_flags);
        return 0;
    }

    if (size > node->size && size > node->capacity) {
        uint64_t rounded = (size + 255ULL) & ~255ULL;
        uint8_t *grown;
        uint32_t new_capacity;

        if (rounded > VFS_MAX_FILE_BYTES) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        new_capacity = (uint32_t)rounded;
        grown = (uint8_t *)kmalloc(new_capacity);
        if (grown == 0) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        memset(grown, 0, new_capacity);
        if (node->data != 0 && node->size > 0) {
            memcpy(grown, node->data, (size_t)node->size);
        }
        if (node->data != 0) {
            vfs_scrub_free(node->data, node->capacity);
        }
        node->data = grown;
        node->capacity = new_capacity;
    }

    if (size > node->size) {
        if (node->data == 0) {
            vfs_unlock_state(lock_flags);
            return -1;
        }
        memset(node->data + node->size, 0, (size_t)(size - node->size));
    }

    node->size = size;
    vfs_link_changed(node);
    vfs_unlock_state(lock_flags);
    return 0;
}

int vfs_node_truncate_data(struct vfs_node *node, uint64_t size)
{
    uint64_t lock_flags;
    int result;

    if (vfs_node_pointer_valid(node) == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    if (node->ops != 0) {
        if (node->ops->truncate == 0) {
            result = -1;
        } else {
            result = node->ops->truncate(node, size);
        }
    } else {
        result = vfs_node_truncate_data_unchecked(node, size);
    }
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_set_data_raw(struct vfs_node *node, const void *data,
                          uint32_t length)
{
    uint64_t lock_flags;
    int result;

    if (vfs_node_pointer_valid(node) == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u ||
        node->ops != 0) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    result = vfs_node_set_data_unchecked(node, data, length);
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_write_data_raw(struct vfs_node *node, uint64_t offset,
                            const void *buffer, uint32_t length,
                            uint32_t *out_length)
{
    uint64_t lock_flags;
    int result;

    if (vfs_node_pointer_valid(node) == 0) {
        if (out_length != 0) {
            *out_length = 0;
        }
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u ||
        node->ops != 0) {
        vfs_unlock_state(lock_flags);
        if (out_length != 0) {
            *out_length = 0;
        }
        return -1;
    }
    result = vfs_node_write_data_unchecked(node, offset, buffer, length,
                                           out_length);
    vfs_unlock_state(lock_flags);
    return result;
}

int vfs_node_truncate_data_raw(struct vfs_node *node, uint64_t size)
{
    uint64_t lock_flags;
    int result;

    if (vfs_node_pointer_valid(node) == 0) {
        return -1;
    }
    lock_flags = vfs_lock_state();
    if (vfs_node_pointer_valid(node) == 0 || node->fail_closed != 0u ||
        node->ops != 0) {
        vfs_unlock_state(lock_flags);
        return -1;
    }
    result = vfs_node_truncate_data_unchecked(node, size);
    vfs_unlock_state(lock_flags);
    return result;
}

void vfs_init(struct vfs *vfs, const char *name)
{
    VFS_LOCK_GUARD();

    if (vfs == 0) {
        return;
    }

    memset(vfs, 0, sizeof(*vfs));
    copy_string(vfs->name, sizeof(vfs->name), name);
    vfs->root = vfs_node_create_root("/", VFS_NODE_DIR, 0755u);
    if (vfs->root != 0) {
        vfs->root->ops = ramfs_ops();
    }
    vfs->next_inode = 1;
}

void vfs_destroy(struct vfs *vfs)
{
    struct vfs_node *root;
    uint32_t index;
    VFS_LOCK_GUARD();

    if (vfs == 0) {
        return;
    }

    for (index = 0; index < VFS_MAX_FDS; ++index) {
        root = vfs->fds[index].node;
        memset(&vfs->fds[index], 0, sizeof(vfs->fds[index]));
        if (root != 0) {
            vfs_node_release(root);
        }
    }
    for (index = 0; index < VFS_MAX_MOUNTS; ++index) {
        root = vfs->mounts[index].root;
        memset(&vfs->mounts[index], 0, sizeof(vfs->mounts[index]));
        if (root != 0) {
            vfs_node_release(root);
        }
    }
    root = vfs->root;
    vfs->root = 0;
    if (root != 0) {
        vfs_node_release(root);
    }
    vfs->next_inode = 0;
}

struct vfs_node *vfs_root(struct vfs *vfs)
{
    struct vfs_node *root;
    VFS_LOCK_GUARD();

    if (vfs == 0) {
        return 0;
    }

    if (vfs_is_fail_closed(vfs)) {
        return 0;
    }
    root = vfs->root;
    if (vfs_node_pointer_valid(root) == 0 || root->fail_closed != 0u ||
        vfs_node_retain(root) != 0) {
        root = 0;
    }
    return root;
}

/*
 * RBOS VFS currently models a single-user (owner/root) credential context.
 * Enforce the owner permission triplet rather than the union of owner, group
 * and other bits so group/other-only modes do not grant access to the caller.
 */
static int mode_readable(uint32_t mode)
{
    return (mode & 0400u) != 0;
}

static int mode_writable(uint32_t mode)
{
    return (mode & 0200u) != 0;
}

static int mode_executable(uint32_t mode)
{
    return (mode & 0100u) != 0;
}

static int normalize_open_flags(uint32_t *flags)
{
    uint32_t value;

    if (flags == 0) {
        return -1;
    }
    value = *flags;
    /* Preserve the historical numeric value 3 as write-only append. */
    if (value == 3u) {
        *flags = VFS_O_WRITE_APPEND;
        return 0;
    }
    if ((value & ~(uint32_t)(VFS_O_ACCESS_MASK | VFS_O_APPEND)) != 0) {
        return -1;
    }
    if ((value & VFS_O_ACCESS_MASK) == VFS_O_ACCESS_MASK) {
        return -1;
    }
    *flags = value;
    return 0;
}

static int flags_is_append(uint32_t flags)
{
    return (flags & VFS_O_APPEND) != 0;
}

static int flags_can_read(uint32_t flags)
{
    uint32_t access = flags & VFS_O_ACCESS_MASK;

    return access == VFS_O_READ || access == VFS_O_RDWR;
}

static int flags_can_write(uint32_t flags)
{
    uint32_t access = flags & VFS_O_ACCESS_MASK;

    return access == VFS_O_WRITE || access == VFS_O_RDWR;
}

static int access_allowed(const struct vfs_node *node, uint32_t flags)
{
    if (node == 0) {
        return 0;
    }
    if (flags_can_read(flags) != 0 && mode_readable(node->mode) == 0) {
        return 0;
    }
    if (flags_can_write(flags) != 0 && mode_writable(node->mode) == 0) {
        return 0;
    }
    return 1;
}

/*
 * Walk a mountpoint relative path under base_root.
 * Returns 1 when the final directory exists with required permissions,
 * 2 when an intermediate/final component is missing, and 0 when an existing
 * component violates directory/permission invariants.
 */
static int mountpoint_path_state(struct vfs_node *base_root,
                                 const char *relative)
{
    struct vfs_node *current = base_root;
    const char *cursor = relative;

    if (base_root == 0 || relative == 0 || relative[0] != '/') {
        return 0;
    }
    if (current->type != VFS_NODE_DIR ||
        mode_executable(current->mode) == 0) {
        return 0;
    }
    while (cursor[0] != '\0') {
        char segment[VFS_NAME_MAX];
        size_t length = 0;

        while (cursor[0] == '/') {
            ++cursor;
        }
        if (cursor[0] == '\0') {
            break;
        }
        while (cursor[length] != '\0' && cursor[length] != '/') {
            if (length + 1u >= sizeof(segment)) {
                return 0;
            }
            segment[length] = cursor[length];
            length++;
        }
        segment[length] = '\0';
        if (current->type != VFS_NODE_DIR ||
            mode_executable(current->mode) == 0) {
            return 0;
        }
        current = vfs_node_find_child_locked(current, segment);
        if (current == 0) {
            return 2;
        }
        if (heap_pointer_valid(current, sizeof(*current)) == 0) {
            return 0;
        }
        cursor += length;
    }
    if (current == 0 || current->type != VFS_NODE_DIR ||
        mode_executable(current->mode) == 0) {
        return 0;
    }
    return 1;
}

static int verify_mountpoint_locked(struct vfs *vfs,
                                    const struct vfs_mount *mount,
                                    uint32_t depth)
{
    const struct vfs_mount *parent = 0;
    size_t parent_length = 0;
    size_t mount_length;
    struct vfs_node *base_root;
    int state;

    if (vfs == 0 || mount == 0 || mount->used == 0 ||
        mount->path[0] != '/' || vfs_streq(mount->path, "/") ||
        depth > VFS_MAX_MOUNTS) {
        return 0;
    }
    mount_length = vfs_strlen(mount->path);
    if (mount_length == 0 || mount_length >= VFS_PATH_MAX) {
        return 0;
    }
    /*
     * Locate the immediate containing mount and validate that mountpoint
     * chain before resolving this mountpoint.  Mount resolution must never
     * expose a mount whose underlying directory was removed or made
     * non-traversable after mount time.
     */
    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        const struct vfs_mount *candidate = &vfs->mounts[index];
        size_t length;

        if (candidate->used == 0 || candidate == mount ||
            candidate->path[0] != '/' || vfs_streq(candidate->path, "/")) {
            continue;
        }
        length = vfs_strlen(candidate->path);
        if (length >= mount_length) {
            continue;
        }
        if (starts_with(mount->path, candidate->path) &&
            mount->path[length] == '/' &&
            length > parent_length) {
            parent = candidate;
            parent_length = length;
        }
    }
    if (parent != 0) {
        if (verify_mountpoint_locked(vfs, parent, depth + 1u) == 0) {
            return 0;
        }
        base_root = parent->root;
    } else {
        base_root = vfs->root;
    }
    if (base_root == 0) {
        return 0;
    }
    state = mountpoint_path_state(base_root,
                                  mount->path + parent_length);
    if (state == 1) {
        struct vfs_node *node = base_root;
        const char *cursor = mount->path + parent_length;

        /* Re-walk to inspect the final mountpoint's writability. */
        while (cursor[0] != '\0') {
            char segment[VFS_NAME_MAX];
            size_t length = 0;

            while (cursor[0] == '/') {
                ++cursor;
            }
            if (cursor[0] == '\0') {
                break;
            }
            while (cursor[length] != '\0' &&
                   cursor[length] != '/') {
                if (length + 1u >= sizeof(segment)) {
                    return 0;
                }
                segment[length] = cursor[length];
                length++;
            }
            segment[length] = '\0';
            node = vfs_node_find_child_locked(node, segment);
            if (node == 0 ||
                heap_pointer_valid(node, sizeof(*node)) == 0) {
                return 0;
            }
            cursor += length;
        }
        if (mount->writable != 0 && mode_writable(node->mode) == 0) {
            return 0;
        }
        return 1;
    }
    /*
     * A replaced parent mount can legitimately hide the materialized
     * mountpoint directory of an independent descendant registration.
     * Missing top-level mountpoints remain invalid so deleted/ghost
     * directories can never shadow the base filesystem.
     */
    if (state == 2 && parent != 0) {
        return 1;
    }
    return 0;
}

static const struct vfs_mount *resolve_mount(struct vfs *vfs,
                                             const char *normalized,
                                             struct vfs_node **root,
                                             const char **relative,
                                             const struct vfs_ops **ops)
{
    const struct vfs_mount *best = 0;
    size_t best_length = 0;

    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        const struct vfs_mount *mount = &vfs->mounts[index];
        size_t length;

        if (mount->used == 0) {
            continue;
        }
        length = vfs_strlen(mount->path);
        if (length >= VFS_PATH_MAX || mount->path[0] != '/' ||
            vfs_streq(mount->path, "/")) {
            continue;
        }
        /*
         * Mount paths are stored normalized (and therefore canonical NFC
         * under the same path_bytes_valid policy as name validation).
         * normalize_vfs_path() already validates the lookup path, so exact
         * byte prefix comparison is canonical comparison and cannot create
         * NFC/NFD aliases for a mounted subtree.
         */
        if (path_bytes_valid(mount->path, length) == 0) {
            continue;
        }
        if (vfs_streq(normalized, mount->path) ||
            (starts_with(normalized, mount->path) &&
             normalized[length] == '/')) {
            if (length > best_length &&
                verify_mountpoint_locked(vfs, mount, 0) != 0) {
                best = mount;
                best_length = length;
            }
        }
    }

    if (best == 0) {
        *root = vfs->root;
        *relative = normalized;
        *ops = 0;
        return 0;
    }

    *root = best->root;
    if (vfs_streq(normalized, best->path)) {
        *relative = "/";
    } else {
        *relative = normalized + best_length;
    }
    *ops = best->ops;

    return best;
}

/*
 * Internal borrowed lookup.  Callers must hold the recursive VFS lock (all
 * public VFS entry points do via VFS_LOCK_GUARD).  The returned pointer is
 * only valid until the caller releases that lock unless separately retained.
 */
static struct vfs_node *vfs_lookup_borrowed(struct vfs *vfs,
                                            const char *path)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *root;
    const char *relative;
    const struct vfs_ops *ops;
    struct vfs_node *node;

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0) {
        return 0;
    }
    (void)resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (vfs_node_pointer_valid(root) == 0 || root->fail_closed != 0u) {
        return 0;
    }
    node = vfs_node_lookup_locked(vfs, root, relative);
    if (node != 0 &&
        (vfs_node_pointer_valid(node) == 0 ||
         node->fail_closed != 0u ||
         (node->type == VFS_NODE_DIR &&
          mode_executable(node->mode) == 0))) {
        return 0;
    }
    return node;
}

int vfs_mount(struct vfs *vfs, const char *path, struct vfs_node *root,
              const char *type, int writable, const struct vfs_ops *ops)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_mount *slot = 0;
    uint32_t index;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        vfs_node_pointer_valid(root) == 0 ||
        root->fail_closed != 0u || root->type != VFS_NODE_DIR ||
        root->root_node == 0 || root->parent != 0 ||
        root->next_sibling != 0 || root->ops == 0 || ops == 0 ||
        ops != root->ops) {
        return -1;
    }
    if (normalize_vfs_path(vfs, path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }

    for (index = 0; index < VFS_MAX_MOUNTS; ++index) {
        struct vfs_mount *existing = &vfs->mounts[index];

        if (existing->used == 0 || existing->root == 0) {
            continue;
        }
        if (existing->root == root ||
            (root->fs_data != 0 &&
             existing->root->fs_data == root->fs_data)) {
            return -1;
        }
    }

    if (vfs_mkdir_p(vfs, normalized, 0755u) != 0) {
        return -1;
    }
    {
        struct vfs_node *mountpoint = vfs_lookup_borrowed(vfs, normalized);

        if (mountpoint == 0 || mountpoint->type != VFS_NODE_DIR ||
            mode_executable(mountpoint->mode) == 0 ||
            mode_writable(mountpoint->mode) == 0) {
            return -1;
        }
    }

    for (index = 0; index < VFS_MAX_MOUNTS; ++index) {
        if (vfs->mounts[index].used != 0 &&
            vfs_streq(vfs->mounts[index].path, normalized)) {
            slot = &vfs->mounts[index];
            break;
        }
        if (slot == 0 && vfs->mounts[index].used == 0) {
            slot = &vfs->mounts[index];
        }
    }

    if (slot == 0) {
        return -1;
    }

    /* The mount table owns its own reference to the root. */
    if (vfs_node_retain(root) != 0) {
        return -1;
    }
    for (index = 0; index < VFS_MAX_MOUNTS; ++index) {
        struct vfs_mount *existing = &vfs->mounts[index];

        if (existing->used == 0) {
            continue;
        }
        /*
         * Replacing a mount path replaces only that mount.  Descendant
         * mounts are independent registrations and must remain visible.
         */
        if (vfs_streq(existing->path, normalized)) {
            struct vfs_node *old_root = existing->root;

            memset(existing, 0, sizeof(*existing));
            if (old_root != 0) {
                vfs_node_release(old_root);
            }
        }
    }

    memset(slot, 0, sizeof(*slot));
    slot->used = 1;
    slot->writable = writable != 0;
    copy_string(slot->path, VFS_PATH_MAX, normalized);
    copy_string(slot->type, sizeof(slot->type), type);
    slot->ops = ops;
    slot->root = root;
    vfs->stats.mounts++;

    return 0;
}

int vfs_mounted(struct vfs *vfs, const char *path)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *root;
    const char *relative;
    const struct vfs_ops *ops;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0) {
        return 0;
    }

    return resolve_mount(vfs, normalized, &root, &relative, &ops) != 0;
}

struct vfs_node *vfs_lookup(struct vfs *vfs, const char *path)
{
    struct vfs_node *node;
    VFS_LOCK_GUARD();

    node = vfs_lookup_borrowed(vfs, path);
    if (node == 0) {
        return 0;
    }
    /*
     * Retain while the VFS lock still protects the node, then hand the
     * caller an owned reference.  A concurrent unlink can only drop the
     * directory entry reference; this reference keeps the node alive until
     * the caller calls vfs_node_release().
     */
    if (vfs_node_retain(node) != 0) {
        return 0;
    }
    return node;
}

int vfs_mkdir(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *existing;
    struct vfs_node *node;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0 ||
        mode > 0777u) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return 0;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }
    if (vfs_streq(relative, "/")) {
        return 0;
    }

    if (vfs_path_split_vfs(vfs, relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup_locked(vfs, root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR ||
        mode_executable(parent->mode) == 0 ||
        mode_writable(parent->mode) == 0) {
        return -1;
    }

    existing = vfs_node_find_child_locked(parent, name);
    if (existing != 0) {
        return existing->type == VFS_NODE_DIR ? 0 : -1;
    }

    node = vfs_node_create(name, VFS_NODE_DIR, mode);
    if (node == 0) {
        return -1;
    }
    node->ops = mount != 0 ? mount->ops : root->ops;
    node->fs_data = root != 0 ? root->fs_data : 0;
    if (vfs_node_add_child(parent, node) != 0) {
        node->fs_data = 0;
        vfs_node_release(node);
        return -1;
    }

    vfs->stats.mkdirs++;
    return 0;
}

int vfs_mkdir_p(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char current[VFS_PATH_MAX];
    size_t index = 0;
    size_t output = 0;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0 ||
        mode > 0777u) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return 0;
    }

    current[output++] = '/';
    current[output] = '\0';

    while (normalized[index] != '\0') {
        size_t start;
        size_t length;

        while (normalized[index] == '/') {
            ++index;
        }
        if (normalized[index] == '\0') {
            break;
        }

        start = index;
        while (normalized[index] != '\0' && normalized[index] != '/') {
            ++index;
        }
        length = index - start;
        if (length + output + 2 >= VFS_PATH_MAX) {
            return -1;
        }

        if (output > 1) {
            current[output++] = '/';
        }
        memcpy(current + output, normalized + start, length);
        output += length;
        current[output] = '\0';

        {
            struct vfs_node *existing = vfs_lookup_borrowed(vfs, current);

            if (existing != 0) {
                if (existing->type != VFS_NODE_DIR) {
                    return -1;
                }
                continue;
            }
        }

        if (vfs_mkdir(vfs, current, mode) != 0) {
            return -1;
        }
    }

    return 0;
}

int vfs_create(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *existing;
    struct vfs_node *node;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0 ||
        mode > 0777u) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }

    /*
     * Reject unlinking a mountpoint or a directory that owns descendant
     * mounts.  Removing the underlying node would leave a ghost mount entry
     * resolvable by path prefix and bypass mountpoint permission checks.
     */
    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        const struct vfs_mount *entry = &vfs->mounts[index];
        size_t mount_length;

        if (entry->used == 0 || entry->path[0] != '/') {
            continue;
        }
        mount_length = vfs_strlen(entry->path);
        if (vfs_streq(entry->path, normalized) ||
            (starts_with(entry->path, normalized) &&
             entry->path[vfs_strlen(normalized)] == '/')) {
            return -1;
        }
        (void)mount_length;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }

    if (vfs_path_split_vfs(vfs, relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup_locked(vfs, root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR ||
        mode_executable(parent->mode) == 0 ||
        mode_writable(parent->mode) == 0) {
        return -1;
    }

    existing = vfs_node_find_child_locked(parent, name);
    if (existing != 0) {
        return existing->type == VFS_NODE_DIR ? -1 : 0;
    }

    node = vfs_node_create(name, VFS_NODE_FILE, mode);
    if (node == 0) {
        return -1;
    }
    node->ops = mount != 0 ? mount->ops : root->ops;
    node->fs_data = root != 0 ? root->fs_data : 0;
    if (vfs_node_add_child(parent, node) != 0) {
        node->fs_data = 0;
        vfs_node_release(node);
        return -1;
    }

    vfs->stats.creates++;
    return 0;
}

static int restore_file_content(struct vfs_node *node, uint64_t old_size,
                                const uint8_t *backup, uint32_t backup_length)
{
    if (node == 0 || node->ops == 0 || node->ops->truncate == 0 ||
        node->ops->write == 0) {
        return -1;
    }
    if (backup_length != 0 && backup == 0) {
        return -1;
    }
    if (old_size > 0 && old_size > 0xFFFFFFFFULL) {
        return -1;
    }
    if ((uint64_t)backup_length > old_size) {
        return -1;
    }
    /*
     * Restore the overwritten prefix before trimming back to the original
     * size.  If truncation fails the prefix is still consistent and the
     * caller observes failure instead of silently accepting corruption.
     */
    if (backup_length != 0) {
        if (vfs_tx_write_all(node, backup, backup_length) != 0) {
            return -1;
        }
    }
    if (node->ops->truncate(node, old_size) != 0) {
        return -1;
    }
    return 0;
}

int vfs_write_file(struct vfs *vfs, const char *path, const void *data,
                   uint32_t length)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *node;
    struct vfs_node *parent;
    struct vfs_node *mount_root;
    const char *relative;
    const struct vfs_ops *mount_ops;
    const struct vfs_mount *mount;
    uint8_t *backup = 0;
    uint8_t *snapshot = 0;
    uint32_t backup_length = 0;
    uint64_t old_size = 0;
    const uint8_t *source = (const uint8_t *)data;
    int created = 0;
    int has_truncate = 0;
    int result = -1;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0) {
        return -1;
    }
    if ((uint64_t)length > VFS_MAX_FILE_BYTES ||
        (length > 0 && data == 0)) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }
    if (vfs_path_split_vfs(vfs, normalized, parent_path, name) != 0) {
        return -1;
    }
    parent = vfs_lookup_borrowed(vfs, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR ||
        mode_executable(parent->mode) == 0 ||
        mode_writable(parent->mode) == 0) {
        return -1;
    }

    node = vfs_lookup_borrowed(vfs, normalized);
    if (node == 0) {
        if (vfs_create(vfs, normalized, 0644u) != 0) {
            return -1;
        }
        node = vfs_lookup_borrowed(vfs, normalized);
        created = 1;
    }
    if (node == 0 || node->type == VFS_NODE_DIR ||
        mode_writable(node->mode) == 0) {
        if (created != 0) {
            (void)vfs_unlink(vfs, normalized);
        }
        return -1;
    }

    mount = resolve_mount(vfs, normalized, &mount_root, &relative, &mount_ops);
    if (mount != 0 && mount->writable == 0) {
        if (created != 0) {
            (void)vfs_unlink(vfs, normalized);
        }
        return -1;
    }

    if (node->ops == 0 || node->ops->write == 0) {
        if (created != 0) {
            (void)vfs_unlink(vfs, normalized);
        }
        return -1;
    }

    old_size = node->size;
    if (node->type == VFS_NODE_FILE) {
        if (node->ops->truncate == 0 ||
            (old_size > 0 && old_size > 0xFFFFFFFFULL)) {
            if (created != 0) {
                (void)vfs_unlink(vfs, normalized);
            }
            return -1;
        }
        has_truncate = 1;
    }
    /*
     * Snapshot caller-supplied bytes under the VFS lock before any backend
     * mutation.  The source may alias this node's live backing storage or
     * another node freed by the write path, so it must never be observed
     * directly by backend callbacks.
     */
    if (length > 0) {
        snapshot = (uint8_t *)kmalloc_external(length);
        if (snapshot == 0) {
            if (created != 0) {
                (void)vfs_unlink(vfs, normalized);
            }
            return -1;
        }
        memcpy(snapshot, data, length);
        source = snapshot;
    }
    if (has_truncate != 0 && old_size > 0) {
        backup_length = (uint32_t)old_size;

        /*
         * Snapshot the complete old file for both grow and shrink
         * replacements: truncate() on the rollback path must be able to
         * restore every byte in [length, old_size), including empty files.
         */
        if (old_size > VFS_TX_BACKUP_LIMIT) {
            vfs_scrub_free(snapshot, length);
            if (created != 0) {
                (void)vfs_unlink(vfs, normalized);
            }
            return -1;
        }
        if (backup_length > 0) {
            if (node->ops->read == 0) {
                vfs_scrub_free(snapshot, length);
                if (created != 0) {
                    (void)vfs_unlink(vfs, normalized);
                }
                return -1;
            }
            backup = (uint8_t *)kmalloc_external(backup_length);
            if (backup == 0) {
                vfs_scrub_free(snapshot, length);
                if (created != 0) {
                    (void)vfs_unlink(vfs, normalized);
                }
                return -1;
            }
            if (vfs_tx_read_all(node, backup, backup_length) != 0) {
                vfs_scrub_free(backup, backup_length);
                vfs_scrub_free(snapshot, length);
                if (created != 0) {
                    (void)vfs_unlink(vfs, normalized);
                }
                return -1;
            }
        }
        {
            if (length > 0) {
                if (vfs_tx_write_all(node, source, length) != 0) {
                    if (created != 0) {
                        (void)vfs_unlink(vfs, normalized);
                    } else if (has_truncate != 0 &&
                               restore_file_content(node, old_size, backup,
                                                    backup_length) !=
                                   0) {
                        vfs_mark_fail_closed(vfs, node);
                    }
                    vfs_scrub_free(backup, backup_length);
                    vfs_scrub_free(snapshot, length);
                    return -1;
                }
            }
            if (has_truncate != 0) {
                if (node->ops->truncate(node, length) != 0) {
                    if (created != 0) {
                        (void)vfs_unlink(vfs, normalized);
                    } else if (restore_file_content(node, old_size, backup,
                                                    backup_length) !=
                               0) {
                        vfs_mark_fail_closed(vfs, node);
                    }
                    vfs_scrub_free(backup, backup_length);
                    vfs_scrub_free(snapshot, length);
                    return -1;
                }
            }
        }
    } else {
        if (length > 0) {
            if (vfs_tx_write_all(node, source, length) != 0) {
                if (created != 0) {
                    (void)vfs_unlink(vfs, normalized);
                } else if (has_truncate != 0 &&
                           restore_file_content(node, old_size, backup, 0) !=
                               0) {
                    vfs_mark_fail_closed(vfs, node);
                }
                vfs_scrub_free(backup, backup_length);
                vfs_scrub_free(snapshot, length);
                return -1;
            }
        }
        if (has_truncate != 0) {
            if (node->ops->truncate(node, length) != 0) {
                if (created != 0) {
                    (void)vfs_unlink(vfs, normalized);
                } else if (restore_file_content(node, old_size, backup, 0) !=
                           0) {
                    vfs_mark_fail_closed(vfs, node);
                }
                vfs_scrub_free(backup, backup_length);
                vfs_scrub_free(snapshot, length);
                return -1;
            }
        }
    }

    vfs_scrub_free(backup, backup_length);
    vfs_scrub_free(snapshot, length);
    vfs->stats.writes++;
    result = 0;
    return result;
}

int vfs_read_file(struct vfs *vfs, const char *path, void *buffer,
                  uint32_t capacity, uint32_t *out_length)
{
    struct vfs_node *node;
    uint8_t *scratch = 0;
    uint8_t dummy = 0;
    void *read_buffer;
    uint32_t read_length = 0;
    VFS_LOCK_GUARD();

    if (out_length == 0) {
        return -1;
    }
    *out_length = 0;

    node = vfs_lookup_borrowed(vfs, path);
    if (node == 0 || node->type == VFS_NODE_DIR ||
        mode_readable(node->mode) == 0) {
        return -1;
    }
    if (node->ops == 0 || node->ops->read == 0) {
        return -1;
    }
    if (capacity > 0u && buffer == 0) {
        return -1;
    }
    /* Refuse to materialize huge sparse files through the helper API. */
    if (node->type == VFS_NODE_FILE &&
        node->size > (1024ULL * 1024ULL)) {
        return -1;
    }
    /*
     * Read into a temporary snapshot so a caller destination aliasing live
     * node storage cannot be clobbered by a partially overlapping backend
     * read, and so backend mutation/reallocation cannot leave a UAF.
     */
    read_buffer = buffer != 0 ? buffer : &dummy;
    if (capacity > 0u) {
        scratch = (uint8_t *)kmalloc_external(capacity);
        if (scratch == 0) {
            return -1;
        }
        read_buffer = scratch;
    }
    if (node->ops->read(node, 0, read_buffer, capacity, &read_length) != 0) {
        vfs_scrub_free(scratch, capacity);
        return -1;
    }
    if (read_length > capacity ||
        (node->type == VFS_NODE_FILE && node->size > 0u &&
         (uint64_t)read_length > node->size)) {
        vfs_scrub_free(scratch, capacity);
        return -1;
    }
    if (read_length > 0u) {
        memcpy(buffer, scratch, read_length);
    }
    vfs_scrub_free(scratch, capacity);

    if (vfs != 0) {
        vfs->stats.reads++;
    }
    *out_length = read_length;
    return 0;
}

int vfs_list(struct vfs *vfs, const char *path, struct vfs_dirent *entries,
             uint32_t capacity, uint32_t *out_count)
{
    char normalized_vfs[VFS_PATH_MAX];
    struct vfs_node *root;
    const char *relative;
    const struct vfs_ops *ops;
    struct vfs_node *node;
    struct vfs_node *cursor;
    uint32_t count = 0;
    VFS_LOCK_GUARD();

    if (out_count == 0) {
        return -1;
    }
    *out_count = 0;

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized_vfs) != 0) {
        return -1;
    }
    (void)resolve_mount(vfs, normalized_vfs, &root, &relative, &ops);
    node = vfs_node_lookup_locked(vfs, root, relative);
    if (node == 0 || node->fail_closed != 0u ||
        node->type != VFS_NODE_DIR || mode_readable(node->mode) == 0) {
        return -1;
    }
    if (node->ops != 0 && node->ops->readdir != 0) {
        if (node->ops->readdir(node) != 0) {
            return -1;
        }
    }
    if (vfs_node_pointer_valid(node) == 0 ||
        node->fail_closed != 0u) {
        return -1;
    }

    /*
     * Validate the complete sibling chain before exposing any entries.
     * Reject dangling/forged links, cross-parent nodes, poisoned nodes,
     * cyclic or over-budget chains and duplicate names, matching the
     * fail-closed policy used by lookup and child insertion.
     */
    cursor = node->first_child;
    {
        uint32_t guard = 0;

        while (cursor != 0) {
            struct vfs_node *prior;

            if (guard >= VFS_MAX_DIR_ENTRIES ||
                heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->parent != node ||
                cursor->fail_closed != 0u ||
                name_valid(cursor->name) == 0) {
                return -1;
            }
            for (prior = node->first_child; prior != cursor;
                 prior = prior->next_sibling) {
                if (prior == 0 ||
                    heap_pointer_valid(prior, sizeof(*prior)) == 0 ||
                    vfs_name_streq(prior->name, cursor->name)) {
                    return -1;
                }
            }
            ++guard;
            cursor = cursor->next_sibling;
        }
    }

    cursor = node->first_child;
    while (cursor != 0) {
        if (entries != 0 && count < capacity) {
            copy_string(entries[count].name, VFS_NAME_MAX,
                        cursor->name);
            entries[count].type = cursor->type;
            entries[count].size = cursor->size;
        }
        ++count;
        cursor = cursor->next_sibling;
    }

    *out_count = count;
    return 0;
}

int vfs_unlink(struct vfs *vfs, const char *path)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *target;
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        normalize_vfs_path(vfs, path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }

    /*
     * Reject unlinking a mountpoint or a directory that owns descendant
     * mounts.  Removing the underlying node would leave a ghost mount entry
     * resolvable by path prefix and bypass mountpoint permission checks.
     */
    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        const struct vfs_mount *entry = &vfs->mounts[index];
        size_t mount_length;

        if (entry->used == 0 || entry->path[0] != '/') {
            continue;
        }
        mount_length = vfs_strlen(entry->path);
        if (vfs_streq(entry->path, normalized) ||
            (starts_with(entry->path, normalized) &&
             entry->path[vfs_strlen(normalized)] == '/')) {
            return -1;
        }
        (void)mount_length;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }

    if (vfs_path_split_vfs(vfs, relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup_locked(vfs, root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR ||
        mode_executable(parent->mode) == 0 ||
        mode_writable(parent->mode) == 0) {
        return -1;
    }

    target = vfs_node_find_child_locked(parent, name);
    if (target == 0) {
        return -1;
    }
    if (target->type == VFS_NODE_DIR && target->first_child != 0) {
        return -1;
    }

    cursor = parent->first_child;
    {
        uint32_t guard = 0;

        while (cursor != 0 && cursor != target &&
               guard < VFS_MAX_DIR_ENTRIES) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                return -1;
            }
            previous = cursor;
            cursor = cursor->next_sibling;
            guard++;
        }
    }
    if (cursor != target) {
        return -1;
    }

    if (target->ops != 0 && target->ops->remove != 0) {
        if (target->ops->remove(target) != 0) {
            return -1;
        }
    }

    if (previous == 0) {
        parent->first_child = target->next_sibling;
    } else {
        previous->next_sibling = target->next_sibling;
    }
    target->parent = 0;
    target->next_sibling = 0;
    vfs_link_changed(parent);
    if (previous != 0) {
        vfs_link_changed(previous);
    }
    vfs_link_changed(target);

    vfs->stats.unlinks++;
    vfs_node_release(target);
    return 0;
}

int vfs_stat(struct vfs *vfs, const char *path, struct vfs_stat *out)
{
    struct vfs_node *node;
    VFS_LOCK_GUARD();

    if (out == 0) {
        return -1;
    }

    node = vfs_lookup_borrowed(vfs, path);
    if (node == 0) {
        return -1;
    }

    out->type = node->type;
    out->mode = node->mode;
    out->size = node->size;

    return 0;
}

int vfs_open(struct vfs *vfs, const char *path, uint32_t flags, int *out_fd)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *node;
    struct vfs_node *mount_root;
    const char *relative;
    const struct vfs_ops *mount_ops;
    const struct vfs_mount *mount;
    uint32_t normalized_flags = flags;
    int slot = -1;
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) || out_fd == 0) {
        return -1;
    }
    if (normalize_open_flags(&normalized_flags) != 0) {
        return -1;
    }
    if (normalize_vfs_path(vfs, path, normalized) != 0) {
        return -1;
    }

    node = vfs_lookup_borrowed(vfs, normalized);
    if (node == 0) {
        if (flags_can_write(normalized_flags) == 0) {
            return -1;
        }
        if (vfs_create(vfs, normalized, 0644u) != 0) {
            return -1;
        }
        node = vfs_lookup_borrowed(vfs, normalized);
    }
    if (node == 0 || node->type == VFS_NODE_DIR ||
        access_allowed(node, normalized_flags) == 0) {
        return -1;
    }

    if (flags_can_write(normalized_flags) != 0) {
        mount = resolve_mount(vfs, normalized, &mount_root, &relative,
                              &mount_ops);
        if (mount != 0 && mount->writable == 0) {
            return -1;
        }
    }

    for (uint32_t index = 0; index < VFS_MAX_FDS; ++index) {
        if (vfs->fds[index].used == 0) {
            slot = (int)index;
            break;
        }
    }
    if (slot < 0) {
        return -1;
    }

    if (vfs_node_retain(node) != 0) {
        return -1;
    }
    memset(&vfs->fds[slot], 0, sizeof(vfs->fds[slot]));
    vfs->fds[slot].used = 1;
    copy_string(vfs->fds[slot].path, VFS_PATH_MAX, normalized);
    vfs->fds[slot].flags = normalized_flags;
    vfs->fds[slot].offset =
        flags_is_append(normalized_flags) ? node->size : 0;
    vfs->fds[slot].node = node;
    vfs->stats.opens++;
    *out_fd = slot;

    return 0;
}

int vfs_close(struct vfs *vfs, int fd)
{
    struct vfs_node *node;
    VFS_LOCK_GUARD();

    if (vfs == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0) {
        return -1;
    }

    node = vfs->fds[fd].node;
    memset(&vfs->fds[fd], 0, sizeof(vfs->fds[fd]));
    if (node != 0) {
        vfs_node_release(node);
    }
    vfs->stats.closes++;
    return 0;
}

int vfs_read_fd(struct vfs *vfs, int fd, void *buffer, uint32_t length,
                uint32_t *out_length)
{
    struct vfs_node *node;
    uint8_t *scratch = 0;
    uint8_t dummy = 0;
    void *read_buffer;
    uint32_t read_length = 0;
    VFS_LOCK_GUARD();

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        out_length == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0 || vfs->fds[fd].node == 0 ||
        vfs->fds[fd].node->fail_closed != 0u ||
        flags_can_read(vfs->fds[fd].flags) == 0) {
        return -1;
    }
    if (length > 0 && buffer == 0) {
        return -1;
    }
    if (vfs->fds[fd].offset > VFS_MAX_FILE_BYTES ||
        (uint64_t)length > VFS_MAX_FILE_BYTES - vfs->fds[fd].offset) {
        return -1;
    }

    node = vfs->fds[fd].node;
    if (node->type == VFS_NODE_DIR || mode_readable(node->mode) == 0 ||
        node->ops == 0 || node->ops->read == 0) {
        return -1;
    }
    read_buffer = buffer != 0 ? buffer : &dummy;
    if (length > 0) {
        scratch = (uint8_t *)kmalloc_external(length);
        if (scratch == 0) {
            return -1;
        }
        read_buffer = scratch;
    }
    if (node->ops->read(node, vfs->fds[fd].offset, read_buffer, length,
                        &read_length) != 0) {
        vfs_scrub_free(scratch, length);
        return -1;
    }
    if (read_length > length ||
        (uint64_t)vfs->fds[fd].offset + read_length > VFS_MAX_FILE_BYTES) {
        vfs_scrub_free(scratch, length);
        return -1;
    }
    if (read_length > 0u) {
        memcpy(buffer, scratch, read_length);
    }
    vfs_scrub_free(scratch, length);

    vfs->fds[fd].offset += read_length;
    vfs->stats.reads++;
    *out_length = read_length;

    return 0;
}

int vfs_write_fd(struct vfs *vfs, int fd, const void *buffer, uint32_t length,
                 uint32_t *out_length)
{
    struct vfs_node *node;
    uint8_t *snapshot = 0;
    const void *source = buffer;
    uint64_t write_offset;
    uint64_t end;
    uint32_t written = 0;
    VFS_LOCK_GUARD();

    if (out_length != 0) {
        *out_length = 0;
    }
    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        out_length == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0 || vfs->fds[fd].node == 0 ||
        vfs->fds[fd].node->fail_closed != 0u ||
        flags_can_write(vfs->fds[fd].flags) == 0) {
        return -1;
    }

    node = vfs->fds[fd].node;
    if (node->type == VFS_NODE_DIR || mode_writable(node->mode) == 0 ||
        node->ops == 0 || node->ops->write == 0) {
        return -1;
    }
    if (length > 0 && buffer == 0) {
        return -1;
    }

    write_offset = flags_is_append(vfs->fds[fd].flags)
                       ? node->size
                       : vfs->fds[fd].offset;
    if (write_offset > VFS_MAX_FILE_BYTES ||
        (uint64_t)length > VFS_MAX_FILE_BYTES - write_offset) {
        return -1;
    }
    end = write_offset + (uint64_t)length;
    /*
     * Snapshot caller bytes under the VFS lock before the backend write can
     * mutate or free a source alias into live node storage.
     */
    if (length > 0) {
        snapshot = (uint8_t *)kmalloc_external(length);
        if (snapshot == 0) {
            return -1;
        }
        memcpy(snapshot, buffer, length);
        source = snapshot;
    }

    if (node->ops->write(node, write_offset, source, length, &written) != 0) {
        vfs_scrub_free(snapshot, length);
        return -1;
    }
    if (written > length ||
        write_offset > VFS_MAX_FILE_BYTES ||
        (uint64_t)written > VFS_MAX_FILE_BYTES - write_offset ||
        node->size > VFS_MAX_FILE_BYTES ||
        (node->type == VFS_NODE_FILE && written > 0 &&
         node->size < write_offset + (uint64_t)written)) {
        vfs_scrub_free(snapshot, length);
        return -1;
    }
    vfs_scrub_free(snapshot, length);

    vfs->fds[fd].offset = written == 0 && length == 0
                              ? write_offset
                              : write_offset + written;
    vfs->stats.writes++;
    *out_length = written;

    (void)end;
    return 0;
}

int vfs_seek(struct vfs *vfs, int fd, uint64_t offset)
{
    VFS_LOCK_GUARD();

    if (vfs == 0 || vfs_is_fail_closed(vfs) ||
        fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0 || vfs->fds[fd].node == 0 ||
        vfs->fds[fd].node->fail_closed != 0u ||
        offset > VFS_MAX_FILE_BYTES) {
        return -1;
    }

    vfs->fds[fd].offset = offset;
    return 0;
}
