# Windows controller build — certificate storage blocker

**Status:** ✔️

### User decisions required

- None. FreeRDP stays out. The credential PEM store is in the first change. Turning the Windows controller build on is the existing config set (`-D WINDOWS`, `win32` vapi).

### User reported

- 🔷 Field rollout today assumes a phone (Android controller) or carrying installers machine-by-machine. A **Windows laptop running the controller** is the simpler on-site workflow: install agents, read the PIN on one console machine, complete pin sync without juggling a phone through the firewall.
- 🔷 Alternatives (VPN tablet, shouting the PIN across the room) are workable but awkward. **Windows controller packaging is treated as critical** for bulk Windows agent deployment.
- 🔷 The Windows path must **not** leave client TLS material in **cleartext on disk** where another local user (or a casual file browse) can copy PEMs and impersonate the controller — same intent as **libsecret** on Linux, not Android-style credential JSON.
- 🔷 FreeRDP stays out. Do the credential PEM store straight away. Skipping it is pointless. Getting the controller build up is the config set, and that is trivial.
- 🔷 Leave Take control on Windows. Compile a placeholder `Tab.Rdp` and call its methods. Do not `#if` the button or the window page out.
- 🔷 `controller/SQT/Server.vala` is already a splatter of platform branches. Split it into a Linux file, an Android file, and a Windows file. Do not add another `#if` to that class.
- 🚫 **Blocker:** Linux stores controller client TLS material in **libsecret** (`org.roojs.ArgusController`). There is **no Windows equivalent** wired into the controller yet.

### Success scenario

- Installer or portable build installs **`argusrm-controller`** (GTK) on Windows 10/11.
- Operator runs bootstrap, pairs to the management server (PIN / browse), and **survives restart** with saved credentials.
- Operator registers Windows agents (tray installer + PIN) from the same laptop without an Android device or VPN-only workaround.
- Saved controller PEMs on Windows are **opaque to other users** (Credential Manager or DPAPI), not plain `.json` under the profile.

### Current behavior (code)

- [`controller/meson.build`](../../controller/meson.build) line 35: *"The Windows installer is the agent. FreeRDP is the controller picture."* — **no Windows controller target** in CI/packaging (agent has [`packaging/windows/argusrm-agent.nsi`](../../packaging/windows/argusrm-agent.nsi)).
- [`controller/SQT/Server.vala`](../../controller/SQT/Server.vala):
  - **Linux:** `Secret.password_*` with schema `org.roojs.ArgusController`; JSON blob via `Json.gobject_to_data` / `from_data`.
  - **Android:** `%config%/argusrm/credentials/{name}.json` (`0600`).
  - **Else:** `load_certificates`, `store_certificates`, and `clear_registration` throw *"controller certificates are not supported on this platform"*.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala): registration finish and `check()` credential paths are **`#if LINUX`** (libsecret) with the same non-Linux gap Android work closed via credential files — **Windows would hit the same wall** until `Server` (+ any Bootstrap stores) gain a `WINDOWS` branch.
- **Agent precedent (not shared with controller today):** [`agent/SQT/Server.vala`](../../agent/SQT/Server.vala) keeps PEMs on disk under `data_dir` and on Win32 calls `OLLMrpc.Transport.Cert.ensure()` after write — service-oriented paths, not the per-user controller keyring model.

### Scope beyond the blocker (not exhaustive)

| Area | Linux / Android today | Windows gap |
|------|------------------------|-------------|
| Credential PEMs | libsecret or JSON file (Android) | DPAPI for the current user. Ciphertext in that user's registry. No PEM file |
| Meson / `-D WINDOWS` | N/A | Trivial. Same config set as the agent: `-D WINDOWS` and `win32` vapi. Enable `subdir('controller')` |
| Remote desktop viewer | FreeRDP linked | FreeRDP sources stay out. Windows compiles a placeholder `Tab.Rdp`. Take control still calls it |
| Local registration / pkexec | Linux Bootstrap | N/A on Windows (remote PIN only) |
| Packaging | APK / `.deb` | No controller NSIS |

### Proposed fix (phased)

