#include "entropy.h"

#include "memutil.h"
#include "mmap.h"
#include "serial.h"
#include "smp.h"
#include "uaccess.h"

#define SHA256_BLOCK_BYTES 64u
#define SHA256_DIGEST_BYTES 32u

#define ENTROPY_DOMAIN_INIT 0x49u
#define ENTROPY_DOMAIN_SEED 0x53u
#define ENTROPY_DOMAIN_GEN 0x47u
#define ENTROPY_DOMAIN_KEY 0x4Bu

struct sha256_ctx {
    uint32_t state[8];
    uint64_t bitlen;
    uint8_t buffer[SHA256_BLOCK_BYTES];
    uint32_t buflen;
};

static const uint32_t sha256_k[64] = {
    0x428A2F98u, 0x71374491u, 0xB5C0FBCFu, 0xE9B5DBA5u,
    0x3956C25Bu, 0x59F111F1u, 0x923F82A4u, 0xAB1C5ED5u,
    0xD807AA98u, 0x12835B01u, 0x243185BEu, 0x550C7DC3u,
    0x72BE5D74u, 0x80DEB1FEu, 0x9BDC06A7u, 0xC19BF174u,
    0xE49B69C1u, 0xEFBE4786u, 0x0FC19DC6u, 0x240CA1CCu,
    0x2DE92C6Fu, 0x4A7484AAu, 0x5CB0A9DCu, 0x76F988DAu,
    0x983E5152u, 0xA831C66Du, 0xB00327C8u, 0xBF597FC7u,
    0xC6E00BF3u, 0xD5A79147u, 0x06CA6351u, 0x14292967u,
    0x27B70A85u, 0x2E1B2138u, 0x4D2C6DFCu, 0x53380D13u,
    0x650A7354u, 0x766A0ABBu, 0x81C2C92Eu, 0x92722C85u,
    0xA2BFE8A1u, 0xA81A664Bu, 0xC24B8B70u, 0xC76C51A3u,
    0xD192E819u, 0xD6990624u, 0xF40E3585u, 0x106AA070u,
    0x19A4C116u, 0x1E376C08u, 0x2748774Cu, 0x34B0BCB5u,
    0x391C0CB3u, 0x4ED8AA4Au, 0x5B9CCA4Fu, 0x682E6FF3u,
    0x748F82EEu, 0x78A5636Fu, 0x84C87814u, 0x8CC70208u,
    0x90BEFFFAu, 0xA4506CEBu, 0xBEF9A3F7u, 0xC67178F2u
};

static uint8_t entropy_key[ENTROPY_POOL_BYTES];
static uint64_t entropy_seed_events;
static uint64_t entropy_seed_bytes;
static uint64_t entropy_generated_bytes;
static uint64_t entropy_reseed_counter;
static uint64_t entropy_generate_counter;
static uint64_t entropy_strong_seed_bytes;
static int entropy_ready_flag;
static int entropy_initialized;
static struct smp_spinlock entropy_lock;
static struct entropy_stats entropy_stats;

static uint32_t rotate_right(uint32_t value, uint32_t count)
{
    return (value >> count) | (value << (32u - count));
}

static uint32_t load_be32(const uint8_t *data)
{
    return ((uint32_t)data[0] << 24) |
           ((uint32_t)data[1] << 16) |
           ((uint32_t)data[2] << 8) |
           (uint32_t)data[3];
}

static void store_be32(uint8_t *data, uint32_t value)
{
    data[0] = (uint8_t)(value >> 24);
    data[1] = (uint8_t)(value >> 16);
    data[2] = (uint8_t)(value >> 8);
    data[3] = (uint8_t)value;
}

static void store_be64(uint8_t *data, uint64_t value)
{
    for (uint32_t index = 0; index < 8u; ++index) {
        data[index] = (uint8_t)(value >> (56u - index * 8u));
    }
}

static void sha256_init(struct sha256_ctx *ctx)
{
    ctx->state[0] = 0x6A09E667u;
    ctx->state[1] = 0xBB67AE85u;
    ctx->state[2] = 0x3C6EF372u;
    ctx->state[3] = 0xA54FF53Au;
    ctx->state[4] = 0x510E527Fu;
    ctx->state[5] = 0x9B05688Cu;
    ctx->state[6] = 0x1F83D9ABu;
    ctx->state[7] = 0x5BE0CD19u;
    ctx->bitlen = 0;
    ctx->buflen = 0;
}

