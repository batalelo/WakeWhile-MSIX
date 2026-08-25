#ifndef WAKEWHILE_LOGFILE_H
#define WAKEWHILE_LOGFILE_H

/* A plain text log written next to the executable, so that "why is my
   machine still awake" has an answer you can read rather than guess at.

   Opened shared, so it can be tailed while WakeWhile is running. */

#include "wincompat.h"

void log_open(void);
void log_close(void);

/* Where the file was asked for. Empty if it could not be opened -- a
   read-only folder, most likely. */
const WCHAR *log_path(void);

/* Where it actually is. Inside an MSIX package these differ: Windows
   redirects writes to %LOCALAPPDATA% into the package own store, several
   folders deeper than anyone would look. */
const WCHAR *log_real_path(void);

/* Opens that folder with the file selected. */
void log_reveal(void);

/* One timestamped line. `text` is ASCII; use log_linew for anything that may
   contain an app title. */
void log_line(const char *text);
void log_linew(const char *prefix, const WCHAR *text);

#endif
