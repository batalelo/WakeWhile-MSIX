/* Where the log and the settings end up.

   This matters because the same binary has to work two ways. Run normally it
   writes beside itself, which is what makes a single portable file a single
   portable file. Run from inside an MSIX package the install folder is
   read-only and the same writes have to land in the local app data folder
   instead. Getting that wrong means a packaged build cannot save its settings
   and cannot write the log people are told to read.

   The packaged branch cannot be reached by running this test normally, so it
   is exercised directly. Including the .c gives access to the two folder
   helpers, the same way test_activity.c reaches into the pure modules.

   Built and run by build.cmd. */

#include <stdio.h>
#include "../src/datapath.c"

static int failures = 0;
static int checks = 0;

static void check(int ok, const char *what)
{
    checks++;
    if (!ok) { failures++; printf("  FAIL  %s\n", what); }
}

static int wlen(const WCHAR *s) { int i = 0; while (s[i]) i++; return i; }

static int ends_with(const WCHAR *s, const WCHAR *tail)
{
    int n = wlen(s), m = wlen(tail), i;
    if (m > n) return 0;
    for (i = 0; i < m; i++) if (s[n - m + i] != tail[i]) return 0;
    return 1;
}

static int contains(const WCHAR *s, const WCHAR *needle)
{
    int n = wlen(s), m = wlen(needle), i, j;
    for (i = 0; i + m <= n; i++) {
        for (j = 0; j < m && s[i + j] == needle[j]; j++) ;
        if (j == m) return 1;
    }
    return 0;
}

/* Unpackaged, which is how the released executable runs: beside itself. */
static void test_beside_the_executable(void)
{
    WCHAR path[MAX_PATH];
    WCHAR exe[MAX_PATH];
    int at;

    check(!datapath_is_packaged(),
          "a plain executable does not report itself as packaged");

    datapath_for(path, L"WakeWhile.log");
    check(path[0] != 0, "a path comes back");
    check(ends_with(path, L"\\WakeWhile.log"), "and it ends with the filename");

    at = exe_folder(exe);
    check(at > 0, "the executable's own folder resolves");
    check(contains(path, exe), "and the file sits inside it");

    /* Nothing should have been redirected while unpackaged. */
    check(!contains(path, L"\\AppData\\Local\\WakeWhile\\"),
          "an unpackaged build does not wander off into app data");
}

/* The packaged branch. datapath_for would not take it while running loose,
   so the folder helper is called on its own. */
static void test_the_packaged_folder(void)
{
    WCHAR folder[MAX_PATH];
    int at = local_folder(folder);

    check(at > 0, "the local app data folder resolves");
    check(ends_with(folder, L"\\WakeWhile\\"),
          "it is a WakeWhile folder with a trailing separator");
    check(contains(folder, L"AppData"), "and it really is under app data");

    /* local_folder creates it, because a packaged first run has nowhere to
       write otherwise. */
    check(GetFileAttributesW(folder) != INVALID_FILE_ATTRIBUTES,
          "and it exists afterwards, so a first run has somewhere to write");

    {
        /* A full path built on it must be usable, not just plausible. */
        WCHAR file[MAX_PATH];
        HANDLE h;
        int i = 0, j = at;
        const WCHAR *name = L"selftest.tmp";
        for (i = 0; i < at; i++) file[i] = folder[i];
        while (*name && j < MAX_PATH - 1) file[j++] = *name++;
        file[j] = 0;

        h = CreateFileW(file, GENERIC_WRITE, 0, 0, CREATE_ALWAYS,
                        FILE_ATTRIBUTE_NORMAL, 0);
        check(h != INVALID_HANDLE_VALUE, "and a file can actually be created there");
        if (h != INVALID_HANDLE_VALUE) { CloseHandle(h); DeleteFileW(file); }
    }
}

/* MAX_PATH is not generous and the folder name is not the only thing on the
   end of it. */
static void test_a_silly_name_cannot_overrun(void)
{
    WCHAR path[MAX_PATH];
    WCHAR huge[MAX_PATH + 64];
    int i;

    for (i = 0; i < MAX_PATH + 60; i++) huge[i] = 'x';
    huge[MAX_PATH + 60] = 0;

    datapath_for(path, huge);
    check(wlen(path) < MAX_PATH, "an absurd filename is truncated, not overrun");
}

int main(void)
{
    printf("test_datapath\n");

    test_beside_the_executable();
    test_the_packaged_folder();
    test_a_silly_name_cannot_overrun();

    if (failures) {
        printf("\n%d of %d checks FAILED\n", failures, checks);
        return 1;
    }
    printf("%d checks passed\n", checks);
    return 0;
}