#### ✔️ Phase 1 — Credential PEM store, and the config set

The payload is the same JSON Linux puts in libsecret. Windows encrypts it with DPAPI for the current user (`CryptProtectData` / `CryptUnprotectData`, no `CRYPTPROTECT_LOCAL_MACHINE`) and keeps the ciphertext in `HKCU\Software\roojs\ArgusController\credentials`, one value per server name.

Credential Manager is not the store. A generic credential blob is at most 2560 bytes (`CRED_MAX_CREDENTIAL_BLOB_SIZE`). The private key, client certificate, and CA together are larger than that.

There is no PEM file and no JSON file. Another interactive user cannot read this user's HKCU, and cannot decrypt the blob without this user's DPAPI key.

FreeRDP stays out of the Windows target. Take control stays. Windows compiles a placeholder `Tab.Rdp`, and the button calls that. `Window.vala` and the machine page are unchanged. The build flags are the agent config set: `-D WINDOWS` and the `win32` vapi.

`controller/SQT/Server.vala` is deleted. Linux, Android, and Windows each compile their own `Server` class. One file is in the target. There is no `#if` inside it.

##### 1. `win32/controller-credential.h` and `win32/controller-credential.c` — DPAPI registry store

- Why: Vala should not own `DATA_BLOB` or `LocalFree`. One C shim loads, stores, and clears the blob.
- Where: new files. Not added to `win32_c_sources`. The agent must not link this. The controller target compiles the `.c`.
- Depends on: nothing.

###### Add — header

```c
#ifndef ARGUS_CONTROLLER_CREDENTIAL_H
#define ARGUS_CONTROLLER_CREDENTIAL_H

#include <stdint.h>

/* Current-user DPAPI blob in HKCU\Software\roojs\ArgusController\credentials.
 * Value name is the server name. 0 is success. A missing value loads as "".
 */
uint32_t argus_controller_credential_load(const char *name, char **json);
uint32_t argus_controller_credential_store(const char *name, const char *json);
uint32_t argus_controller_credential_clear(const char *name);

#endif
```

###### Add — implementation

```c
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
```

##### 2. `win32/win32.vapi` — bind the shim

- Why: `controller/windows/Server.vala` calls the three C functions through the existing `win32` package.
- Where: end of namespace `Win32`, after `argus_rdp_share_close`.
- Depends on: §1.

###### Add — after `argus_rdp_share_close`

```vala
	[CCode (cheader_filename = "controller-credential.h")]
	public uint32 argus_controller_credential_load (string name, out string json);
	[CCode (cheader_filename = "controller-credential.h")]
	public uint32 argus_controller_credential_store (string name, string json);
	[CCode (cheader_filename = "controller-credential.h")]
	public uint32 argus_controller_credential_clear (string name);
```

##### 3. One `Server` class per platform

- Why: `controller/SQT/Server.vala` already switches Linux, Android, and the unsupported throw inside `load_certificates`, `store_certificates`, and `clear_registration`. A Windows branch would be a fourth. Each platform file is that class with the methods it has now: `query`, `load_certificates`, `store_certificates`, `clear_registration`, and `fingerprint`. No new methods. The class name stays `Argus.Controller.SQT.Server`.
- Where: delete `controller/SQT/Server.vala`. Add the three files below. Meson, the valadoc list, and the test copies follow.
- Depends on: §2 for the Windows file.

###### Remove — `controller/meson.build` common `sources` list

```meson
	'SQT/Server.vala',
```

Delete `controller/SQT/Server.vala`.

###### Add — after that `sources = files(` list closes

One platform file per build.

```meson
if host_machine.system() == 'windows'
	sources += files('windows/Server.vala')
elif host_machine.system() == 'android'
	sources += files('android/Server.vala')
else
	sources += files('linux/Server.vala')
endif
```

###### Remove — `docs/meson.build` valadoc list

```meson
  '../controller/SQT/Server.vala',
```

###### Replace with

```meson
  '../controller/linux/Server.vala',
```

Valadoc is the Linux class. The Android and Windows files are the same class name, so they stay out of that combined list.

