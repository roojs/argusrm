/* Include order for the Windows binding. No program logic.
 * Tray headers match Snappr src/Win32/win32.h. winsvc.h and
 * wtsapi32.h are the service additions. winevt.h follows
 * windows.h. It uses those types.
 */
#ifndef ARGUS_WIN32_H
#define ARGUS_WIN32_H

#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0601
#endif
#ifndef _WIN32_IE
#define _WIN32_IE 0x0601
#endif

#include <windows.h>
#include <winsvc.h>
#include <shellapi.h>
#include <commctrl.h>
#include <psapi.h>
#include <wtsapi32.h>
#include <userenv.h>
#include <wchar.h>
#include <winevt.h>
#include <io.h>
#include <fcntl.h>

/* Vala delegates in win32.vapi. The vapi does not emit these types. */
#include <stdint.h>
typedef void *(*WintunCreateAdapter)(uint16_t *name, uint16_t *tunnel_type, void *guid);
typedef void *(*WintunOpenAdapter)(uint16_t *name);
typedef void (*WintunCloseAdapter)(void *adapter);
typedef void (*WintunGetLuid)(void *adapter, uint64_t *luid);
typedef void *(*WintunStartSession)(void *adapter, uint32_t capacity);
typedef void *(*WintunReceive)(void *session, uint32_t *size);
typedef void (*WintunRelease)(void *session, void *packet);
typedef void *(*WintunAllocSend)(void *session, uint32_t size);
typedef void (*WintunSend)(void *session, void *packet);
typedef void *(*WintunWait)(void *session);

#endif
