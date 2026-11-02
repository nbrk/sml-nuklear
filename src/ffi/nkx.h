/* nkx.h — foundation of the C facade: memory and strings.
 *
 * At the SML boundary, only void* and fixed-width scalars.
 * There are no dependencies on Nuklear or Allegro here.
 */

#ifndef NKX_H
#define NKX_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Allocates a block of size bytes; size == 0 is treated as 1. */
void *nkx_alloc(uint32_t size);

/* Copies size bytes from s and adds a terminating null.
 * Returns NULL if out of memory. */
void *nkx_strdup_len(const char *s, uint32_t size);

/* Frees a block obtained from nkx_alloc or nkx_strdup_len. */
void nkx_free(void *p);

#ifdef __cplusplus
}
#endif

#endif /* NKX_H */