###### Remove — `list-probe-server-vala` and `debpackages-snapshot-server-vala` in `tests/meson.build`

```meson
		input: files('../controller/SQT/Server.vala'),
		output: 'list-probe-Server.vala',
```

###### Replace with

```meson
		input: files('../controller/linux/Server.vala'),
		output: 'list-probe-Server.vala',
```

###### Remove

```meson
		input: files('../controller/SQT/Server.vala'),
		output: 'debpackages-snapshot-Server.vala',
```

###### Replace with

```meson
		input: files('../controller/linux/Server.vala'),
		output: 'debpackages-snapshot-Server.vala',
```

###### Remove — `debpackages-android-probe-server-vala` in `tests/meson.build`

```meson
		input: files('../controller/SQT/Server.vala'),
		output: 'debpackages-android-probe-Server.vala',
```

###### Replace with

```meson
		input: files('../controller/android/Server.vala'),
		output: 'debpackages-android-probe-Server.vala',
```

###### Add — `controller/linux/Server.vala`

Libsecret only. Same methods as today.

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.SQT
{
	/**
	 * Controller management-server row. PEMs live in libsecret.
	 */
	public class Server : Argus.Shared.SQT.Server
	{
		private static Secret.Schema? credential_schema;

		/**
		 * Rows in ''server'' on the controller client database.
		 */
		public static SQ.Query<Server> query(SQ.Database db)
		{
			return new SQ.Query<Server>(db, "server");
		}

		/**
		 * Load PEMs for {@link name} from libsecret.
		 */
		public override void load_certificates() throws GLib.Error
		{
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
			if (this.name == "") {
				throw new GLib.IOError.FAILED("server name is empty");
			}
			if (Server.credential_schema == null) {
				var types = new GLib.HashTable<string, Secret.SchemaAttributeType>(
					GLib.str_hash, GLib.str_equal);
				types.insert("service", Secret.SchemaAttributeType.STRING);
				types.insert("server", Secret.SchemaAttributeType.STRING);
				types.insert("name", Secret.SchemaAttributeType.STRING);
				Server.credential_schema = new Secret.Schema.newv(
					"org.roojs.ArgusController", Secret.SchemaFlags.NONE, types);
			}
			var attrs = new GLib.HashTable<string, string>(GLib.str_hash, GLib.str_equal);
			attrs.insert("service", "argusrm");
			attrs.insert("name", this.name);
			var secret = "";
			var found = Secret.password_lookupv_sync(Server.credential_schema, attrs, null);
			if (found != null) {
				secret = found;
			}
			if (secret == "") {
				return;
			}
			var stored = Json.gobject_from_data(
				typeof(Argus.Shared.SQT.Server), secret) as Argus.Shared.SQT.Server;
			if (stored == null) {
				throw new GLib.IOError.FAILED("credential JSON could not be read");
			}
			if (!stored.has_certificate) {
				throw new GLib.IOError.FAILED("certificate material is incomplete");
			}
			this.pem_private_key = stored.pem_private_key;
			this.pem_client_certificate = stored.pem_client_certificate;
			this.pem_ca_certificate = stored.pem_ca_certificate;
		}

		/**
		 * Remove stored PEMs for {@link name}.
		 */
		public override void clear_registration() throws GLib.Error
		{
			if (this.name == "") {
				this.pem_private_key = "";
				this.pem_client_certificate = "";
				this.pem_ca_certificate = "";
				return;
			}
			if (Server.credential_schema == null) {
				var types = new GLib.HashTable<string, Secret.SchemaAttributeType>(
					GLib.str_hash, GLib.str_equal);
				types.insert("service", Secret.SchemaAttributeType.STRING);
				types.insert("server", Secret.SchemaAttributeType.STRING);
				types.insert("name", Secret.SchemaAttributeType.STRING);
				Server.credential_schema = new Secret.Schema.newv(
					"org.roojs.ArgusController", Secret.SchemaFlags.NONE, types);
			}
			var attrs = new GLib.HashTable<string, string>(GLib.str_hash, GLib.str_equal);
			attrs.insert("service", "argusrm");
			attrs.insert("name", this.name);
			Secret.password_clearv_sync(Server.credential_schema, attrs, null);
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
		}

		/**
		 * Write {@link pem_*} to libsecret.
		 */
		public override void store_certificates() throws GLib.Error
		{
			var json = Json.gobject_to_data(this, null);
			if (Server.credential_schema == null) {
				var types = new GLib.HashTable<string, Secret.SchemaAttributeType>(
					GLib.str_hash, GLib.str_equal);
				types.insert("service", Secret.SchemaAttributeType.STRING);
				types.insert("server", Secret.SchemaAttributeType.STRING);
				types.insert("name", Secret.SchemaAttributeType.STRING);
				Server.credential_schema = new Secret.Schema.newv(
					"org.roojs.ArgusController", Secret.SchemaFlags.NONE, types);
			}
			var attrs = new GLib.HashTable<string, string>(GLib.str_hash, GLib.str_equal);
			attrs.insert("service", "argusrm");
			attrs.insert("name", this.name);
			Secret.password_storev_sync(Server.credential_schema, attrs,
				Secret.COLLECTION_DEFAULT, "certificate for %s".printf(this.name),
				json, null);
		}

		/**
		 * SHA-256 fingerprint of the client certificate (deregister RPC argument).
		 */
		public string fingerprint() throws GLib.Error
		{
			if (this.pem_client_certificate == "") {
				throw new GLib.IOError.FAILED("The saved server has no certificate.");
			}
			GLib.TlsCertificate cert = new GLib.TlsCertificate.from_pem(
				this.pem_client_certificate, this.pem_client_certificate.length);
			return GLib.Checksum.compute_for_data(
				GLib.ChecksumType.SHA256, cert.certificate.data);
		}
	}
}
```

###### Add — `controller/android/Server.vala`

Credential JSON file only.

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.SQT
{
	/**
	 * Controller management-server row. PEMs live in a credential file.
	 */
	public class Server : Argus.Shared.SQT.Server
	{
		/**
		 * Rows in ''server'' on the controller client database.
		 */
		public static SQ.Query<Server> query(SQ.Database db)
		{
			return new SQ.Query<Server>(db, "server");
		}

		/**
		 * Load PEMs for {@link name} from the credential file.
		 */
		public override void load_certificates() throws GLib.Error
		{
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
			if (this.name == "") {
				throw new GLib.IOError.FAILED("server name is empty");
			}
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_path = GLib.Path.build_filename(
				app.config_dir, "credentials", this.name + ".json");
			if (!GLib.FileUtils.test(cred_path, GLib.FileTest.EXISTS)) {
				return;
			}
			var secret = "";
			GLib.FileUtils.get_contents(cred_path, out secret);
			var stored = Json.gobject_from_data(
				typeof(Argus.Shared.SQT.Server), secret) as Argus.Shared.SQT.Server;
			if (stored == null) {
				throw new GLib.IOError.FAILED("credential JSON could not be read");
			}
			if (!stored.has_certificate) {
				throw new GLib.IOError.FAILED("certificate material is incomplete");
			}
			this.pem_private_key = stored.pem_private_key;
			this.pem_client_certificate = stored.pem_client_certificate;
			this.pem_ca_certificate = stored.pem_ca_certificate;
		}

		/**
		 * Remove stored PEMs for {@link name}.
		 */
		public override void clear_registration() throws GLib.Error
		{
			if (this.name == "") {
				this.pem_private_key = "";
				this.pem_client_certificate = "";
				this.pem_ca_certificate = "";
				return;
			}
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_path = GLib.Path.build_filename(
				app.config_dir, "credentials", this.name + ".json");
			if (GLib.FileUtils.test(cred_path, GLib.FileTest.EXISTS)) {
				GLib.FileUtils.remove(cred_path);
			}
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
		}

		/**
		 * Write {@link pem_*} to the credential file.
		 */
		public override void store_certificates() throws GLib.Error
		{
			var json = Json.gobject_to_data(this, null);
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_dir = GLib.Path.build_filename(app.config_dir, "credentials");
			if (GLib.DirUtils.create_with_parents(cred_dir, 0700) != 0) {
				throw new GLib.FileError.FAILED("Could not create the credentials directory");
			}
			var cred_path = GLib.Path.build_filename(cred_dir, this.name + ".json");
			GLib.FileUtils.set_contents(cred_path, json);
			GLib.FileUtils.chmod(cred_path, 0600);
		}

		/**
		 * SHA-256 fingerprint of the client certificate (deregister RPC argument).
		 */
		public string fingerprint() throws GLib.Error
		{
			if (this.pem_client_certificate == "") {
				throw new GLib.IOError.FAILED("The saved server has no certificate.");
			}
			GLib.TlsCertificate cert = new GLib.TlsCertificate.from_pem(
				this.pem_client_certificate, this.pem_client_certificate.length);
			return GLib.Checksum.compute_for_data(
				GLib.ChecksumType.SHA256, cert.certificate.data);
		}
	}
}
```