static void sha256_transform(struct sha256_ctx *ctx, const uint8_t *block)
{
    uint32_t w[64];
    uint32_t a;
    uint32_t b;
    uint32_t c;
    uint32_t d;
    uint32_t e;
    uint32_t f;
    uint32_t g;
    uint32_t h;

    for (uint32_t index = 0; index < 16u; ++index) {
        w[index] = load_be32(block + index * 4u);
    }
    for (uint32_t index = 16u; index < 64u; ++index) {
        uint32_t s0 = rotate_right(w[index - 15u], 7u) ^
                      rotate_right(w[index - 15u], 18u) ^
                      (w[index - 15u] >> 3);
        uint32_t s1 = rotate_right(w[index - 2u], 17u) ^
                      rotate_right(w[index - 2u], 19u) ^
                      (w[index - 2u] >> 10);

        w[index] = w[index - 16u] + s0 + w[index - 7u] + s1;
    }

    a = ctx->state[0];
    b = ctx->state[1];
    c = ctx->state[2];
    d = ctx->state[3];
    e = ctx->state[4];
    f = ctx->state[5];
    g = ctx->state[6];
    h = ctx->state[7];

    for (uint32_t index = 0; index < 64u; ++index) {
        uint32_t s1 = rotate_right(e, 6u) ^ rotate_right(e, 11u) ^
                      rotate_right(e, 25u);
        uint32_t ch = (e & f) ^ ((~e) & g);
        uint32_t t1 = h + s1 + ch + sha256_k[index] + w[index];
        uint32_t s0 = rotate_right(a, 2u) ^ rotate_right(a, 13u) ^
                      rotate_right(a, 22u);
        uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
        uint32_t t2 = s0 + maj;

        h = g;
        g = f;
        f = e;
        e = d + t1;
        d = c;
        c = b;
        b = a;
        a = t1 + t2;
    }

    ctx->state[0] += a;
    ctx->state[1] += b;
    ctx->state[2] += c;
    ctx->state[3] += d;
    ctx->state[4] += e;
    ctx->state[5] += f;
    ctx->state[6] += g;
    ctx->state[7] += h;
}

static void sha256_update(struct sha256_ctx *ctx, const void *data,
                          size_t length)
{
    const uint8_t *bytes = (const uint8_t *)data;

    if (length != 0 && bytes == 0) {
        return;
    }

    ctx->bitlen += (uint64_t)length << 3;

    while (length != 0) {
        uint32_t space = SHA256_BLOCK_BYTES - ctx->buflen;
        uint32_t take = length < space ? (uint32_t)length : space;

        memcpy(ctx->buffer + ctx->buflen, bytes, take);
        ctx->buflen += take;
        bytes += take;
        length -= take;

        if (ctx->buflen == SHA256_BLOCK_BYTES) {
            sha256_transform(ctx, ctx->buffer);
            ctx->buflen = 0;
        }
    }
}

static void sha256_final(struct sha256_ctx *ctx, uint8_t out[32])
{
    uint64_t bitlen = ctx->bitlen;
    uint32_t index = ctx->buflen;

    ctx->buffer[index++] = 0x80u;
    if (index > 56u) {
        while (index < SHA256_BLOCK_BYTES) {
            ctx->buffer[index++] = 0;
        }
        sha256_transform(ctx, ctx->buffer);
        index = 0;
    }
    while (index < 56u) {
        ctx->buffer[index++] = 0;
    }
    store_be64(ctx->buffer + 56u, bitlen);
    sha256_transform(ctx, ctx->buffer);

    for (uint32_t word = 0; word < 8u; ++word) {
        store_be32(out + word * 4u, ctx->state[word]);
    }

    memset(ctx, 0, sizeof(*ctx));
}

static int entropy_constant_time_equal(const uint8_t *left,
                                       const uint8_t *right, size_t length)
{
    uint8_t difference = 0;

    for (size_t index = 0; index < length; ++index) {
        difference |= (uint8_t)(left[index] ^ right[index]);
    }

    return difference == 0;
}

