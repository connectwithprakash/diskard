#include <stdbool.h>
#include <stdint.h>
// All arguments are borrowed until return. The caller frees the JSON result.
char *diskard_scan(const char *paths, void *context, bool (*progress)(void *, uint64_t));
void diskard_free(char *report);