###### Add — `controller/windows/Server.vala`

DPAPI only. Calls the shim from §1.

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.SQT
{
	/**
	 * Controller management-server row. PEMs live in the current user's DPAPI store.
	 */
	public class Server : Argus.Shared.SQT.Server
	{
		/**
		 * Rows in ''server'' on the controller client database.
		 */
		public static SQ.Query<Server> query(SQ.Database db)
		{
			return new SQ.Query<Server>(db, "server");
		}

		/**
		 * Load PEMs for {@link name} from DPAPI.
		 */
		public override void load_certificates() throws GLib.Error
		{
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
			if (this.name == "") {
				throw new GLib.IOError.FAILED("server name is empty");
			}
			string secret;
			var err = Win32.argus_controller_credential_load(this.name, out secret);
			if (err != 0) {
				throw new GLib.IOError.FAILED("controller certificate could not be read (%u)".printf(err));
			}
			if (secret == "") {
				return;
			}
			var stored = Json.gobject_from_data(
				typeof(Argus.Shared.SQT.Server), secret) as Argus.Shared.SQT.Server;
			if (stored == null) {
				throw new GLib.IOError.FAILED("credential JSON could not be read");
			}
			if (!stored.has_certificate) {
				throw new GLib.IOError.FAILED("certificate material is incomplete");
			}
			this.pem_private_key = stored.pem_private_key;
			this.pem_client_certificate = stored.pem_client_certificate;
			this.pem_ca_certificate = stored.pem_ca_certificate;
		}

		/**
		 * Remove stored PEMs for {@link name}.
		 */
		public override void clear_registration() throws GLib.Error
		{
			if (this.name == "") {
				this.pem_private_key = "";
				this.pem_client_certificate = "";
				this.pem_ca_certificate = "";
				return;
			}
			var err = Win32.argus_controller_credential_clear(this.name);
			if (err != 0) {
				throw new GLib.IOError.FAILED("controller certificate could not be cleared (%u)".printf(err));
			}
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
		}

		/**
		 * Write {@link pem_*} to DPAPI.
		 */
		public override void store_certificates() throws GLib.Error
		{
			var json = Json.gobject_to_data(this, null);
			var err = Win32.argus_controller_credential_store(this.name, json);
			if (err != 0) {
				throw new GLib.IOError.FAILED("controller certificate was not stored (%u)".printf(err));
			}
		}

		/**
		 * SHA-256 fingerprint of the client certificate (deregister RPC argument).
		 */
		public string fingerprint() throws GLib.Error
		{
			if (this.pem_client_certificate == "") {
				throw new GLib.IOError.FAILED("The saved server has no certificate.");
			}
			GLib.TlsCertificate cert = new GLib.TlsCertificate.from_pem(
				this.pem_client_certificate, this.pem_client_certificate.length);
			return GLib.Checksum.compute_for_data(
				GLib.ChecksumType.SHA256, cert.certificate.data);
		}
	}
}
```

##### 4. `controller/dialog/Bootstrap.vala` — CA check on Windows

- Why: `finish_registration` compares the saved CA before `save` writes the DPAPI blob. That compare is not libsecret. Local pkexec registration stays Linux only.
- Where: the `#if LINUX` that introduces `var ca_pem` inside `finish_registration`.
- Depends on: §3.