static int sha256_matches(const uint8_t *digest,
                          const uint8_t expected[SHA256_DIGEST_BYTES])
{
    return entropy_constant_time_equal(digest, expected, SHA256_DIGEST_BYTES);
}

static uint64_t entropy_rdtsc(void)
{
    uint32_t low;
    uint32_t high;

    __asm__ volatile("rdtsc" : "=a"(low), "=d"(high) : : "memory");
    return ((uint64_t)high << 32) | low;
}

static void entropy_hash_key(const void *data, size_t length,
                             uint8_t domain)
{
    struct sha256_ctx ctx;
    uint8_t counter[8];

    store_be64(counter, entropy_reseed_counter);

    sha256_init(&ctx);
    sha256_update(&ctx, entropy_key, sizeof(entropy_key));
    sha256_update(&ctx, counter, sizeof(counter));
    sha256_update(&ctx, &domain, 1u);
    if (data != 0 && length != 0) {
        sha256_update(&ctx, data, length);
    }
    sha256_final(&ctx, entropy_key);
}

int entropy_ready(void)
{
    return entropy_ready_flag;
}

int entropy_init(void)
{
    struct sha256_ctx ctx;
    uint64_t tsc_early;
    uint64_t tsc_late;
    uintptr_t stack_anchor;
    static const char domain[] = "rbos-entropy-pool-v1";
    uint8_t init_domain = ENTROPY_DOMAIN_INIT;
    uint8_t material[24];

    if (entropy_initialized != 0) {
        return 0;
    }

    tsc_early = entropy_rdtsc();
    stack_anchor = (uintptr_t)&material;
    tsc_late = entropy_rdtsc();

    store_be64(material + 0u, tsc_early);
    store_be64(material + 8u, tsc_late);
    store_be64(material + 16u, (uint64_t)stack_anchor);

    memset(entropy_key, 0, sizeof(entropy_key));
    entropy_reseed_counter = 0;
    entropy_generate_counter = 0;

    sha256_init(&ctx);
    sha256_update(&ctx, domain, sizeof(domain) - 1u);
    sha256_update(&ctx, material, sizeof(material));
    sha256_update(&ctx, &init_domain, 1u);
    sha256_final(&ctx, entropy_key);
    memset(material, 0, sizeof(material));

    entropy_seed_events = 1;
    entropy_seed_bytes = sizeof(material);
    entropy_generated_bytes = 0;
    entropy_strong_seed_bytes = 0;
    entropy_reseed_counter = 1;
    entropy_ready_flag = 0;
    entropy_initialized = 1;

    entropy_stats.seed_events = entropy_seed_events;
    entropy_stats.seed_bytes = entropy_seed_bytes;
    entropy_stats.generated_bytes = entropy_generated_bytes;
    entropy_stats.reseeds = entropy_reseed_counter;

    return 0;
}

int entropy_add_entropy(const void *data, size_t length)
{
    uint64_t flags;

    if (entropy_initialized == 0) {
        return -1;
    }
    if (data == 0 && length != 0) {
        return -1;
    }
    if (length == 0) {
        return 0;
    }

    flags = smp_spin_lock_irqsave(&entropy_lock);

    entropy_hash_key(data, length, ENTROPY_DOMAIN_SEED);
    entropy_reseed_counter++;
    entropy_seed_events++;
    entropy_seed_bytes += length;
    if (entropy_strong_seed_bytes < (uint64_t)ENTROPY_MIN_SEED_BYTES) {
        uint64_t remaining = (uint64_t)ENTROPY_MIN_SEED_BYTES -
                             entropy_strong_seed_bytes;

        entropy_strong_seed_bytes +=
            length < remaining ? (uint64_t)length : remaining;
    }
    if (entropy_strong_seed_bytes >= (uint64_t)ENTROPY_MIN_SEED_BYTES) {
        entropy_ready_flag = 1;
    }

    entropy_stats.seed_events = entropy_seed_events;
    entropy_stats.seed_bytes = entropy_seed_bytes;
    entropy_stats.reseeds = entropy_reseed_counter;

    smp_spin_unlock_irqrestore(&entropy_lock, flags);
    return 0;
}

