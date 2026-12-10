#include "controller-credential.h"

#include <windows.h>
#include <wincrypt.h>
#include <glib.h>

static const wchar_t KEY_PATH[] = L"Software\\roojs\\ArgusController\\credentials";

/* wchar_t is UTF-16 in this build. g_utf8_to_utf16 is the conversion the agent already calls. */
static wchar_t *
name_wide(const char *name)
{
	if (name == NULL || name[0] == '\0') {
		return NULL;
	}
	return (wchar_t *) g_utf8_to_utf16(name, -1, NULL, NULL, NULL);
}

uint32_t
argus_controller_credential_load(const char *name, char **json)
{
	wchar_t *value;
	HKEY key;
	LONG st;
	DWORD type;
	DWORD cb;
	BYTE *blob;
	DATA_BLOB enc;
	DATA_BLOB plain;

	if (json == NULL) {
		return ERROR_INVALID_PARAMETER;
	}
	*json = g_strdup("");
	value = name_wide(name);
	if (value == NULL) {
		return ERROR_INVALID_PARAMETER;
	}
	st = RegOpenKeyExW(HKEY_CURRENT_USER, KEY_PATH, 0, KEY_READ, &key);
	if (st == ERROR_FILE_NOT_FOUND) {
		g_free(value);
		return 0;
	}
	if (st != ERROR_SUCCESS) {
		g_free(value);
		return (uint32_t) st;
	}
	cb = 0;
	type = 0;
	st = RegGetValueW(key, NULL, value, RRF_RT_REG_BINARY, &type, NULL, &cb);
	if (st == ERROR_FILE_NOT_FOUND) {
		RegCloseKey(key);
		g_free(value);
		return 0;
	}
	if (st != ERROR_SUCCESS) {
		RegCloseKey(key);
		g_free(value);
		return (uint32_t) st;
	}
	blob = g_try_malloc(cb == 0 ? 1 : cb);
	if (blob == NULL) {
		RegCloseKey(key);
		g_free(value);
		return ERROR_NOT_ENOUGH_MEMORY;
	}
	st = RegGetValueW(key, NULL, value, RRF_RT_REG_BINARY, &type, blob, &cb);
	RegCloseKey(key);
	g_free(value);
	if (st != ERROR_SUCCESS) {
		g_free(blob);
		return (uint32_t) st;
	}
	enc.pbData = blob;
	enc.cbData = cb;
	plain.pbData = NULL;
	plain.cbData = 0;
	if (!CryptUnprotectData(&enc, NULL, NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &plain)) {
		g_free(blob);
		return GetLastError();
	}
	g_free(blob);
	g_free(*json);
	*json = g_strndup((const char *) plain.pbData, plain.cbData);
	SecureZeroMemory(plain.pbData, plain.cbData);
	LocalFree(plain.pbData);
	if (*json == NULL) {
		*json = g_strdup("");
		return ERROR_NOT_ENOUGH_MEMORY;
	}
	return 0;
}

uint32_t
argus_controller_credential_store(const char *name, const char *json)
{
	wchar_t *value;
	HKEY key;
	LONG st;
	DATA_BLOB in;
	DATA_BLOB out;
	DWORD cb;

	value = name_wide(name);
	if (value == NULL || json == NULL) {
		g_free(value);
		return ERROR_INVALID_PARAMETER;
	}
	cb = (DWORD) strlen(json);
	in.pbData = (BYTE *) json;
	in.cbData = cb;
	out.pbData = NULL;
	out.cbData = 0;
	if (!CryptProtectData(&in, L"Argus controller certificate", NULL, NULL, NULL,
			CRYPTPROTECT_UI_FORBIDDEN, &out)) {
		g_free(value);
		return GetLastError();
	}
	st = RegCreateKeyExW(HKEY_CURRENT_USER, KEY_PATH, 0, NULL, REG_OPTION_NON_VOLATILE,
		KEY_SET_VALUE, NULL, &key, NULL);
	if (st != ERROR_SUCCESS) {
		SecureZeroMemory(out.pbData, out.cbData);
		LocalFree(out.pbData);
		g_free(value);
		return (uint32_t) st;
	}
	st = RegSetValueExW(key, value, 0, REG_BINARY, out.pbData, out.cbData);
	RegCloseKey(key);
	SecureZeroMemory(out.pbData, out.cbData);
	LocalFree(out.pbData);
	g_free(value);
	if (st != ERROR_SUCCESS) {
		return (uint32_t) st;
	}
	return 0;
}

uint32_t
argus_controller_credential_clear(const char *name)
{
	wchar_t *value;
	HKEY key;
	LONG st;

	value = name_wide(name);
	if (value == NULL) {
		return ERROR_INVALID_PARAMETER;
	}
	st = RegOpenKeyExW(HKEY_CURRENT_USER, KEY_PATH, 0, KEY_SET_VALUE, &key);
	if (st == ERROR_FILE_NOT_FOUND) {
		g_free(value);
		return 0;
	}
	if (st != ERROR_SUCCESS) {
		g_free(value);
		return (uint32_t) st;
	}
	st = RegDeleteValueW(key, value);
	RegCloseKey(key);
	g_free(value);
	if (st == ERROR_FILE_NOT_FOUND) {
		return 0;
	}
	if (st != ERROR_SUCCESS) {
		return (uint32_t) st;
	}
	return 0;
}