###### Remove

```vala
#if LINUX
			var ca_pem = "";
```

###### Replace with

```vala
#if LINUX || WINDOWS
			var ca_pem = "";
```

##### 5. `controller/Application.vala` — open when GTK has a display

- Why: `DISPLAY` and `WAYLAND_DISPLAY` are how Linux says a screen is there. The controller uses them so a shell on the server, with no screen, is told to run `argusrm-controller-cli` instead of opening GTK. Windows does not set either variable. GTK there uses the Win32 display. `Gtk.init_check()` is that same question on every platform: true when a display opened, false when it did not. It does not abort the process.
- Where: `command_line`, the desktop check inside `if (deregister_name == "")`, before `Adw.init()`.
- Depends on: nothing.

###### Remove

```vala
			if (deregister_name == "") {
				var display = GLib.Environment.get_variable("DISPLAY");
				var wayland = GLib.Environment.get_variable("WAYLAND_DISPLAY");
				if ((display == null || display == "") && (wayland == null || wayland == "")) {
					command_line.printerr("Run argusrm-controller-cli on the server.\n");
					return 1;
				}
```

###### Replace with

```vala
			if (deregister_name == "") {
				if (!Gtk.init_check()) {
					command_line.printerr("Run argusrm-controller-cli on the server.\n");
					return 1;
				}
```