int entropy_getrandom(void *buffer, size_t length)
{
    uint8_t *bytes = (uint8_t *)buffer;
    uint8_t digest[SHA256_DIGEST_BYTES];
    uint8_t counter[8];
    uint8_t domain;
    size_t total = length;
    uint64_t flags;

    if (buffer == 0 && length != 0) {
        return -1;
    }
    if (length > (size_t)ENTROPY_MAX_REQUEST) {
        return -1;
    }
    if (length == 0) {
        return 0;
    }

    flags = smp_spin_lock_irqsave(&entropy_lock);
    if (entropy_ready_flag == 0) {
        smp_spin_unlock_irqrestore(&entropy_lock, flags);
        return -1;
    }

    while (length != 0) {
        struct sha256_ctx ctx;
        size_t chunk = length < ENTROPY_BLOCK_BYTES
                           ? length
                           : ENTROPY_BLOCK_BYTES;

        store_be64(counter, entropy_generate_counter);

        domain = ENTROPY_DOMAIN_GEN;
        sha256_init(&ctx);
        sha256_update(&ctx, entropy_key, sizeof(entropy_key));
        sha256_update(&ctx, counter, sizeof(counter));
        sha256_update(&ctx, &domain, 1u);
        sha256_final(&ctx, digest);
        memcpy(bytes, digest, chunk);

        domain = ENTROPY_DOMAIN_KEY;
        sha256_init(&ctx);
        sha256_update(&ctx, entropy_key, sizeof(entropy_key));
        sha256_update(&ctx, counter, sizeof(counter));
        sha256_update(&ctx, &domain, 1u);
        sha256_final(&ctx, entropy_key);

        entropy_generate_counter++;
        bytes += chunk;
        length -= chunk;
    }

    entropy_generated_bytes += total;
    entropy_stats.generated_bytes = entropy_generated_bytes;

    smp_spin_unlock_irqrestore(&entropy_lock, flags);

    return (int)total;
}

/*
 * This is a validated syscall helper, not a live interrupt-gate entry point.
 * It never dereferences the caller pointer directly: output is generated into
 * a bounded kernel staging buffer and published through copy_to_user(), which
 * verifies the destination mapping (and SMAP state) before writing.
 */
int64_t entropy_syscall_helper(int number, const uint64_t *args, int argc)
{
    uint8_t stage[ENTROPY_STAGE_BYTES];
    uint64_t length;
    uintptr_t destination;
    size_t done = 0;

    if (number != SYS_GETRANDOM) {
        return -(int64_t)ENTROPY_ENOSYS;
    }
    if (args == 0 || argc < 3) {
        return -(int64_t)ENTROPY_EINVAL;
    }
    if (args[2] != 0) {
        return -(int64_t)ENTROPY_EINVAL;
    }

    length = args[1];
    if (length > (uint64_t)ENTROPY_MAX_REQUEST) {
        return -(int64_t)ENTROPY_EINVAL;
    }
    if (length == 0) {
        return 0;
    }
    if (args[0] == 0) {
        return -(int64_t)ENTROPY_EFAULT;
    }
    if (entropy_ready_flag == 0) {
        return -(int64_t)ENTROPY_EAGAIN;
    }

    destination = (uintptr_t)args[0];

    while (done < (size_t)length) {
        size_t chunk = (size_t)length - done;
        int generated;

        if (chunk > sizeof(stage)) {
            chunk = sizeof(stage);
        }
        generated = entropy_getrandom(stage, chunk);
        if (generated < 0 || (size_t)generated != chunk) {
            memset(stage, 0, sizeof(stage));
            return -(int64_t)ENTROPY_EFAULT;
        }
        if (copy_to_user((void *)(destination + done), stage, chunk) != 0) {
            memset(stage, 0, sizeof(stage));
            return -(int64_t)ENTROPY_EFAULT;
        }
        done += chunk;
    }

    memset(stage, 0, sizeof(stage));
    return (int64_t)length;
}

const struct entropy_stats *entropy_get_stats(void)
{
    return &entropy_stats;
}

