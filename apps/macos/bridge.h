#include <stdbool.h>
#include <stdint.h>
// All arguments are borrowed until return. The caller frees the JSON result.
char *diskard_scan(const char *paths, void **index, void *context, bool (*progress)(void *, uint64_t));
void diskard_free(char *report);

// Index is immutable. Retain during queries and free once after the last query.
char *diskard_page(const void *index, const char *query);
void diskard_drop_index(void *index);

// Synthetic inventory only. Same ownership rules as diskard_scan.
char *diskard_demo(const char *request, void **index);
