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
_Static_assert(NK_KEY_TEXT_INSERT_MODE == 14, "NK_KEY_TEXT_INSERT_MODE");
_Static_assert(NK_KEY_TEXT_REPLACE_MODE == 15, "NK_KEY_TEXT_REPLACE_MODE");
_Static_assert(NK_KEY_TEXT_RESET_MODE == 16, "NK_KEY_TEXT_RESET_MODE");
_Static_assert(NK_KEY_TEXT_LINE_START == 17, "NK_KEY_TEXT_LINE_START");
_Static_assert(NK_KEY_TEXT_LINE_END == 18, "NK_KEY_TEXT_LINE_END");
_Static_assert(NK_KEY_TEXT_START == 19, "NK_KEY_TEXT_START");
_Static_assert(NK_KEY_TEXT_END == 20, "NK_KEY_TEXT_END");
_Static_assert(NK_KEY_TEXT_UNDO == 21, "NK_KEY_TEXT_UNDO");
_Static_assert(NK_KEY_TEXT_REDO == 22, "NK_KEY_TEXT_REDO");
_Static_assert(NK_KEY_TEXT_SELECT_ALL == 23, "NK_KEY_TEXT_SELECT_ALL");
_Static_assert(NK_KEY_TEXT_WORD_LEFT == 24, "NK_KEY_TEXT_WORD_LEFT");
_Static_assert(NK_KEY_TEXT_WORD_RIGHT == 25, "NK_KEY_TEXT_WORD_RIGHT");
_Static_assert(NK_KEY_ALT == 30, "NK_KEY_ALT");
_Static_assert(NK_KEY_F1 == 31, "NK_KEY_F1");
_Static_assert(NK_KEY_F12 == 42, "NK_KEY_F12");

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
_Static_assert(NK_WINDOW_SCROLL_AUTO_HIDE == 128, "NK_WINDOW_SCROLL_AUTO_HIDE");
_Static_assert(NK_WINDOW_BACKGROUND == 256, "NK_WINDOW_BACKGROUND");
_Static_assert(NK_WINDOW_SCALE_LEFT == 512, "NK_WINDOW_SCALE_LEFT");
_Static_assert(NK_WINDOW_NO_INPUT == 1024, "NK_WINDOW_NO_INPUT");

_Static_assert(NK_EDIT_SIMPLE == 512, "NK_EDIT_SIMPLE");
_Static_assert(NK_EDIT_FIELD == 608, "NK_EDIT_FIELD");
_Static_assert(NK_EDIT_BOX == 1640, "NK_EDIT_BOX");
_Static_assert(NK_EDIT_EDITOR == 1128, "NK_EDIT_EDITOR");
_Static_assert(NK_EDIT_MULTILINE == 1024, "NK_EDIT_MULTILINE");
_Static_assert(NK_EDIT_SELECTABLE == 32, "NK_EDIT_SELECTABLE");
_Static_assert(NK_EDIT_CLIPBOARD == 64, "NK_EDIT_CLIPBOARD");

_Static_assert(NK_EDIT_ACTIVE == 1, "NK_EDIT_ACTIVE");
_Static_assert(NK_EDIT_INACTIVE == 2, "NK_EDIT_INACTIVE");
_Static_assert(NK_EDIT_ACTIVATED == 4, "NK_EDIT_ACTIVATED");
_Static_assert(NK_EDIT_DEACTIVATED == 8, "NK_EDIT_DEACTIVATED");
_Static_assert(NK_EDIT_COMMITTED == 16, "NK_EDIT_COMMITTED");
_Static_assert(NK_EDIT_READ_ONLY == 1, "NK_EDIT_READ_ONLY");
_Static_assert(NK_EDIT_AUTO_SELECT == 2, "NK_EDIT_AUTO_SELECT");
_Static_assert(NK_EDIT_SIG_ENTER == 4, "NK_EDIT_SIG_ENTER");
_Static_assert(NK_EDIT_ALLOW_TAB == 8, "NK_EDIT_ALLOW_TAB");
_Static_assert(NK_EDIT_NO_CURSOR == 16, "NK_EDIT_NO_CURSOR");
_Static_assert(NK_EDIT_NO_HORIZONTAL_SCROLL == 256,
               "NK_EDIT_NO_HORIZONTAL_SCROLL");

_Static_assert(NK_DYNAMIC == 0, "NK_DYNAMIC");
_Static_assert(NK_STATIC == 1, "NK_STATIC");

_Static_assert(NK_TREE_NODE == 0, "NK_TREE_NODE");
_Static_assert(NK_TREE_TAB == 1, "NK_TREE_TAB");

_Static_assert(NK_MINIMIZED == 0, "NK_MINIMIZED");
_Static_assert(NK_MAXIMIZED == 1, "NK_MAXIMIZED");

_Static_assert(NK_CHART_LINES == 0, "NK_CHART_LINES");
_Static_assert(NK_CHART_COLUMN == 1, "NK_CHART_COLUMN");
_Static_assert(NK_CHART_HOVERING == 1, "NK_CHART_HOVERING");
_Static_assert(NK_CHART_CLICKED == 2, "NK_CHART_CLICKED");

_Static_assert(NK_BUTTON_LEFT == 0, "NK_BUTTON_LEFT");
_Static_assert(NK_BUTTON_MIDDLE == 1, "NK_BUTTON_MIDDLE");
_Static_assert(NK_BUTTON_RIGHT == 2, "NK_BUTTON_RIGHT");
_Static_assert(NK_BUTTON_DOUBLE == 3, "NK_BUTTON_DOUBLE");
_Static_assert(NK_BUTTON_X1 == 4, "NK_BUTTON_X1");
_Static_assert(NK_BUTTON_X2 == 5, "NK_BUTTON_X2");

_Static_assert(NK_RGB == 0, "NK_RGB");
_Static_assert(NK_RGBA == 1, "NK_RGBA");

_Static_assert(NK_SYMBOL_NONE == 0, "NK_SYMBOL_NONE");
_Static_assert(NK_SYMBOL_X == 1, "NK_SYMBOL_X");
_Static_assert(NK_SYMBOL_CIRCLE_SOLID == 3, "NK_SYMBOL_CIRCLE_SOLID");
_Static_assert(NK_SYMBOL_TRIANGLE_RIGHT == 10, "NK_SYMBOL_TRIANGLE_RIGHT");
_Static_assert(NK_SYMBOL_HAMBURGER == 21, "NK_SYMBOL_HAMBURGER");

_Static_assert(NK_POPUP_STATIC == 0, "NK_POPUP_STATIC");
_Static_assert(NK_POPUP_DYNAMIC == 1, "NK_POPUP_DYNAMIC");

_Static_assert(NK_TOP_LEFT == 0, "NK_TOP_LEFT");
_Static_assert(NK_MIDDLE_CENTER == 4, "NK_MIDDLE_CENTER");
_Static_assert(NK_BOTTOM_RIGHT == 8, "NK_BOTTOM_RIGHT");

_Static_assert(NK_BUTTON_DEFAULT == 0, "NK_BUTTON_DEFAULT");
_Static_assert(NK_BUTTON_REPEATER == 1, "NK_BUTTON_REPEATER");

_Static_assert(NK_COLOR_COUNT == 32, "NK_COLOR_COUNT");
