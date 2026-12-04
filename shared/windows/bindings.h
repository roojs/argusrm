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

/* The service process sits in the Service Control Manager's job.
 * That job kills every child when the service stops. An installer
 * has to outlive that stop so it can start the service again.
 * PROC_THREAD_ATTRIBUTE_JOB_LIST replaces the inherited job list,
 * so this process is only in the caller's job. */
#ifndef PROC_THREAD_ATTRIBUTE_JOB_LIST
#define PROC_THREAD_ATTRIBUTE_JOB_LIST \
	ProcThreadAttributeValue(13, FALSE, TRUE, FALSE)
#endif

static inline BOOL argus_create_in_job(HANDLE job, const wchar_t *app,
	wchar_t *command, void *env, const wchar_t *cwd, STARTUPINFOW *startup,
	DWORD flags, PROCESS_INFORMATION *info)
{
	SIZE_T bytes = 0;
	LPPROC_THREAD_ATTRIBUTE_LIST list;
	STARTUPINFOEXW ex;
	BOOL ok;
	DWORD err;

	if (!SetHandleInformation(job, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT)) {
		return FALSE;
	}
	InitializeProcThreadAttributeList(NULL, 1, 0, &bytes);
	list = (LPPROC_THREAD_ATTRIBUTE_LIST) HeapAlloc(GetProcessHeap(), 0, bytes);
	if (list == NULL) {
		return FALSE;
	}
	if (!InitializeProcThreadAttributeList(list, 1, 0, &bytes)) {
		err = GetLastError();
		HeapFree(GetProcessHeap(), 0, list);
		SetLastError(err);
		return FALSE;
	}
	if (!UpdateProcThreadAttribute(list, 0, PROC_THREAD_ATTRIBUTE_JOB_LIST,
			&job, sizeof(HANDLE), NULL, NULL)) {
		err = GetLastError();
		DeleteProcThreadAttributeList(list);
		HeapFree(GetProcessHeap(), 0, list);
		SetLastError(err);
		return FALSE;
	}
	ZeroMemory(&ex, sizeof(ex));
	ex.StartupInfo = *startup;
	ex.StartupInfo.cb = sizeof(ex);
	ex.lpAttributeList = list;
	ok = CreateProcessW(app, command, NULL, NULL, TRUE,
		flags | EXTENDED_STARTUPINFO_PRESENT, env, cwd, &ex.StartupInfo, info);
	err = GetLastError();
	DeleteProcThreadAttributeList(list);
	HeapFree(GetProcessHeap(), 0, list);
	if (!ok) {
		SetLastError(err);
	}
	return ok;
}

/* string16 has no index operator. This reads one UTF-16 unit. */
static inline unsigned short argus_wide_at(const wchar_t *text, size_t index)
{
	return (unsigned short) text[index];
}

#endif
