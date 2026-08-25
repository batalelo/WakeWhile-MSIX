#include "logfile.h"
#include "datapath.h"
#include "wincompat.h"
#include "config.h"

static HANDLE g_file = INVALID_HANDLE_VALUE;
static WCHAR  g_path[MAX_PATH];
static int    g_failed;

static int alen(const char *s)
{
    int i = 0;
    while (s[i]) i++;
    return i;
}

static void raw(const char *s, int n)
{
    DWORD written;
    if (g_file == INVALID_HANDLE_VALUE) return;
    WriteFile(g_file, s, (DWORD)n, &written, 0);
}

/* Beside the executable, or in the local app data folder when packaged --
   datapath.c decides which. */
static void build_path(void)
{
    datapath_for(g_path, CFG_LOG_NAME);
}

static void stamp(void)
{
    SYSTEMTIME t;
    char buf[32];
    GetLocalTime(&t);
    wsprintfA(buf, "%04u-%02u-%02u %02u:%02u:%02u  ",
              t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond);
    raw(buf, alen(buf));
}

void log_open(void)
{
    LARGE_INTEGER end;

    if (g_file != INVALID_HANDLE_VALUE || g_failed) return;

    build_path();
    if (!g_path[0]) { g_failed = 1; return; }

    g_file = CreateFileW(g_path, FILE_APPEND_DATA,
                         FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                         0, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if (g_file == INVALID_HANDLE_VALUE) { g_failed = 1; return; }

    /* One line a second adds up. Past the cap, start the file again rather
       than let it grow without limit. */
    end.QuadPart = 0;
    if (SetFilePointerEx(g_file, end, &end, FILE_END) &&
        end.QuadPart > CFG_LOG_MAX_BYTES) {
        CloseHandle(g_file);
        g_file = CreateFileW(g_path, GENERIC_WRITE,
                             FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                             0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
        if (g_file == INVALID_HANDLE_VALUE) { g_failed = 1; return; }
        end.QuadPart = 0;
        raw("(log restarted: the previous one reached the size limit)\r\n", 57);
    }

    /* App titles go in here, and they are not all ASCII. Without the mark,
       Notepad and PowerShell read the file as the local codepage and every
       non-Latin title comes out as mojibake. */
    if (end.QuadPart == 0) raw("\xEF\xBB\xBF", 3);
}

void log_close(void)
{
    if (g_file == INVALID_HANDLE_VALUE) return;
    CloseHandle(g_file);
    g_file = INVALID_HANDLE_VALUE;
}

const WCHAR *log_path(void)
{
    return g_failed ? L"" : g_path;
}

/* The path the file really has on disk, which is not always the one it was
   opened with.

   Inside an MSIX package Windows quietly redirects writes to
   %LOCALAPPDATA% into the package's own store, so a program that asked for
   %LOCALAPPDATA%\WakeWhile\WakeWhile.log ends up with a file several folders
   deeper that nobody would ever think to look in. Asking the open handle
   where it actually is settles the question either way.

   The answer comes back with a \\?\ prefix, which Explorer will not accept,
   so it is trimmed. */
const WCHAR *log_real_path(void)
{
    static WCHAR real[MAX_PATH * 2];
    typedef DWORD (WINAPI *PFN)(HANDLE, LPWSTR, DWORD, DWORD);
    HMODULE k;
    PFN f;
    DWORD n;
    int i;

    if (g_failed || g_file == INVALID_HANDLE_VALUE) return log_path();

    k = GetModuleHandleW(L"kernel32.dll");
    f = k ? (PFN)GetProcAddress(k, "GetFinalPathNameByHandleW") : 0;
    if (!f) return log_path();

    n = f(g_file, real, MAX_PATH * 2 - 1, 0 /* FILE_NAME_NORMALIZED | VOLUME_NAME_DOS */);
    if (n == 0 || n >= MAX_PATH * 2) return log_path();
    real[n] = 0;

    if (real[0] == '\\' && real[1] == '\\' && real[2] == '?' && real[3] == '\\') {
        for (i = 0; real[i + 4]; i++) real[i] = real[i + 4];
        real[i] = 0;
    }
    return real;
}

/* Opens the folder the log is in, with the file selected. Explorer runs
   outside the package container, so it has to be given the real path. */
void log_reveal(void)
{
    WCHAR arg[MAX_PATH * 2 + 16];
    const WCHAR *p = log_real_path();
    int i = 0, j;

    if (!p[0]) return;

    arg[i++] = '/'; arg[i++] = 's'; arg[i++] = 'e'; arg[i++] = 'l';
    arg[i++] = 'e'; arg[i++] = 'c'; arg[i++] = 't'; arg[i++] = ',';
    arg[i++] = '"';
    for (j = 0; p[j] && i < MAX_PATH * 2 + 12; j++) arg[i++] = p[j];
    arg[i++] = '"';
    arg[i] = 0;

    ShellExecuteW(0, L"open", L"explorer.exe", arg, 0, SW_SHOWNORMAL);
}

void log_line(const char *text)
{
    if (g_file == INVALID_HANDLE_VALUE) return;
    stamp();
    raw(text, alen(text));
    raw("\r\n", 2);
}

void log_linew(const char *prefix, const WCHAR *text)
{
    char utf8[512];
    int n;

    if (g_file == INVALID_HANDLE_VALUE) return;

    stamp();
    raw(prefix, alen(prefix));

    n = WideCharToMultiByte(CP_UTF8, 0, text, -1, utf8, sizeof utf8, 0, 0);
    if (n > 1) raw(utf8, n - 1);   /* n counts the terminator */

    raw("\r\n", 2);
}
