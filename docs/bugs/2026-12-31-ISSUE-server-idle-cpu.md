# Local Argus server uses a full CPU while idle

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The local Argus server is running at a hundred percent CPU, which is pretty insane considering it's not doing anything.
- 🔷 It was making the machine unusable, so it needed to be killed.
- 🔷 Replacing Dex with threading does not make sense, because Dex is threading underneath.
- 🔷 The same issue should already show up, because Dex is used for RPC calls that use Soup underneath.
- 🔷 Go with the threading.

### Success scenario

- After startup catalog work finishes, the local `argusrm-server` worker sits near 0% CPU while no controller or agent work is in flight.
- A catalog HEAD on a worker thread does not leave that thread runnable at ~100% CPU.
- Catalog refresh still runs off the server main loop.

### Current behavior

- What you said
  - The local Argus server is running at a hundred percent CPU, which is pretty insane considering it's not doing anything.
  - If you need me to run GDB as root, let me know.
  - The first GDB lookup printed `worker=` and GDB reported `Argument required (process-id to attach).`
  - Root GDB attached and printed `thread apply all bt`.
  - It was making the machine unusable, so it needed to be killed.
  - Replacing Dex with threading does not make sense, because Dex is threading underneath.
  - The same issue should already show up, because Dex is used for RPC calls that use Soup underneath.
  - Go with the threading.
- Observable product outcome
  - The nobody worker stayed near 99% CPU until it was killed.
  - One `dex-thread-pool` thread was the runnable thread using that CPU.
  - The parent root server stayed at 0% CPU.
  - Catalog refresh stopped after the xtradeb `apt catalog check` line on both starts.

### Codebase observed behavior

- [`server/Application.vala`](../../server/Application.vala) calls `this.catalog_refresh.start()` after the sockets bind, then logs `staying up`.
- [`server/Apt/CatalogRefresh.vala`](../../server/Apt/CatalogRefresh.vala) starts `CatalogImport.run_update` on a detached `apt-catalog` thread. The flag is cleared with `GLib.Idle.add` after the update returns.

```vala
			new GLib.Thread<void>("apt-catalog", () => {
				CatalogImport.run_update(this.app.db);
				GLib.Idle.add(() => {
					this.refreshing = false;
					return false;
				});
			});
```

- [`server/Apt/CatalogImport.vala`](../../server/Apt/CatalogImport.vala) `import` logs `apt catalog check` and then calls `AptUrl.head`.
- [`shared/SQT/AptUrl.vala`](../../shared/SQT/AptUrl.vala) `head` and `fetch` use synchronous `Soup.Session.send_and_read`.
- [`server/Apt/CatalogRefresh.vala`](../../server/Apt/CatalogRefresh.vala) used `new GLib.Thread<void>("apt-catalog", ...)` before commit `0f336e1` moved the refresh onto the Dex pool.
- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) is the management RPC socket. It is a `GLib.SocketService` TLS listener. The server does not run RPC on Dex.
- [`controller/Session.vala`](../../controller/Session.vala) runs the controller TLS wait on `Dex.ThreadPoolScheduler`. [`OLLMchat/libocrpc/Client/TlsSession.vala`](../../../OLLMchat/libocrpc/Client/TlsSession.vala) `send_head` writes and parses a TLS socket. It does not create a `Soup.Session`.
- [`shared/SQT/AptUrl.vala`](../../shared/SQT/AptUrl.vala) is the catalog HTTP path. `head` and `fetch` construct `Soup.Session` and call `send_and_read`.

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log` from the 15:13 start. Last catalog line is the xtradeb check.

```
15:13:36.820349: G_LOG_LEVEL_DEBUG : Application.vala:248: staying up
15:13:36.821135: G_LOG_LEVEL_DEBUG : CatalogImport.vala:83: apt catalog fresh https://apt.grafana.com|stable|main|amd64
15:13:36.821156: G_LOG_LEVEL_DEBUG : CatalogImport.vala:83: apt catalog fresh https://downloads.cursor.com/aptrepo|stable|main|amd64
15:13:36.821165: G_LOG_LEVEL_DEBUG : CatalogImport.vala:86: apt catalog check https://ppa.launchpadcontent.net/deadsnakes/ppa/ubuntu|jammy|main|amd64
…
15:13:39.443459: G_LOG_LEVEL_DEBUG : CatalogImport.vala:86: apt catalog check https://ppa.launchpadcontent.net/xtradeb/apps/ubuntu|plucky|main|amd64
15:13:39.443593: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=https://ppa.launchpadcontent.net:443 online=1
15:13:39.443606: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: Proxy[0] = direct://
```

- `ps -T` on the nobody worker at 15:15. Thread `899660` is `dex-thread-pool`, state `Rl`, ~97% CPU.

```
 899651  899660 97.0 Rl   00:01:48 dex-thread-pool
