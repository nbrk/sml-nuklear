/* nkx_nuklear_config.h — unified Nuklear configuration.
 *
 * All facade files include nuklear.h only through this header, so that
 * the set of functions and structures is identical. NK_IMPLEMENTATION is defined
 * separately, in the single translation unit nkx_nuklear.c.
 */

#ifndef NKX_NUKLEAR_CONFIG_H
#define NKX_NUKLEAR_CONFIG_H

#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_STANDARD_IO
#define NK_INCLUDE_STANDARD_VARARGS
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
#define NK_INCLUDE_DEFAULT_FONT

#include <nuklear.h>

#endif /* NKX_NUKLEAR_CONFIG_H */
