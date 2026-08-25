/* Renders the MSIX package logos.

   An app package wants a fixed set of tile and icon sizes, at several display
   scales each. They all come from the same src/icon.c the program draws its
   own window icon with, so the Store listing and the running program cannot
   drift apart the way hand-exported assets always do.

   Square tiles get the eye centred and sized to the tile. The wide tile gets
   the same mark at the tile's height, centred horizontally.

   Writes 24-bit BMPs into the given folder; build-msix.cmd converts them to
   PNG, which is the only format the package format accepts.

       makeassets <output-folder>

   Not part of the shipped executable. */

#include <stdio.h>
#include "../src/icon.c"

#define MAXDIM 1100

static unsigned char sheet[MAXDIM][MAXDIM][3];

/* The package logos sit on the user's accent colour in the Start menu, so the
   background is left transparent-looking by painting the same near-black the
   manifest declares. A solid colour keeps every scale identical. */
#define BG_R 0x1F
#define BG_G 0x1F
#define BG_B 0x1F

static void fill(int w, int h)
{
    int x, y;
    for (y = 0; y < h; y++)
        for (x = 0; x < w; x++) {
            sheet[y][x][0] = BG_B;
            sheet[y][x][1] = BG_G;
            sheet[y][x][2] = BG_R;
        }
}

/* Composites the premultiplied mark at (x0, y0). */
static void blit(int x0, int y0, int size, int w, int h)
{
    static unsigned char px[MAXDIM * MAXDIM * 4];
    int x, y, c;

    icon_render(px, size, ICON_BRAND, 1);

    for (y = 0; y < size; y++)
        for (x = 0; x < size; x++) {
            unsigned char *p = px + ((size_t)y * size + x) * 4;
            int a = p[3];
            int dx = x0 + x, dy = y0 + y;
            if (dx < 0 || dx >= w || dy < 0 || dy >= h) continue;
            for (c = 0; c < 3; c++)
                sheet[dy][dx][c] =
                    (unsigned char)(p[c] + (sheet[dy][dx][c] * (255 - a)) / 255);
        }
}

static int write_bmp(const char *path, int w, int h)
{
    FILE *f = fopen(path, "wb");
    int stride = (w * 3 + 3) & ~3;
    int y, x;
    unsigned char pad[3] = {0, 0, 0};
    unsigned int v;

    if (!f) return 0;

    fwrite("BM", 1, 2, f);
    v = 14 + 40 + stride * h;    fwrite(&v, 4, 1, f);
    v = 0;                       fwrite(&v, 4, 1, f);
    v = 14 + 40;                 fwrite(&v, 4, 1, f);
    v = 40;                      fwrite(&v, 4, 1, f);
    v = (unsigned)w;             fwrite(&v, 4, 1, f);
    v = (unsigned)h;             fwrite(&v, 4, 1, f);
    v = 1 | (24 << 16);          fwrite(&v, 4, 1, f);
    v = 0;                       fwrite(&v, 4, 1, f);
    v = (unsigned)(stride * h);  fwrite(&v, 4, 1, f);
    v = 2835; fwrite(&v, 4, 1, f); fwrite(&v, 4, 1, f);
    v = 0; fwrite(&v, 4, 1, f);  fwrite(&v, 4, 1, f);

    for (y = h - 1; y >= 0; y--) {
        for (x = 0; x < w; x++) fwrite(sheet[y][x], 1, 3, f);
        fwrite(pad, 1, stride - w * 3, f);
    }
    fclose(f);
    return 1;
}

/* One asset: a canvas w x h with the mark drawn `fraction` percent of the
   shorter side, centred. */
static int emit(const char *folder, const char *name, int w, int h,
                int fraction)
{
    char path[512];
    int shorter = (w < h) ? w : h;
    int size = shorter * fraction / 100;
    if (size < 8) size = 8;
    if (size > MAXDIM) size = MAXDIM;

    fill(w, h);
    blit((w - size) / 2, (h - size) / 2, size, w, h);

    wsprintfA(path, "%s\\%s.bmp", folder, name);
    if (!write_bmp(path, w, h)) { printf("  cannot write %s\n", path); return 0; }
    printf("  %-34s %4d x %-4d\n", name, w, h);
    return 1;
}

int main(int argc, char **argv)
{
    const char *out;
    int ok = 1;

    if (argc < 2) { printf("usage: makeassets <output-folder>\n"); return 2; }
    out = argv[1];

    printf("rendering package assets into %s\n", out);

    /* The small tile and the taskbar/list icon carry the mark large, because
       at 44 px there is no room for margin. The bigger tiles need the
       breathing space the Store design guidance asks for. */
    ok &= emit(out, "Square44x44Logo.scale-100", 44, 44, 88);
    ok &= emit(out, "Square44x44Logo.scale-200", 88, 88, 88);
    ok &= emit(out, "Square44x44Logo.scale-400", 176, 176, 88);
    ok &= emit(out, "Square44x44Logo.targetsize-16", 16, 16, 100);
    ok &= emit(out, "Square44x44Logo.targetsize-24", 24, 24, 96);
    ok &= emit(out, "Square44x44Logo.targetsize-32", 32, 32, 92);
    ok &= emit(out, "Square44x44Logo.targetsize-48", 48, 48, 88);
    ok &= emit(out, "Square44x44Logo.targetsize-256", 256, 256, 80);

    ok &= emit(out, "Square71x71Logo.scale-100", 71, 71, 70);
    ok &= emit(out, "Square71x71Logo.scale-200", 142, 142, 70);

    ok &= emit(out, "Square150x150Logo.scale-100", 150, 150, 60);
    ok &= emit(out, "Square150x150Logo.scale-200", 300, 300, 60);
    ok &= emit(out, "Square150x150Logo.scale-400", 600, 600, 60);

    ok &= emit(out, "Square310x310Logo.scale-100", 310, 310, 55);
    ok &= emit(out, "Square310x310Logo.scale-200", 620, 620, 55);

    ok &= emit(out, "Wide310x150Logo.scale-100", 310, 150, 60);
    ok &= emit(out, "Wide310x150Logo.scale-200", 620, 300, 60);

    ok &= emit(out, "StoreLogo.scale-100", 50, 50, 84);
    ok &= emit(out, "StoreLogo.scale-200", 100, 100, 84);

    ok &= emit(out, "SplashScreen.scale-100", 620, 300, 40);

    /* The Store listing wants its own set, separate from the package. The
       three tile icons are just the mark at those sizes, so they come from
       here; the poster and hero art are composed from Mark-1000 by
       tools/make-store-assets.ps1, which can lay out type and GDI cannot. */
    ok &= emit(out, "StoreTile-300", 300, 300, 62);
    ok &= emit(out, "StoreTile-150", 150, 150, 62);
    ok &= emit(out, "StoreTile-71",   71,  71, 70);
    ok &= emit(out, "Mark-1000",    1000, 1000, 100);

    if (!ok) { printf("some assets failed\n"); return 1; }
    printf("done\n");
    return 0;
}