##### 6. `meson.build` — build the controller on Windows

- Why: the root build skips `subdir('controller')` when the host is Windows.
- Where: the comment and `if` immediately after `subdir('agent')`.
- Depends on: nothing.

###### Remove

```meson
# The Windows installer is the agent. There is no Windows controller yet.
if host_machine.system() != 'windows'
	subdir('controller')
endif
```

###### Replace with

```meson
subdir('controller')
```

##### 7. `controller/meson.build` — config set, DPAPI link, placeholder RDP

- Why: the Windows target needs `-D WINDOWS`, the `win32` vapi, `crypt32`, `advapi32`, and the shim. `Rdp/Viewer.vala`, `Rdp/Screen.vala`, and `tab/Rdp.vala` call FreeRDP and stay out. `windows/Rdp.vala` is the placeholder `Tab.Rdp` compiled instead. Leave it out of `docs/meson.build`: that valadoc list already compiles `controller/tab/Rdp.vala`, and the two classes share a name.
- Where: the FreeRDP comment, the `sources` list, and the existing `host_machine.system() == 'windows'` resource block.
- Depends on: §1, §6, and §8.

###### Remove

```meson
# The Windows installer is the agent. FreeRDP is the controller picture.
```

###### Replace with

```meson
# FreeRDP is the desktop picture. The Windows controller does not link it.
```

###### Remove — the three FreeRDP sources inside `sources = files(`

```meson
	'Rdp/Viewer.vala',
	'Rdp/Screen.vala',
	'tab/Rdp.vala',
```

###### Add — after the `sources = files(` assignment closes, before the Android `xlsxwriter` append

FreeRDP sources stay on Linux and Android.

```meson
if host_machine.system() != 'windows'
	sources += files(
		'Rdp/Viewer.vala',
		'Rdp/Screen.vala',
		'tab/Rdp.vala',
	)
endif
```

###### Remove

```meson
if host_machine.system() == 'windows'
	win_mod = import('windows')
	sources += win_mod.compile_resources(
		files('../packaging/windows/argusrm.rc'),
		include_directories: include_directories('../packaging/windows'),
	)
endif
```

###### Replace with

```meson
if host_machine.system() == 'windows'
	controller_vala_args += win32_vala_args + ['-D', 'WINDOWS']
	controller_c_args += ['-I' + meson.project_source_root() / 'win32']
	deps += meson.get_compiler('c').find_library('crypt32')
	deps += meson.get_compiler('c').find_library('advapi32')
	sources += files('../win32/controller-credential.c')
	sources += files('windows/Rdp.vala')
	win_mod = import('windows')
	sources += win_mod.compile_resources(
		files('../packaging/windows/argusrm.rc'),
		include_directories: include_directories('../packaging/windows'),
	)
endif
```

