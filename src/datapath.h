#ifndef WAKEWHILE_DATAPATH_H
#define WAKEWHILE_DATAPATH_H

#include "wincompat.h"

/* Where the log and the settings live.

   Beside the executable normally, which is the whole point of a single
   portable file: everything it leaves behind sits next to it and deleting the
   file is the uninstall.

   An MSIX package breaks that assumption. The install folder is read-only, so
   when the same binary is running packaged those writes have to go somewhere
   else, and %LOCALAPPDATA%\WakeWhile is where the platform expects them. The
   program decides at run time rather than at build time, so one executable
   serves both cases. */

/* Fills `out` (MAX_PATH) with the full path for a file called `name`,
   creating the containing folder if it does not exist. */
void datapath_for(WCHAR *out, const WCHAR *name);

/* Whether this process is running from inside an app package. */
int datapath_is_packaged(void);

#endif