```

- Root GDB on pid `899651`. Hot thread `899660` is in `g_mutex_lock` under `g_main_loop_run`. Other `dex-thread-pool` threads are in `ppoll`. Catalog and Soup frames are not on that stack.

```
Thread 6 (LWP 899660) "dex-thread-pool"):
#0  0x00007997a6580eef in g_mutex_lock () from /lib/x86_64-linux-gnu/libglib-2.0.so.0
#1  0x00007997a654c936 in ??? () at /lib/x86_64-linux-gnu/libglib-2.0.so.0
#2  0x00007997a65be02d in ??? () at /lib/x86_64-linux-gnu/libglib-2.0.so.0
#3  0x00007997a654e057 in g_main_loop_run () at /lib/x86_64-linux-gnu/libglib-2.0.so.0
#4  0x00007997a627ec44 in ??? () at /lib/x86_64-linux-gnu/libdex-1.so.1
```

- systemd journal after the first kill and the restart.

```
Consumed 6min 27.630s CPU time
Consumed 34.895s CPU time
```

- `/var/log/argusrm/server.log` from the restart ends on the same xtradeb check.

```
15:20:13.821676: G_LOG_LEVEL_DEBUG : CatalogImport.vala:86: apt catalog check https://ppa.launchpadcontent.net/xtradeb/apps/ubuntu|plucky|main|amd64
15:20:13.821818: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=https://ppa.launchpadcontent.net:443 online=1
15:20:13.821840: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: Proxy[0] = direct://
```

- Standalone `/tmp/dex-catalog-cpu` A/B, same xtradeb HEAD URL.
  - `idle`: Dex pool only. All `dex-thread-pool` threads 0% CPU.
  - `soup`: pool callback with `push_thread_default`, `Soup.Session` HEAD. Prints `head status=200` and `callback done`. One `dex-thread-pool` stays ~80% CPU. Process later segfaults on exit.
  - `soup-plain`: same HEAD with no extra `push_thread_default`. Same leftover ~86% CPU after `callback done`.
  - `thread`: `GLib.Thread` HEAD. Prints `head status=200` and `callback done`. All threads 0% CPU. Clean exit.
- `/tmp/dex-catalog-cpu2` follow-up, same xtradeb HEAD URL.
  - `soup-sync-pending`: prints `head status=200`, `pending=yes`, `callback done`. One `dex-thread-pool` stays ~72% CPU.
  - `soup-async`: async HEAD, iterate until done. Prints `head status=200`, `pending=yes`, `callback done`. One `dex-thread-pool` stays ~81% CPU. Process later prints `Failed to get RW lock` and segfaults.
  - `soup-async-no-iter`: start async HEAD and return from the pool callback. Prints `callback done`, then `head status=200` and `async callback`. One `dex-thread-pool` stays ~85% CPU.
  - `session-only`: construct `Soup.Session` on the pool worker and return. All `dex-thread-pool` threads stay 0% CPU.
  - `thread-loop`: `GLib.Thread` pushes a private `MainContext`, sync HEAD, then `MainLoop.run` on that context. Prints `pending=yes`. `apt-catalog` stays ~1% CPU.
  - `thread-default-loop`: `GLib.Thread` sync HEAD, then `MainLoop.run` on the thread-default context. Prints `pending=no`. `apt-catalog` stays ~1% CPU.
- GDB of the `soup` repro after `callback done`. Hot thread is in `g_main_loop_run`. Soup is not on the stack.

```
Thread 8 (LWP 932137) "dex-thread-pool"):
#0  ___pthread_getspecific
#6  g_main_loop_run () from /lib/x86_64-linux-gnu/libglib-2.0.so.0
#7  ??? () at /lib/x86_64-linux-gnu/libdex-1.so.1
```

#### Debug code added

None in the product tree. Standalone repro source is `/tmp/dex-catalog-cpu.vala`.

### Proposed fix

**Why:** A Soup HEAD on a Dex pool worker leaves that worker's `g_main_loop_run` spinning after the request returns. Constructing `Soup.Session` on that worker does not. The same HEAD on a `GLib.Thread` stays idle, including when that thread then runs a `MainLoop`. Controller Dex RPC does not use Soup, so it does not hit this path.

**Where:** [`server/Apt/CatalogRefresh.vala`](../../server/Apt/CatalogRefresh.vala) constructor and `refresh`. Matching comments in [`server/namespace.vala`](../../server/namespace.vala) and [`CHANGELOG.md`](../../CHANGELOG.md).

**Depends on:** none.

### ✔️ `server/Apt/CatalogRefresh.vala` — drop the Dex pool

#### Remove

```vala
		private uint source_id = 0;
		private bool refreshing = false;
		private Dex.ThreadPoolScheduler pool;
		private GLib.MainContext ui_ctx;

		public CatalogRefresh(Application app)
		{
			Object();
			this.app = app;
			Dex.init();
			this.pool = new Dex.ThreadPoolScheduler();
			this.ui_ctx = GLib.MainContext.ref_thread_default();
		}
```

#### Replace with

```vala
		private uint source_id = 0;
		private bool refreshing = false;

		public CatalogRefresh(Application app)
		{
			Object();
			this.app = app;
		}
