#include "session.h"

/* Windows Terminal Services session of the signed-in desktop.
 *
 * This is not a Remote Desktop share and not the service process.
 * Session 0 is where services run, so it is skipped. The value is
 * the first WTSActive session after that: the console user, or an
 * active Remote Desktop login. Callers pass it to WTSQueryUserToken
 * and start a program on that user's desktop. 0xFFFFFFFF means the
 * list could not be read, or nobody is signed in.
 */
DWORD
argus_active_session(void)
{
	PWTS_SESSION_INFOW info = NULL;
	DWORD count = 0;
	DWORD session = 0xFFFFFFFF;
	DWORD i;

	if (!WTSEnumerateSessionsW(WTS_CURRENT_SERVER_HANDLE, 0, 1, &info, &count)) {
		return 0xFFFFFFFF;
	}
	for (i = 0; i < count; i++) {
		if (info[i].State != WTSActive || info[i].SessionId == 0) {
			continue;
		}
		session = info[i].SessionId;
		break;
	}
	WTSFreeMemory(info);
	return session;
}