static int entropy_selftest_sha256(void)
{
    static const uint8_t abc_digest[SHA256_DIGEST_BYTES] = {
        0xba, 0x78, 0x16, 0xbf, 0x8f, 0x01, 0xcf, 0xea,
        0x41, 0x41, 0x40, 0xde, 0x5d, 0xae, 0x22, 0x23,
        0xb0, 0x03, 0x61, 0xa3, 0x96, 0x17, 0x7a, 0x9c,
        0xb4, 0x10, 0xff, 0x61, 0xf2, 0x00, 0x15, 0xad
    };
    static const uint8_t empty_digest[SHA256_DIGEST_BYTES] = {
        0xe3, 0xb0, 0xc4, 0x42, 0x98, 0xfc, 0x1c, 0x14,
        0x9a, 0xfb, 0xf4, 0xc8, 0x99, 0x6f, 0xb9, 0x24,
        0x27, 0xae, 0x41, 0xe4, 0x64, 0x9b, 0x93, 0x4c,
        0xa4, 0x95, 0x99, 0x1b, 0x78, 0x52, 0xb8, 0x55
    };
    struct sha256_ctx ctx;
    uint8_t digest[SHA256_DIGEST_BYTES];

    sha256_init(&ctx);
    sha256_update(&ctx, "abc", 3u);
    sha256_final(&ctx, digest);
    if (sha256_matches(digest, abc_digest) == 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL sha256_abc\n");
        return -1;
    }

    sha256_init(&ctx);
    sha256_final(&ctx, digest);
    if (sha256_matches(digest, empty_digest) == 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL sha256_empty\n");
        return -1;
    }

    serial_puts("RBOS_L4_ENTROPY_SHA256_OK\n");
    return 0;
}

static int entropy_all_bytes_equal(const uint8_t *buffer, size_t length,
                                   uint8_t *out_value)
{
    uint8_t value;

    if (length == 0) {
        if (out_value != 0) {
            *out_value = 0;
        }
        return 1;
    }
    if (buffer == 0) {
        return 0;
    }

    value = buffer[0];

    for (size_t index = 1; index < length; ++index) {
        if (buffer[index] != value) {
            return 0;
        }
    }

    if (out_value != 0) {
        *out_value = value;
    }
    return 1;
}

static int entropy_selftest_not_ready(void)
{
    uint8_t buffer[32];
    uint64_t args[3];

    memset(buffer, 0xA5, sizeof(buffer));
    if (entropy_getrandom(buffer, sizeof(buffer)) != -1) {
        serial_puts("RBOS_L4_ENTROPY_FAIL weak_output\n");
        return -1;
    }

    args[0] = (uint64_t)(uintptr_t)buffer;
    args[1] = sizeof(buffer);
    args[2] = 0;
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 3) !=
        -(int64_t)ENTROPY_EAGAIN) {
        serial_puts("RBOS_L4_ENTROPY_FAIL not_ready_eagain\n");
        return -1;
    }

    serial_puts("RBOS_L4_ENTROPY_NOT_READY SOURCE=unseeded\n");
    serial_puts("RBOS_L4_ENTROPY_SELFTEST_SKIP REASON=no_entropy_source\n");
    return 0;
}

static int entropy_selftest_user_path(void)
{
    struct mmap_space *previous = mmap_current_space_get();
    struct mmap_space *space = mmap_space_create();
    uint8_t observed[64];
    uint8_t *page;
    uint64_t args[3];
    uint64_t sentinel = 0x1122334455667788ULL;
    int64_t result;

    if (space == 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_space\n");
        return -1;
    }
    if (mmap_set_current_space(space) != 0) {
        (void)mmap_space_destroy(space);
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_bind\n");
        return -1;
    }

    page = (uint8_t *)mmap_anon(space, MMAP_PAGE_SIZE,
                                MMAP_PROT_READ | MMAP_PROT_WRITE |
                                    MMAP_MAP_ANONYMOUS | MMAP_MAP_PRIVATE);
    if (page == 0) {
        (void)mmap_set_current_space(previous);
        (void)mmap_space_destroy(space);
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_map\n");
        return -1;
    }

    args[0] = (uint64_t)(uintptr_t)page;
    args[1] = sizeof(observed);
    args[2] = 0;
    result = entropy_syscall_helper(SYS_GETRANDOM, args, 3);
    if (result != (int64_t)sizeof(observed) ||
        copy_from_user(observed, page, sizeof(observed)) != 0 ||
        entropy_all_bytes_equal(observed, sizeof(observed), 0) != 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall\n");
        goto fail;
    }

    args[2] = 1u;
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 3) !=
        -(int64_t)ENTROPY_EINVAL) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_flags\n");
        goto fail;
    }
    args[2] = 0;
    args[0] = 0;
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 3) !=
        -(int64_t)ENTROPY_EFAULT) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_null\n");
        goto fail;
    }
    args[0] = (uint64_t)(uintptr_t)page;
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 2) !=
        -(int64_t)ENTROPY_EINVAL) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_argc\n");
        goto fail;
    }
    if (entropy_syscall_helper(SYS_GETRANDOM + 1, args, 3) !=
        -(int64_t)ENTROPY_ENOSYS) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_number\n");
        goto fail;
    }

    args[1] = (uint64_t)ENTROPY_MAX_REQUEST + 1u;
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 3) !=
        -(int64_t)ENTROPY_EINVAL) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_oversize\n");
        goto fail;
    }

    args[0] = (uint64_t)(uintptr_t)&sentinel;
    args[1] = sizeof(sentinel);
    if (entropy_syscall_helper(SYS_GETRANDOM, args, 3) !=
            -(int64_t)ENTROPY_EFAULT ||
        sentinel != 0x1122334455667788ULL) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_kernel_write\n");
        goto fail;
    }

    if (mmap_set_current_space(previous) != 0 ||
        mmap_space_destroy(space) != 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL syscall_unbind\n");
        return -1;
    }

    serial_puts("RBOS_L4_ENTROPY_GETRANDOM_OK\n");
    return 0;

