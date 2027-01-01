// Lyla's native parts on Windows and Linux, where `menu.m`, `pen.m` and `run_loop.c` do not build.
// There is no menu bar and no native text box: `view.blood` draws Blood's own text field instead, so
// the text box functions do nothing. The pictures come from `pictures/<name>.rgba` beside the program,
// drawn ahead on a Mac by `scripts/pictures.swift`, because there is no SVG renderer to use here.
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <time.h>
#include <unistd.h>
#endif

void lyla_run_loop(double seconds);
int32_t lyla_menu_open(void);
int32_t lyla_menu_take(void);
void lyla_picture(const uint8_t *name, size_t name_length, uint8_t *rgba, size_t length, uint64_t side);
void lyla_pen_place(double x, double y, double w, double h, int32_t sheet);
void lyla_pen_hide(void);
void lyla_pen_write(const uint8_t *text, size_t length, const uint8_t *hint, size_t hint_length);
void lyla_pen_focus(void);
void lyla_pen_leave(void);
void lyla_pen_mark(int32_t mark);
int64_t lyla_pen_changed(void);
void lyla_pen_read(uint8_t *into, size_t length);
int32_t lyla_pen_sent(void);
double lyla_pen_height(void);

/// The background mode waits here between its turns.
void lyla_run_loop(double seconds) {
#ifdef _WIN32
    Sleep((DWORD)(seconds * 1000));
#else
    struct timespec t = { (time_t)seconds, (long)((seconds - (double)(time_t)seconds) * 1e9) };
    nanosleep(&t, NULL);
#endif
}

int32_t lyla_menu_open(void) { return -1; }
int32_t lyla_menu_take(void) { return -1; }

/// The folder the program is in, with its last separator, or 0 when it cannot be found.
static size_t here(char *out, size_t size) {
#ifdef _WIN32
    DWORD n = GetModuleFileNameA(NULL, out, (DWORD)size);
    if (n == 0 || n >= size) return 0;
#else
    ssize_t n = readlink("/proc/self/exe", out, size - 1);
    if (n <= 0) return 0;
    out[n] = 0;
#endif
    char *slash = strrchr(out, '/');
#ifdef _WIN32
    char *back = strrchr(out, '\\');
    if (!slash || (back && back > slash)) slash = back;
#endif
    if (!slash) return 0;
    slash[1] = 0;
    return (size_t)(slash + 1 - out);
}

/// An empty name is the app's icon. A missing file leaves the picture empty.
void lyla_picture(const uint8_t *name, size_t name_length, uint8_t *rgba, size_t length, uint64_t side) {
    if (length < side * side * 4 || name_length > 64) return;
    char path[4096];
    size_t at = here(path, sizeof path);
    if (at == 0 || at + 100 > sizeof path) return;
    if (name_length == 0) snprintf(path + at, sizeof path - at, "pictures/icon.rgba");
    else snprintf(path + at, sizeof path - at, "pictures/%.*s.rgba", (int)name_length, (const char *)name);
    FILE *f = fopen(path, "rb");
    if (!f) return;
    size_t want = (size_t)(side * side * 4);
    if (fread(rgba, 1, want, f) != want) memset(rgba, 0, want);
    fclose(f);
}

void lyla_pen_place(double x, double y, double w, double h, int32_t sheet) { (void)x; (void)y; (void)w; (void)h; (void)sheet; }
void lyla_pen_hide(void) {}
void lyla_pen_write(const uint8_t *text, size_t length, const uint8_t *hint, size_t hint_length) { (void)text; (void)length; (void)hint; (void)hint_length; }
void lyla_pen_focus(void) {}
void lyla_pen_leave(void) {}
void lyla_pen_mark(int32_t mark) { (void)mark; }
int64_t lyla_pen_changed(void) { return -1; }
void lyla_pen_read(uint8_t *into, size_t length) { (void)into; (void)length; }
int32_t lyla_pen_sent(void) { return 0; }
double lyla_pen_height(void) { return 0; }
