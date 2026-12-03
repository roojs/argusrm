/* Argus helpers for the shared Windows code. Not Win32 API.
 * Macros and pointer widths Vala cannot call directly.
 */
#ifndef ARGUS_WIN_BINDINGS_H
#define ARGUS_WIN_BINDINGS_H

#include "win32.h"

/* INVALID_HANDLE_VALUE is a macro. Vala needs a real function. */
static inline HANDLE argus_invalid_handle(void)
{
	return INVALID_HANDLE_VALUE;
}

/* HKEY_LOCAL_MACHINE is a macro. Vala needs a real function. */
static inline HKEY argus_hkey_local_machine(void)
{
	return HKEY_LOCAL_MACHINE;
}

/* _open_osfhandle takes intptr_t. The Vala side has a HANDLE. */
static inline int argus_open_osfhandle(HANDLE handle, int flags)
{
	return _open_osfhandle((intptr_t) handle, flags);
}

/* A program the installer starts is not part of the install task.
 * Basic limit information is rejected with error 87. Extended accepts
 * silent breakaway after the completion port is set. */
static inline BOOL argus_job_breakaway(HANDLE job)
{
	JOBOBJECT_EXTENDED_LIMIT_INFORMATION info;
	ZeroMemory(&info, sizeof(info));
	info.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_SILENT_BREAKAWAY_OK;
	return SetInformationJobObject(job, JobObjectExtendedLimitInformation,
		&info, sizeof(info));
}

/* string16 has no index operator. This reads one UTF-16 unit. */
static inline unsigned short argus_wide_at(const wchar_t *text, size_t index)
{
	return (unsigned short) text[index];
}

#endif
