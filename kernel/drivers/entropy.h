#ifndef RBOS_DRIVERS_ENTROPY_H
#define RBOS_DRIVERS_ENTROPY_H

#include <stddef.h>
#include <stdint.h>

#define ENTROPY_POOL_BYTES 32u
#define ENTROPY_BLOCK_BYTES 32u
#define ENTROPY_STAGE_BYTES 256u
#define ENTROPY_MIN_SEED_BYTES 32u
#define ENTROPY_MAX_REQUEST (32u * 1024u * 1024u)

#define SYS_GETRANDOM 318

#define ENTROPY_EAGAIN 11
#define ENTROPY_EFAULT 14
#define ENTROPY_EINVAL 22
#define ENTROPY_ENOSYS 38

struct entropy_stats {
    uint64_t seed_events;
    uint64_t seed_bytes;
    uint64_t generated_bytes;
    uint64_t reseeds;
};

int entropy_init(void);
int entropy_ready(void);
int entropy_add_entropy(const void *data, size_t length);
int entropy_getrandom(void *buffer, size_t length);
int64_t entropy_syscall_helper(int number, const uint64_t *args, int argc);
const struct entropy_stats *entropy_get_stats(void);
int entropy_selftest(void);

#endif
