#include "datapath.h"
#include "config.h"

#ifndef APPMODEL_ERROR_NO_PACKAGE
#define APPMODEL_ERROR_NO_PACKAGE 15700L
#endif

typedef LONG (WINAPI *PFN_GetCurrentPackageFullName)(UINT32 *, PWSTR);

static int append(WCHAR *out, int at, const WCHAR *s)
{
    while (*s && at < MAX_PATH - 1) out[at++] = *s++;
    out[at] = 0;
    return at;
}

int datapath_is_packaged(void)
{
    /* Cached: the answer cannot change while the process lives, and this is
       asked once per file rather than once ever. */
    static int known = -1;
    HMODULE k;
    PFN_GetCurrentPackageFullName f;
    UINT32 len = 0;

    if (known >= 0) return known;

    /* Resolved at run time rather than imported, so the executable still
       loads on a Windows that predates app packages. */
    k = GetModuleHandleW(L"kernel32.dll");
    f = k ? (PFN_GetCurrentPackageFullName)
                GetProcAddress(k, "GetCurrentPackageFullName") : 0;

    known = f ? (f(&len, 0) != APPMODEL_ERROR_NO_PACKAGE) : 0;
    return known;
}

/* The folder holding the executable, with the trailing separator kept.
   Returns 0 if it cannot be worked out. */
static int exe_folder(WCHAR *out)
{
    int i, cut = -1;

    out[0] = 0;
    if (!GetModuleFileNameW(0, out, MAX_PATH)) return 0;

    for (i = 0; out[i]; i++)
        if (out[i] == '\\' || out[i] == '/') cut = i;
    if (cut < 0) { out[0] = 0; return 0; }

    out[cut + 1] = 0;
    return cut + 1;
}

/* %LOCALAPPDATA%\WakeWhile\, created if missing. Returns 0 if the variable is
   not set, which should not happen but is not worth crashing over. */
static int local_folder(WCHAR *out)
{
    int at = (int)GetEnvironmentVariableW(L"LOCALAPPDATA", out, MAX_PATH);
    if (at <= 0 || at >= MAX_PATH - 24) { out[0] = 0; return 0; }

    at = append(out, at, L"\\");
    at = append(out, at, CFG_APP_NAME);

    /* Fails harmlessly when it already exists, which is the usual case. */
    CreateDirectoryW(out, 0);

    return append(out, at, L"\\");
}

void datapath_for(WCHAR *out, const WCHAR *name)
{
    int at = 0;

    if (datapath_is_packaged()) at = local_folder(out);
    if (at == 0) at = exe_folder(out);
    if (at == 0) { out[0] = 0; return; }

    append(out, at, name);
}
