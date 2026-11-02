/* nkx_enum_assert.c — protection against drift of Nuklear constants.
 *
 * Values are hardcoded in the SML module NkKeys. If the vendored header
 * changes, the build will fail here, not at runtime.
 */

#include <nuklear.h>

_Static_assert(NK_KEY_NONE == 0, "NK_KEY_NONE");
_Static_assert(NK_KEY_SHIFT == 1, "NK_KEY_SHIFT");
_Static_assert(NK_KEY_CTRL == 2, "NK_KEY_CTRL");
_Static_assert(NK_KEY_DEL == 3, "NK_KEY_DEL");
_Static_assert(NK_KEY_ENTER == 4, "NK_KEY_ENTER");
_Static_assert(NK_KEY_TAB == 5, "NK_KEY_TAB");
_Static_assert(NK_KEY_BACKSPACE == 6, "NK_KEY_BACKSPACE");
_Static_assert(NK_KEY_COPY == 7, "NK_KEY_COPY");
_Static_assert(NK_KEY_CUT == 8, "NK_KEY_CUT");
_Static_assert(NK_KEY_PASTE == 9, "NK_KEY_PASTE");
_Static_assert(NK_KEY_UP == 10, "NK_KEY_UP");
_Static_assert(NK_KEY_DOWN == 11, "NK_KEY_DOWN");
_Static_assert(NK_KEY_LEFT == 12, "NK_KEY_LEFT");
_Static_assert(NK_KEY_RIGHT == 13, "NK_KEY_RIGHT");

_Static_assert(NK_TEXT_LEFT == 0x11, "NK_TEXT_LEFT");
_Static_assert(NK_TEXT_CENTERED == 0x12, "NK_TEXT_CENTERED");
_Static_assert(NK_TEXT_RIGHT == 0x14, "NK_TEXT_RIGHT");

_Static_assert(NK_WINDOW_BORDER == 1, "NK_WINDOW_BORDER");
_Static_assert(NK_WINDOW_MOVABLE == 2, "NK_WINDOW_MOVABLE");
_Static_assert(NK_WINDOW_SCALABLE == 4, "NK_WINDOW_SCALABLE");
_Static_assert(NK_WINDOW_CLOSABLE == 8, "NK_WINDOW_CLOSABLE");
_Static_assert(NK_WINDOW_MINIMIZABLE == 16, "NK_WINDOW_MINIMIZABLE");
_Static_assert(NK_WINDOW_NO_SCROLLBAR == 32, "NK_WINDOW_NO_SCROLLBAR");
_Static_assert(NK_WINDOW_TITLE == 64, "NK_WINDOW_TITLE");

_Static_assert(NK_EDIT_SIMPLE == 512, "NK_EDIT_SIMPLE");
_Static_assert(NK_EDIT_FIELD == 608, "NK_EDIT_FIELD");
_Static_assert(NK_EDIT_BOX == 1640, "NK_EDIT_BOX");
_Static_assert(NK_EDIT_EDITOR == 1128, "NK_EDIT_EDITOR");
_Static_assert(NK_EDIT_MULTILINE == 1024, "NK_EDIT_MULTILINE");
_Static_assert(NK_EDIT_SELECTABLE == 32, "NK_EDIT_SELECTABLE");
_Static_assert(NK_EDIT_CLIPBOARD == 64, "NK_EDIT_CLIPBOARD");