fail:
    (void)mmap_set_current_space(previous);
    (void)mmap_space_destroy(space);
    return -1;
}

int entropy_selftest(void)
{
    uint8_t first[64];
    uint8_t second[64];
    uint8_t reseeded[64];
    uint64_t checksum = 0;
    uint32_t distinct = 0;
    uint8_t seen[256];

    if (entropy_selftest_sha256() != 0) {
        return -1;
    }

    if (entropy_ready_flag == 0) {
        return entropy_selftest_not_ready();
    }

    if (entropy_getrandom(first, sizeof(first)) != (int)sizeof(first) ||
        entropy_getrandom(second, sizeof(second)) != (int)sizeof(second)) {
        serial_puts("RBOS_L4_ENTROPY_FAIL generate\n");
        return -1;
    }
    if (entropy_all_bytes_equal(first, sizeof(first), 0) != 0 ||
        entropy_all_bytes_equal(second, sizeof(second), 0) != 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL constant\n");
        return -1;
    }
    if (entropy_constant_time_equal(first, second, sizeof(first)) != 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL repeat\n");
        return -1;
    }

    memset(seen, 0, sizeof(seen));
    for (uint32_t index = 0; index < sizeof(first); ++index) {
        if (seen[first[index]] == 0) {
            seen[first[index]] = 1;
            distinct++;
        }
    }
    if (distinct < 16u) {
        serial_puts("RBOS_L4_ENTROPY_FAIL entropy_low\n");
        return -1;
    }

    if (entropy_add_entropy("rbos-reseed-selftest", 20u) != 0 ||
        entropy_getrandom(reseeded, sizeof(reseeded)) !=
            (int)sizeof(reseeded)) {
        serial_puts("RBOS_L4_ENTROPY_FAIL reseed\n");
        return -1;
    }
    if (entropy_constant_time_equal(second, reseeded, sizeof(second)) != 0) {
        serial_puts("RBOS_L4_ENTROPY_FAIL reseed_repeat\n");
        return -1;
    }
    serial_puts("RBOS_L4_ENTROPY_RESEED_OK\n");

    if (entropy_selftest_user_path() != 0) {
        return -1;
    }

    for (uint32_t index = 0; index < sizeof(second); ++index) {
        checksum = (checksum * 1099511628211ULL) ^ second[index];
    }

    serial_puts("RBOS_L4_ENTROPY_SELFTEST_OK SEED_EVENTS=");
    serial_write_hex(entropy_seed_events);
    serial_puts(" SEED_BYTES=");
    serial_write_hex(entropy_seed_bytes);
    serial_puts(" GENERATED=");
    serial_write_hex(entropy_generated_bytes);
    serial_puts(" DISTINCT=");
    serial_write_hex((uint64_t)distinct);
    serial_puts(" CHECKSUM=");
    serial_write_hex(checksum);
    serial_puts("\n");

    return 0;
}
