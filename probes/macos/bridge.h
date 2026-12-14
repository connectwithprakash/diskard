#include <stdint.h>
#include <stdbool.h>

typedef struct {
    uint64_t files, logical, skipped, total, available, allocated;
    bool cancelled, complete, allocation_known;
} ProbeResult;

// Synchronous. The callback runs on the caller's thread and may cancel.
ProbeResult diskard_probe(const char *root, const char *extra, uint64_t generation,
                          bool (*progress)(uint64_t generation, uint64_t visited));
