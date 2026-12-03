#ifndef ARGUS_WIN_SESSION_H
#define ARGUS_WIN_SESSION_H

#include "win32.h"

/* Windows Terminal Services session of the signed-in desktop.
 *
 * Session 0 is the service session and is skipped. The return is
 * the first WTSActive session after that, or 0xFFFFFFFF when nobody
 * is signed in. See session.c.
 */
DWORD argus_active_session(void);

#endif
