# Debian catalog refresh blocks server startup

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Server startup sits on Debian package repositories before it is available.
- 🔷 Those repositories were fetched about twenty minutes earlier.
- 🔷 A repository checked within the last day should not be checked again.
- 🔷 The pause, including the Microsoft and PPA requests, is not on the startup path.
- 🔷 That work should run in the background.

### Success scenario

- The server reaches staying up without waiting on repository HEAD or GET.
- A repository whose last sync is less than a day old is not contacted.
- A repository that is due is fetched on a worker thread.
- The same refresh still runs every twenty-four hours.

### Current behavior

- Startup log, 15:16, before staying up
  - Proxy lookups for Grafana, Cursor, Launchpad, MySQL, RooJS, Signal, Ubuntu, and Microsoft.
  - About thirty seconds of silence after `packages.microsoft.com`.
  - Then one more Launchpad lookup.
  - Then `Application.vala:470: staying up`.
  - TLS handshakes fail with broken pipe in that same second.
- Observable outcome
  - Clients can connect only after the catalog work finishes.

### Codebase observed behavior

- [`server/Application.vala`](../../server/Application.vala) calls `catalog_refresh.start()` and then logs staying up.
- [`server/Apt/CatalogRefresh.vala`](../../server/Apt/CatalogRefresh.vala) `start` calls `CatalogImport.run_update` on the caller before it arms the daily timer.
- [`server/Apt/CatalogImport.vala`](../../server/Apt/CatalogImport.vala) `import` always calls `AptUrl.head`.
- [`shared/SQT/AptUrl.vala`](../../shared/SQT/AptUrl.vala) `head` sends a synchronous Soup HEAD.
- `last_synced_dt` is stored on a successful import and is not consulted before that HEAD.
- Sockets are already bound. The main loop has not started, so accepted TLS clients see a broken pipe.

### Debugging

#### Current debug output

```
15:16:20.076086: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=https://packages.microsoft.com:443 online=1
15:16:20.076116: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: Proxy[0] = direct://
15:16:50.356896: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=https://ppa.launchpadcontent.net:443 online=1
15:16:51.086325: G_LOG_LEVEL_DEBUG : Application.vala:470: staying up
15:16:51.089306: G_LOG_LEVEL_WARNING : SslListen.vala:202: ssl handshake failed: Peer failed to perform TLS handshake: Error sending data: Broken pipe
```

#### Debug code added

None.

### Proposed fix

#### ✅ Phase 1 — skip a fresh repository

**Why:** A sync from the last day is still the catalog we would fetch again.

**Where:** `CatalogImport.import`, after the missing-id return.

**Depends on:** none.

##### Part 1 — freshness

#### Remove

```vala
			if (this.url.id < 1) {
				this.mark_error("missing apt_url");
				return false;
			}
			try {
```

#### Replace with

```vala
			if (this.url.id < 1) {
				this.mark_error("missing apt_url");
				return false;
			}
			if (this.url.last_synced_dt > 0 &&
				new GLib.DateTime.now_utc().to_unix() - this.url.last_synced_dt < 24 * 60 * 60) {
				GLib.debug("apt catalog fresh %s", this.url.url_key);
				return true;
			}
			GLib.debug("apt catalog check %s", this.url.url_key);
			try {
```

#### ✅ Phase 2 — worker thread

**Why:** `run_update` uses synchronous Soup. On the command-line thread it holds the process before `hold()`.

**Where:** `CatalogRefresh.start`.

**Depends on:** Phase 1.

##### Part 1 — flag

#### Add

`CatalogRefresh`, next to `source_id`:

```vala
		private bool refreshing = false;
```

##### Part 2 — start

#### Remove

```vala
		public void start()
		{
			if (this.source_id != 0) {
				return;
			}
			CatalogImport.run_update(this.app.db);
			this.source_id = GLib.Timeout.add_seconds(24 * 60 * 60, () => {
				CatalogImport.run_update(this.app.db);
				return true;
			});
		}
```

#### Replace with

```vala
		public void start()
		{
			if (this.source_id != 0) {
				return;
			}
			this.refresh();
			this.source_id = GLib.Timeout.add_seconds(24 * 60 * 60, () => {
				this.refresh();
				return true;
			});
		}

		/**
		 * Start {@link CatalogImport.run_update} when idle.
		 *
		 * The worker is detached. The flag is cleared on
		 * the main loop after the update returns.
		 */
		private void refresh()
		{
			if (this.refreshing) {
				return;
			}
			this.refreshing = true;
			new GLib.Thread<void>("apt-catalog", () => {
				CatalogImport.run_update(this.app.db);
				GLib.Idle.add(() => {
					this.refreshing = false;
					return false;
				});
			});
		}
```

### LLM

- ℹ️ Root cause is `CatalogRefresh.start` calling synchronous `run_update` before `Application.hold`.
- ℹ️ The thirty-second gap is one Soup call. The next proxy line is the following repository. `packages.microsoft.com` is the call that started just before the gap.
- ℹ️ ocsqlite `Query` and `Database.exec` take `db_mutex`, so the worker can share the server database.
- ℹ️ `g_thread_unref` detaches a running thread. The `Thread` object is not stored.
- ✔️ Applied in `server/Apt/CatalogImport.vala`, `server/Apt/CatalogRefresh.vala`, and `server/tests/apt-catalog.vala`.
- ⏳ `ninja -C build server/argusrm-server server/argus-apt-catalog-test` stopped with `Error writing to build log: Permission denied`. The server binary was not rebuilt.
- ✅ 2026-12-12: User closed this without a new startup run. A repository synced in the last day is skipped, and a due refresh runs on `apt-catalog` instead of the startup thread.