##### 8. `controller/windows/Rdp.vala` — placeholder `Tab.Rdp`

- Why: Take control, the window page, and the reconnect toasts already call `Tab.Rdp`. Windows compiles this class instead of `tab/Rdp.vala`. Same type, same methods. The picture is a label. `Window.vala` and `tab/Asset/Machine/General.vala` stay as they are.
- Where: new file, Windows sources only (§7).
- Depends on: nothing.

###### Add — placeholder page

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Tab
{
	/**
	 * Placeholder remote-desktop page.
	 *
	 * The Windows controller has no FreeRDP picture. Take control
	 * still calls {@link open}, {@link toast}, and {@link forget}.
	 * This page shows the latest step.
	 */
	public class Rdp : Gtk.Box
	{
		public Argus.Controller.Window window { get; construct; }
		private Gtk.Label placeholder;
		internal Gee.HashMap<int, string> screens {
			get; set; default = new Gee.HashMap<int, string>();
		}
		internal Gee.HashSet<int> armed {
			get; set; default = new Gee.HashSet<int>();
		}

		/**
		 * @param window the window this page belongs to
		 */
		public Rdp(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true,
				window: window
			);
			this.placeholder = new Gtk.Label("Remote desktop is not in this build") {
				hexpand = true,
				vexpand = true
			};
			this.append(this.placeholder);
		}

		/**
		 * Show this step on the placeholder.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 * @param state the step
		 * @param attempt zero the first time, then the retry count
		 */
		public void toast(int agent_id, Argus.Rdp.State state, int attempt)
		{
			if (!this.screens.has_key(agent_id) && !this.armed.contains(agent_id)) {
				return;
			}
			this.placeholder.label = state.line(attempt);
		}

		/**
		 * Remember this machine and show its name.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 * @param name tab title
		 */
		public void open(int agent_id, string name)
		{
			this.armed.add(agent_id);
			this.screens.set(agent_id, name);
			this.placeholder.label = name;
		}

		/**
		 * Drop this machine from the placeholder.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 */
		public void forget(int agent_id)
		{
			this.armed.remove(agent_id);
			this.screens.unset(agent_id);
			this.placeholder.label = "Remote desktop is not in this build";
		}
	}
}
```

##### 9. `controller/Window.vala` and `controller/tab/Asset/Machine/General.vala` — unchanged

- Why: the button stays, and it already calls `armed`, `toast`, `forget`, and `open`. The window already builds `Tab.Rdp` and toasts `screens`. The Windows class in §8 provides those.
- Where: no edit.
- Depends on: §8.

#### Phase 2 — Package and verify

- NSIS or zip distinct from the agent installer. Reuse the agent icon `.rc` pattern.
- Register controller → restart app → connect without re-PIN, with certs in the secret store.
- Register a Windows agent from that controller; confirm fleet grids load.

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### LLM

- ✔️ Phase 1 is in the tree. DPAPI ciphertext in HKCU. `Server` is `controller/linux/Server.vala`, `controller/android/Server.vala`, and `controller/windows/Server.vala`. Windows `Tab.Rdp` is `controller/windows/Rdp.vala`.
- ✔️ 2026-12-11: user confirmed a running Windows controller (pairs with office-broadcast Phase 1).
- ⏳ Phase 2 — controller NSIS or zip, restart without re-PIN verify, agent registration from that laptop.
- ℹ️ User 2026-12-10: do the PEM store straight away. The controller build is the config set and is trivial. Recorded under **User reported**.
- 🚫 On-disk credential JSON, including as a temporary stand-in. User 2026-11-24 and 2026-12-10.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ [`controller/meson.build`](../../controller/meson.build)
- ℹ️ `controller/SQT/Server.vala` is deleted by Phase 1. Replacements are `controller/linux/Server.vala`, `controller/android/Server.vala`, `controller/windows/Server.vala`.
- ℹ️ [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala)
- ℹ️ [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala)
- ℹ️ [`agent/SQT/Server.vala`](../../agent/SQT/Server.vala)