/* nkx_draw.c — conversion of the Nuklear frame into canonical commands.
 *
 * nkx_frame_end calls nk_convert and records nk_draw_command commands.
 * SML then copies the vertex/index buffers and calls the implementation
 * NK_PLATFORM.draw for each command.
 */

#include "nkx_draw.h"
#include "nkx_internal.h"

#include <stdlib.h>
#include <string.h>

/* Frees the old command cache and zeroes the counter. */
static void nkx_commands_reset(nkx_ctx *c) {
  free(c->commands);
  c->commands = NULL;
  c->command_cap = 0;
  c->command_count = 0;
}

/* Ensures the command cache capacity. 1 — success. */
static int nkx_commands_reserve(nkx_ctx *c, int need) {
  nkx_cmd *grown;
  int cap;
  if (need <= c->command_cap) {
    return 1;
  }
  cap = c->command_cap > 0 ? c->command_cap : 16;
  while (cap < need) {
    cap *= 2;
  }
  grown = (nkx_cmd *)realloc(c->commands, sizeof(nkx_cmd) * (size_t)cap);
  if (grown == NULL) {
    return 0;
  }
  c->commands = grown;
  c->command_cap = cap;
  return 1;
}

/* Finishes the frame: clears buffers, converts, and caches commands.
 * Returns 1 on success. */
int32_t nkx_frame_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  const struct nk_draw_command *cmd;
  int count;
  int i;
  uint32_t offset;

  if (c == NULL) {
    return 0;
  }

  nk_buffer_clear(&c->cmds);
  nk_buffer_clear(&c->verts);
  nk_buffer_clear(&c->idx);
  nkx_commands_reset(c);

  if (nk_convert(&c->ctx, &c->cmds, &c->verts, &c->idx, &c->cfg) !=
      NK_CONVERT_SUCCESS) {
    return 0;
  }

  count = 0;
  nk_draw_foreach(cmd, &c->ctx, &c->cmds) { count++; }
  if (count == 0) {
    return 1;
  }
  if (!nkx_commands_reserve(c, count)) {
    return 0;
  }

  i = 0;
  nk_draw_foreach(cmd, &c->ctx, &c->cmds) {
    if (cmd->elem_count == 0) {
      continue;
    }
    c->commands[i].index_offset = 0;
    c->commands[i].index_count = (uint32_t)cmd->elem_count;
    c->commands[i].clip[0] = (int32_t)cmd->clip_rect.x;
    c->commands[i].clip[1] = (int32_t)cmd->clip_rect.y;
    c->commands[i].clip[2] = (int32_t)cmd->clip_rect.w;
    c->commands[i].clip[3] = (int32_t)cmd->clip_rect.h;
    c->commands[i].texture = cmd->texture.id;
    i++;
  }
  c->command_count = i;

  /* Commands follow the index buffer order, so the offset is computed
   * cumulatively: nk_draw_command itself does not store its offset. */
  offset = 0;
  for (i = 0; i < c->command_count; ++i) {
    c->commands[i].index_offset = offset;
    offset += c->commands[i].index_count;
  }
  return 1;
}

int32_t nkx_frame_command_count(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  return c != NULL ? c->command_count : 0;
}

int32_t nkx_frame_vertex_count(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return (int32_t)(c->verts.allocated / sizeof(nkx_vertex));
}

int32_t nkx_frame_index_count(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return (int32_t)(c->idx.allocated / sizeof(nk_draw_index));
}

/* Copies frame vertices into the SML buffer. Returns the number of copied bytes. */
int32_t nkx_frame_vertices_into(void *p, void *out, int32_t cap) {
  nkx_ctx *c = (nkx_ctx *)p;
  const void *src;
  int32_t n;
  if (c == NULL || out == NULL) {
    return 0;
  }
  src = nk_buffer_memory_const(&c->verts);
  n = (int32_t)c->verts.allocated;
  if (src == NULL || n <= 0) {
    return 0;
  }
  if (n > cap) {
    n = cap;
  }
  memcpy(out, src, (size_t)n);
  return n;
}

/* Copies frame indices (uint16) into the SML buffer. Returns the number of indices. */
int32_t nkx_frame_indices_into(void *p, void *out, int32_t cap) {
  nkx_ctx *c = (nkx_ctx *)p;
  const void *src;
  int32_t n;
  if (c == NULL || out == NULL) {
    return 0;
  }
  src = nk_buffer_memory_const(&c->idx);
  n = (int32_t)(c->idx.allocated / sizeof(nk_draw_index));
  if (src == NULL || n <= 0) {
    return 0;
  }
  if (n > cap) {
    n = cap;
  }
  memcpy(out, src, (size_t)n * sizeof(nk_draw_index));
  return n;
}

int32_t nkx_frame_cmd_index_offset(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || i < 0 || i >= c->command_count) {
    return 0;
  }
  return (int32_t)c->commands[i].index_offset;
}

int32_t nkx_frame_cmd_index_count(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || i < 0 || i >= c->command_count) {
    return 0;
  }
  return (int32_t)c->commands[i].index_count;
}

int32_t nkx_frame_cmd_clip_x(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  return (c != NULL && i >= 0 && i < c->command_count) ? c->commands[i].clip[0]
                                                       : 0;
}

int32_t nkx_frame_cmd_clip_y(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  return (c != NULL && i >= 0 && i < c->command_count) ? c->commands[i].clip[1]
                                                       : 0;
}

int32_t nkx_frame_cmd_clip_w(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  return (c != NULL && i >= 0 && i < c->command_count) ? c->commands[i].clip[2]
                                                       : 0;
}

int32_t nkx_frame_cmd_clip_h(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  return (c != NULL && i >= 0 && i < c->command_count) ? c->commands[i].clip[3]
                                                       : 0;
}

int32_t nkx_frame_cmd_texture(void *p, int32_t i) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || i < 0 || i >= c->command_count) {
    return 0;
  }
  return c->commands[i].texture;
}

/* Resets accumulated frame data after rendering. */
void nkx_frame_clear(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_clear(&c->ctx);
    nkx_commands_reset(c);
  }
}