```

#### Remove

```vala
		/**
		 * Start {@link CatalogImport.run_update} on the Dex pool.
		 *
		 * The flag is cleared on the server main loop after the
		 * update returns.
		 */
		private void refresh()
		{
			if (this.refreshing) {
				return;
			}
			this.refreshing = true;
			this.pool.push(() => {
				this.pool.get_main_context().push_thread_default();
				CatalogImport.run_update(this.app.db);
				this.pool.get_main_context().pop_thread_default();
				this.ui_ctx.invoke(() => {
					this.refreshing = false;
					return false;
				});
			});
		}
```

#### Replace with

```vala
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

### ✔️ `server/namespace.vala` — catalog worker comment

#### Remove

```vala
 * {@link Apt.CatalogRefresh} refreshes the Debian catalog on a Dex pool.
```

#### Replace with

```vala
 * {@link Apt.CatalogRefresh} refreshes the Debian catalog on a worker thread.
```

### ✔️ `CHANGELOG.md` — 0.1.167

#### Remove

```
- The Debian package catalog refresh runs on a Dex pool instead of a detached thread, same pattern as the controller TLS wait.
```

#### Add

Under `### Fixed`:

```
- Catalog refresh runs on a detached thread again. A Dex pool worker that ran the Soup HEAD stayed at a full CPU after the request returned.
```

### LLM

- ℹ️ Worker pid at first capture: `899651`. Parent: `899645`. Hot tid: `899660`.
- ℹ️ LibDex 0.10.0 pool workers each run `g_main_loop_run` on a private `GMainContext`. The worker already calls `g_main_context_push_thread_default` on that context.
- ✔️ Root GDB: spinning thread is the Dex worker `g_main_loop_run`, not catalog parse.
- ✔️ Those GLib addresses resolve to `g_main_context_prepare_unlocked` re-locking the context mutex, called from `g_main_context_iterate_unlocked`, called from `g_main_loop_run`.
- ✔️ First kill at 15:20:04. Restart at 15:20:09 hit the same catalog stall. Second kill at 15:20:48.
- ℹ️ After the kills, `/usr/bin/argusrm-server` is still missing at 15:26. systemd is `activating (auto-restart)` with `203/EXEC`. Agent and controller binaries are still present. Local `build/server/argusrm-server` still exists.
- ✔️ A/B: idle Dex pool is quiet. Soup HEAD on that pool leaves one worker spinning after the callback returns, with or without the extra `push_thread_default`. The same HEAD on `GLib.Thread` does not spin.
- ✔️ Async Soup HEAD on the Dex pool also spins after the reply, including when the pool callback returns first and the worker loop finishes the request.
- ✔️ Constructing `Soup.Session` on a Dex pool worker does not spin. The request does.
- ✔️ A `GLib.Thread` that runs sync Soup HEAD and then `MainLoop.run` stays near 1% CPU. The spin is not "any thread that later runs a main loop".
- ✔️ After sync or async HEAD on the Dex worker, `MainContext.pending()` is true.
- ✔️ `push_thread_default` in `CatalogRefresh.refresh` is not required to reproduce the spin. Dex workers already push their own context.
- ✔️ Argus management RPC is TLS sockets. Server RPC is not on Dex. Controller Dex wait parses TLS. Neither path constructs `Soup.Session`.
- ℹ️ LibDex docs: thread pool workers have a local scheduler and `GMainContext`. Long-blocking calls should use `dex_thread_spawn`. Dedicated threads do not have a `DexScheduler`.
- ℹ️ `dex_thread_spawn` is not in the 0.10.0 VAPI.
- 🚫 Do not keep catalog Soup on `Dex.ThreadPoolScheduler`.
- 🚫 Do not treat controller Dex RPC as the same Soup path.
- 🚫 Do not switch catalog HEAD to `send_and_read_async` on the same pool worker. That still spins.
- 🚫 Do not treat the 20-byte xtradeb `Packages.gz` as a long parse.
- 🚫 Do not start the controller or agent window for this.
- ✔️ Applied the `apt-catalog` thread restore in `CatalogRefresh`, `server/namespace.vala`, and `CHANGELOG.md`.
- ✔️ `ninja -C build server/argusrm-server` succeeded. Rebuilt `build/server/argusrm-server` no longer lists `libdex` in `ldd`.
- ℹ️ Server `meson.build` still names `libdex-1`. The unused link was left in place.
- ℹ️ `/usr/bin/argusrm-server` was still missing after the earlier kills. systemd was restart-looping `203/EXEC`.
- ⏳ Next: install or start the rebuilt server, then confirm idle CPU after catalog HEAD. Do not start it from this session unless asked.
- Product paths: `server/Apt/CatalogRefresh.vala`, `server/Apt/CatalogImport.vala`, `shared/SQT/AptUrl.vala`, `server/Application.vala`, `server/namespace.vala`, `CHANGELOG.md`.
