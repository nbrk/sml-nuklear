/* nkx_common.c — foundation of the C facade: memory and strings. */

#include "nkx.h"

#include <stdlib.h>
#include <string.h>

void *nkx_alloc(uint32_t size) { return malloc(size == 0 ? 1 : (size_t)size); }

void *nkx_strdup_len(const char *s, uint32_t size) {
  char *out = (char *)malloc((size_t)size + 1);
  if (out == NULL) {
    return NULL;
  }
  if (size > 0 && s != NULL) {
    memcpy(out, s, (size_t)size);
  }
  out[size] = '\0';
  return out;
}

void nkx_free(void *p) { free(p); }
