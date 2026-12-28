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

namespace Argus.Server.SQT
{
	/**
	 * Server-side script library and filesystem tree scanner.
	 *
	 * The RPC methods create and edit files in ''scripts/'', read and list
	 * files from that library or a clone, and manage machine enablement.
	 * {@link scan} replaces the path rows for one script
	 * repository with the files under ''bin/''. Hidden
	 * directories and symbolic-link directories are not traversed.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Server.SQT.Script.rpc_register();
	 * OLLMrpc.Request.register("Script",
	 *     new Argus.Server.SQT.Script.for_rpc(app));
	 * }}}
	 */
	public class Script : Argus.Shared.SQT.Script
	{
		/**
		 * Database that owns the script rows.
		 */
		public SQ.Database db { get; private set; }

		/**
		 * Server that owns the database.
		 */
		public Application app { get; private set; }

		/**
		 * Empty instance for the decoder.
		 */
		public Script()
		{
			Object();
		}

		/**
		 * Create a scanner for one script repository.
		 *
		 * @param db database that owns the script rows
		 * @param repository_id script repository id, or 0 for scripts/
		 */
		public Script.for_repository(SQ.Database db, int64 repository_id)
		{
			Object();
			this.db = db;
			this.script_repository_id = repository_id;
		}

		/**
		 * Handler singleton.
		 *
		 * @param app the running server
		 */
		public Script.for_rpc(Application app)
		{
			Object();
			this.app = app;
			this.db = app.db;
		}

		/**
		 * Ensure ''scripts/'' is a git repository (server startup only).
		 *
		 * Uses the ''git'' program when ''.git'' is missing. Existing repos
		 * are left unchanged (script RPC opens them with Ggit). A broken
		 * ''.git'' must be removed by hand; we do not call libgit here
		 * (avoids GLib ''g_file_test'' assertions on bad trees).
		 *
		 * @param scripts_dir absolute scripts directory under {@link Argus.SERVER_DATA_DIR}
		 */
		public static void check_repo(string scripts_dir)
		{
			if (scripts_dir == "" || !GLib.Path.is_absolute(scripts_dir)) {
				GLib.warning("scripts git: invalid directory %s", scripts_dir);
				return;
			}
			var dot_git = GLib.Path.build_filename(scripts_dir, ".git");
			if (GLib.FileUtils.test(dot_git, GLib.FileTest.EXISTS)) {
				return;
			}
			var git = GLib.Environment.find_program_in_path("git");
			if (git == null) {
				GLib.warning("scripts git: git not in PATH");
				return;
			}
			try {
				var proc = new GLib.Subprocess.newv(
					{ git, "-C", scripts_dir, "init" },
					GLib.SubprocessFlags.STDERR_MERGE | GLib.SubprocessFlags.STDOUT_SILENCE);
				proc.wait_check(null);
			} catch (GLib.Error e) {
				GLib.warning("scripts git init at %s: %s", scripts_dir, e.message);
			}
		}

		/**
		 * Register the row types and script calls.
		 */
		public static new void rpc_register()
		{
			Argus.Shared.SQT.Script.rpc_register();
			Argus.Shared.SQT.ScriptPerm.rpc_register();
			OLLMrpc.Request.add_class(
				"Script", typeof(Script),
				"create", "ss",
				"update", "is",
				"read", "i",
				"list", "i",
				"search", "sss",
				"resolutions", "si",
				"offered", "si",
				"enable", "ii",
				"disable", "ii",
				"agents", "i"
			);
		}

		/**
		 * Create a file below ''scripts/'' and commit it.
		 *
		 * @param request inbound RPC from the controller
		 * @param path relative path below ''scripts/''
		 * @param body file contents
		 */
		public void create(OLLMrpc.Request request, string path, string body)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (path == "" || GLib.Path.is_absolute(path)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("invalid path")
				});
				return;
			}
			foreach (var part in path.split("/")) {
				if (part != "" && part != "." && part != "..") {
					continue;
				}
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("invalid path")
				});
				return;
			}
			var scripts_dir = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "scripts");
			var parent = scripts_dir;
			var parts = path.split("/");
			for (var i = 0; i < parts.length - 1; i++) {
				parent = GLib.Path.build_filename(parent, parts[i]);
				if (!GLib.FileUtils.test(parent, GLib.FileTest.IS_SYMLINK)) {
					continue;
				}
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("invalid path")
				});
				return;
			}
			var full_path = GLib.Path.build_filename(scripts_dir, path);
			if (GLib.FileUtils.test(full_path, GLib.FileTest.EXISTS)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("already exists")
				});
				return;
			}
			if (GLib.DirUtils.create_with_parents(GLib.Path.get_dirname(full_path), 0755) != 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR("could not create directory")
				});
				return;
			}
			try {
				GLib.FileUtils.set_contents(full_path, body);
				GLib.FileUtils.chmod(full_path, 0755);
			} catch (GLib.Error e) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(e.message)
				});
				return;
			}
			try {
				var repository = Ggit.Repository.open(GLib.File.new_for_path(scripts_dir));
				var index = repository.get_index();
				index.add_path(path);
				index.write();
				var tree = repository.lookup_tree(index.write_tree());
				var signature = new Ggit.Signature.now("Argus RM", "argus@localhost");
				Ggit.Commit[] parents = {};
				if (!repository.is_empty()) {
					parents += repository.get_head().lookup() as Ggit.Commit;
				}
				repository.create_commit("HEAD", signature, signature, null,
					"Create " + path, tree, parents);
			} catch (GLib.Error e) {
				GLib.FileUtils.remove(full_path);
				try {
					var repository = Ggit.Repository.open(GLib.File.new_for_path(scripts_dir));
					var index = repository.get_index();
					index.remove(GLib.File.new_for_path(path), 0);
					index.write();
				} catch (GLib.Error rollback_error) {
					GLib.warning("could not restore index: %s", rollback_error.message);
				}
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(e.message)
				});
				return;
			}
			this.script_repository_id = 0;
			this.scan(scripts_dir);
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			int_binds.set("script_repository_id", 0);
			text_binds.set("path", path);
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere(
				"WHERE script_repository_id = $script_repository_id AND path = $path",
				int_binds, text_binds, rows);
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("o", rows.get(0)),
				msg = "ok"
			});
		}

		/**
		 * Replace a local script file and commit it.
		 *
		 * @param request inbound RPC from the controller
		 * @param id ''script.id''
		 * @param body replacement file contents
		 */
		public void update(OLLMrpc.Request request, int id, string body)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("id", id);
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere(
				"WHERE id = $id AND script_repository_id = 0", binds, null, rows);
			if (rows.size == 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("unknown local script")
				});
				return;
			}
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			if (rows.get(0).path == "") {
				rows.get(0).body = body;
				rows.get(0).updated_dt = now;
				Argus.Shared.SQT.Script.query(this.app.db).updateById(rows.get(0));
				this.app.db.backupDB();
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("o", rows.get(0)),
					msg = "ok"
				});
				return;
			}
			var scripts_dir = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "scripts");
			var full_path = GLib.Path.build_filename(scripts_dir, rows.get(0).path);
			if (GLib.FileUtils.test(full_path, GLib.FileTest.IS_SYMLINK)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("invalid path")
				});
				return;
			}
			try {
				GLib.FileUtils.set_contents(full_path, body);
			} catch (GLib.Error e) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(e.message)
				});
				return;
			}
			try {
				var repository = Ggit.Repository.open(GLib.File.new_for_path(scripts_dir));
				var index = repository.get_index();
				index.add_path(rows.get(0).path);
				index.write();
				var tree = repository.lookup_tree(index.write_tree());
				var signature = new Ggit.Signature.now("Argus RM", "argus@localhost");
				Ggit.Commit[] parents = { repository.get_head().lookup() as Ggit.Commit };
				repository.create_commit("HEAD", signature, signature, null,
					"Update " + rows.get(0).path, tree, parents);
			} catch (GLib.Error e) {
				try {
					var repository = Ggit.Repository.open(GLib.File.new_for_path(scripts_dir));
					string[] paths = { rows.get(0).path };
					repository.reset_default(repository.get_head().lookup(), paths);
					var options = new Ggit.CheckoutOptions();
					options.set_strategy(Ggit.CheckoutStrategy.FORCE);
					options.set_paths(paths);
					repository.checkout_index(null, options);
				} catch (GLib.Error restore_error) {
					GLib.warning("could not restore %s: %s", full_path, restore_error.message);
				}
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(e.message)
				});
				return;
			}
			rows.get(0).updated_dt = now;
			Argus.Shared.SQT.Script.query(this.app.db).updateById(rows.get(0));
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("o", rows.get(0)),
				msg = "ok"
			});
		}

		/**
		 * Read one script or ordinary library file.
		 *
		 * @param request inbound RPC from the controller
		 * @param id ''script.id''
		 */
		public void read(OLLMrpc.Request request, int id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("id", id);
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere("WHERE id = $id", binds, null, rows);
			if (rows.size == 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("unknown script")
				});
				return;
			}
			if (rows.get(0).path == "") {
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("s", rows.get(0).body),
					msg = "ok"
				});
				return;
			}
			var root = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "scripts");
			if (rows.get(0).script_repository_id > 0) {
				var repositories = new Gee.ArrayList<Argus.Shared.SQT.ScriptRepository>();
				var repository_binds = new Gee.HashMap<string, int>();
				repository_binds.set("id", (int) rows.get(0).script_repository_id);
				Argus.Shared.SQT.ScriptRepository.query(this.app.db).selectWhere("WHERE id = $id", 
						repository_binds, null, repositories);

				if (repositories.size == 0) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST("unknown repository")
					});
					return;
				}
				root = GLib.Path.build_filename(
					Argus.SERVER_DATA_DIR, "git", repositories.get(0).name);
			}
			var full_path = GLib.Path.build_filename(root, rows.get(0).path);
			if (GLib.FileUtils.test(full_path, GLib.FileTest.IS_SYMLINK)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("invalid path")
				});
				return;
			}
			var body = "";
			try {
				GLib.FileUtils.get_contents(full_path, out body);
			} catch (GLib.Error e) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(e.message)
				});
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("s", body),
				msg = "ok"
			});
		}

		/**
		 * List files from one script repository.
		 *
		 * @param request inbound RPC from the controller
		 * @param repository_id repository id, or 0 for ''scripts/''
		 */
		public void list(OLLMrpc.Request request, int repository_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("script_repository_id", repository_id);
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere("WHERE script_repository_id = $script_repository_id",
						binds, null, rows);

			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Search executable scripts by ''platform'', ''app'', and ''action''.
		 *
		 * Empty filters match any value. Results order repository 0
		 * scripts first, then cloned repository rows.
		 *
		 * @param request inbound RPC from the controller
		 * @param platform target OS family, or empty
		 * @param app target tool, or empty
		 * @param action target action, or empty
		 */
		public void search(OLLMrpc.Request request, string platform, string app, string action)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var clauses = "deleted_dt = 0";
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			if (platform != "") {
				clauses += " AND platform = $platform";
				text_binds.set("platform", platform);
			}
			if (app != "") {
				clauses += " AND app = $app";
				text_binds.set("app", app);
			}
			if (action != "") {
				clauses += " AND action = $action";
				text_binds.set("action", action);
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere(
				"WHERE " + clauses + " ORDER BY script_repository_id ASC, id ASC",
				int_binds, text_binds, rows);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * List live scripts with the resolution ticks for one check.
		 *
		 * ''check_id'' zero reads the global rows for ''check_name''.
		 * A positive id reads that machine's rows. A script with no
		 * row has ''resolution_is_selected'' and
		 * ''resolution_is_automatic'' false.
		 *
		 * @param request inbound RPC from the controller
		 * @param check_name global check name, used when ''check_id'' is zero
		 * @param check_id ''monitor_check.id'', or zero for the global rows
		 */
		public void resolutions(OLLMrpc.Request request, string check_name, int check_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (check_id < 1 && check_name == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check name is required")
				});
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var query = Argus.Shared.SQT.Script.query(this.app.db);
			var stmt = query.selectPrepare("""
				SELECT
					script.id,
					script.script_repository_id,
					script.path,
					script.platform,
					script.app,
					script.action,
					script.body,
					script.description,
					script.allow_all,
					script.added_dt,
					script.updated_dt,
					script.deleted_dt,
					CASE WHEN monitor_resolution.id IS NULL THEN 0 ELSE 1 END AS resolution_is_selected,
					COALESCE(monitor_resolution.is_automatic, 0) AS resolution_is_automatic
				FROM
					script
				LEFT JOIN
					monitor_resolution
				ON
					monitor_resolution.script_id = script.id AND
					monitor_resolution.deleted_dt = 0 AND
					(($check_id > 0 AND
						monitor_resolution.check_id = $check_id AND
						monitor_resolution.check_name = '') OR
					($check_id = 0 AND
						monitor_resolution.check_id = 0 AND
						monitor_resolution.check_name = $check_name))
				WHERE
					script.deleted_dt = 0
				ORDER BY
					script.script_repository_id ASC, script.id ASC
				""");
			stmt.bind_int(stmt.bind_parameter_index("$check_id"), check_id);
			stmt.bind_text(stmt.bind_parameter_index("$check_name"), check_name);
			query.selectExecute(stmt, rows);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * List the live scripts offered as resolutions for one check.
		 *
		 * A positive ''check_id'' reads that machine's rows. When that
		 * machine has no live resolution rows, the global rows for
		 * ''check_name'' are used. ''check_id'' zero reads those global rows.
		 *
		 * @param request inbound RPC from the controller
		 * @param check_name global check name
		 * @param check_id ''monitor_check.id'', or zero for the global rows
		 */
		public void offered(OLLMrpc.Request request, string check_name, int check_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (check_name == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check name is required")
				});
				return;
			}
			var scope_id = check_id;
			if (check_id > 0) {
				var machine_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
				Argus.Shared.SQT.MonitorResolution.query(this.app.db).select(@"
					WHERE
						deleted_dt = 0 AND
						check_id = $(check_id) AND
						check_name = ''
					", machine_rows);
				if (machine_rows.size == 0) {
					scope_id = 0;
				}
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var query = Argus.Shared.SQT.Script.query(this.app.db);
			var stmt = query.selectPrepare("""
				SELECT
					script.id,
					script.script_repository_id,
					script.path,
					script.platform,
					script.app,
					script.action,
					script.body,
					script.description,
					script.allow_all,
					script.added_dt,
					script.updated_dt,
					script.deleted_dt,
					1 AS resolution_is_selected,
					monitor_resolution.is_automatic AS resolution_is_automatic
				FROM
					script
				INNER JOIN
					monitor_resolution
				ON
					monitor_resolution.script_id = script.id AND
					monitor_resolution.deleted_dt = 0 AND
					(($check_id > 0 AND
						monitor_resolution.check_id = $check_id AND
						monitor_resolution.check_name = '') OR
					($check_id = 0 AND
						monitor_resolution.check_id = 0 AND
						monitor_resolution.check_name = $check_name))
				WHERE
					script.deleted_dt = 0
				ORDER BY
					script.script_repository_id ASC, script.id ASC
				""");
			stmt.bind_int(stmt.bind_parameter_index("$check_id"), scope_id);
			stmt.bind_text(stmt.bind_parameter_index("$check_name"), check_name);
			query.selectExecute(stmt, rows);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Queue this script on one agent and return the task id.
		 *
		 * The task is approved and scheduled now, with one target.
		 * ''post_exec_check'' is run when the target finishes.
		 * A missing script or an agent that may not run it returns 0.
		 *
		 * @param script_id ''script.id''
		 * @param agent_id agent that will run it
		 * @param post_exec_check monitor check name, or empty
		 * @return the new ''task.id'', or 0 when it was not queued
		 */
		public int64 run(int64 script_id, int64 agent_id, string post_exec_check)
		{
			var scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var script_binds = new Gee.HashMap<string, int>();
			script_binds.set("id", (int) script_id);
			Argus.Shared.SQT.Script.query(this.db).selectWhere(
				"WHERE id = $id AND deleted_dt = 0", script_binds, null, scripts);
			if (scripts.size == 0) {
				GLib.warning(@"resolution script $(script_id) is missing");
				return 0;
			}
			var script = scripts.get(0);
			if (!script.allow_all) {
				var perms = new Gee.ArrayList<Argus.Shared.SQT.ScriptPerm>();
				var perm_binds = new Gee.HashMap<string, int>();
				perm_binds.set("script_id", (int) script.id);
				perm_binds.set("agent_id", (int) agent_id);
				Argus.Shared.SQT.ScriptPerm.query(this.db).selectWhere(
					"WHERE script_id = $script_id AND agent_id = $agent_id",
					perm_binds, null, perms);
				if (perms.size == 0) {
					GLib.warning(@"script $(script.id) is not enabled on agent $(agent_id)");
					return 0;
				}
			}
			var now = new GLib.DateTime.now_utc().to_unix();
			var task_name = script.action;
			if (task_name == "") {
				task_name = post_exec_check;
			}
			var task = new Argus.Shared.SQT.Task() {
				name = task_name,
				is_script = true,
				script_id = script.id,
				post_exec_check = post_exec_check,
				is_draft = false,
				is_template = false,
				scheduled = now,
				created_by = agent_id,
				approved_by = agent_id
			};
			Argus.Shared.SQT.Task.query(this.db).insert(task);
			Argus.Shared.SQT.TaskTarget.query(this.db).insert(new Argus.Shared.SQT.TaskTarget() {
				task_id = task.id,
				agent_id = agent_id
			});
			this.db.backupDB();
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.task",
				action = "queued"
			});
			this.app.scheduler.reschedule();
			return task.id;
		}

		/**
		 * Import missing default scripts from bundled JSON catalogs.
		 */
		public void import_defaults()
		{
			var changed = false;
			try {
				var catalog = (string) GLib.resources_lookup_data(
					"/argusrm/scripts/linux.json", GLib.ResourceLookupFlags.NONE).get_data();
				if (this.import_json(catalog, 0)) {
					changed = true;
				}
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
			/*
			try {
				var windows = (string) GLib.resources_lookup_data(
					"/argusrm/scripts/windows.json", GLib.ResourceLookupFlags.NONE).get_data();
				if (this.import_json(windows, 0)) {
					changed = true;
				}
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
			*/
			if (changed) {
				this.app.db.backupDB();
			}
		}

		/**
		 * Parse a JSON array of script definitions and import missing rows.
		 *
		 * @param json JSON array text of script objects
		 * @param script_repository_id repository id, or 0 for defaults
		 * @return true when at least one row was inserted or updated
		 */
		public bool import_json(string json, int64 script_repository_id = 0)
		{
			var parser = new Json.Parser();
			try {
				parser.load_from_data(json);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return false;
			}
			var root = parser.get_root();
			if (root == null || root.get_node_type() != Json.NodeType.ARRAY) {
				return false;
			}
			var changed = false;
			var list = root.get_array();
			var count = list.get_length();
			for (var i = 0; i < (int) count; i++) {
				var element = list.get_element(i);
				if (element.get_node_type() != Json.NodeType.OBJECT) {
					continue;
				}
				var obj = Json.gobject_deserialize(typeof(Argus.Shared.SQT.Script), element);
				if (obj == null) {
					continue;
				}
				if (this.import_script((Argus.Shared.SQT.Script) obj, script_repository_id)) {
					changed = true;
				}
			}
			return changed;
		}

		/**
		 * Import one inline script into ''script'' if no matching
		 * ''(script_repository_id, platform, app, action)'' row exists.
		 *
		 * @param entry script metadata and body
		 * @param script_repository_id repository id, or 0 for defaults
		 * @return true when inserted or updated
		 */
		public bool import_script(Argus.Shared.SQT.Script entry, int64 script_repository_id = 0)
		{
			if (entry.platform == "" || entry.app == "" ||
				entry.action == "" || entry.body == "") {
				return false;
			}
			var existing = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			int_binds.set("script_repository_id", (int) script_repository_id);
			text_binds.set("platform", entry.platform);
			text_binds.set("app", entry.app);
			text_binds.set("action", entry.action);
			Argus.Shared.SQT.Script.query(this.db).selectWhere(
				"WHERE script_repository_id = $script_repository_id " +
					"AND platform = $platform AND app = $app AND action = $action " +
					"AND deleted_dt = 0",
				int_binds, text_binds, existing);
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			if (existing.size > 0) {
				var row = existing.get(0);
				var changed = false;
				if (entry.updated_dt > 0 && entry.updated_dt > row.updated_dt) {
					row.body = entry.body;
					row.allow_all = entry.allow_all;
					row.updated_dt = entry.updated_dt;
					changed = true;
				}
				if (entry.description != "" && row.description != entry.description) {
					row.description = entry.description;
					changed = true;
				}
				if (!changed) {
					return false;
				}
				Argus.Shared.SQT.Script.query(this.db).updateById(row);
				return true;
			}
			entry.id = 0;
			entry.script_repository_id = script_repository_id;
			entry.path = "";
			entry.added_dt = now;
			entry.updated_dt = entry.updated_dt > 0 ? entry.updated_dt : now;
			entry.deleted_dt = 0;
			Argus.Shared.SQT.Script.query(this.db).insert(entry);
			return true;
		}

		/**
		 * Enable a script on one machine.
		 *
		 * @param request inbound RPC from the controller
		 * @param script_id ''script.id''
		 * @param agent_id ''agent.id''
		 */
		public void enable(OLLMrpc.Request request, int script_id, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var script_binds = new Gee.HashMap<string, int>();
			script_binds.set("id", script_id);
			Argus.Shared.SQT.Script.query(this.app.db).selectWhere(
				"WHERE id = $id",
				script_binds, null, scripts);

			var machine_rows = new Gee.ArrayList<Argus.Shared.Agent>();
			var agent_binds = new Gee.HashMap<string, int>();
			agent_binds.set("id", agent_id);
			Argus.Shared.Agent.query(this.app.db).selectWhere(
				"WHERE id = $id AND status = 1", agent_binds, null, machine_rows);

			if (scripts.size == 0 || machine_rows.size == 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("unknown script or agent")
				});
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.ScriptPerm>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("script_id", script_id);
			binds.set("agent_id", agent_id);
			Argus.Shared.SQT.ScriptPerm.query(this.app.db).selectWhere(
				"WHERE script_id = $script_id AND agent_id = $agent_id",
				binds, null, rows);

			if (rows.size == 0) {
				var row = new Argus.Shared.SQT.ScriptPerm() {
					script_id = script_id,
					agent_id = agent_id
				};
				Argus.Shared.SQT.ScriptPerm.query(this.app.db).insert(row);
				rows.add(row);
				this.app.db.backupDB();
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("o", rows.get(0)),
				msg = "ok"
			});
		}

		/**
		 * Disable a script on one machine.
		 *
		 * @param request inbound RPC from the controller
		 * @param script_id ''script.id''
		 * @param agent_id ''agent.id''
		 */
		public void disable(OLLMrpc.Request request, int script_id, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var binds = new Gee.HashMap<string, int>();
			binds.set("script_id", script_id);
			binds.set("agent_id", agent_id);
			Argus.Shared.SQT.ScriptPerm.query(this.app.db).deleteWhere("WHERE script_id = $script_id AND agent_id = $agent_id",
				binds, null);

			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

		/**
		 * List machines on which a script is enabled.
		 *
		 * @param request inbound RPC from the controller
		 * @param script_id ''script.id''
		 */
		public void agents(OLLMrpc.Request request, int script_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.ScriptPerm>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("script_id", script_id);
			Argus.Shared.SQT.ScriptPerm.query(this.app.db).selectWhere("WHERE script_id = $script_id", binds, null, rows);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Replace this repository's script rows from a filesystem tree.
		 *
		 * @param root root directory to scan
		 */
		public void scan(string root)
		{
			var binds = new Gee.HashMap<string, int>();
			binds.set("script_repository_id", (int) this.script_repository_id);
			var old_scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var query = Argus.Shared.SQT.Script.query(this.db);
			query.selectWhere(
				"WHERE script_repository_id = $script_repository_id AND path != ''",
				binds, null, old_scripts);
			var old_paths = new Gee.HashMap<string, Argus.Shared.SQT.Script>();
			foreach (var old_script in old_scripts) {
				old_paths.set(old_script.path, old_script);
			}

			var new_scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			this.walk(root, "", new_scripts);
			foreach (var new_script in new_scripts) {
				if (!old_paths.has_key(new_script.path)) {
					query.insert(new_script);
					continue;
				}
				var old_script = old_paths.get(new_script.path);
				old_paths.unset(new_script.path);
				if (old_script.app == new_script.app &&
					old_script.description == new_script.description &&
					old_script.allow_all == new_script.allow_all) {
					continue;
				}
				old_script.app = new_script.app;
				old_script.description = new_script.description;
				old_script.allow_all = new_script.allow_all;
				query.updateById(old_script);
			}

			foreach (var old_script in old_paths.values) {
				query.deleteId(old_script.id);
			}
		}

		/**
		 * Walk ''bin/'' below the scan root.
		 *
		 * The repository root contributes only the ''bin'' directory.
		 * Every file under it is a script. The executable bit is ignored.
		 * Hidden names and symbolic-link directories are skipped.
		 *
		 * @param root root directory used for stored relative paths
		 * @param relative directory below root, or empty for root
		 * @param scripts rows found below root
		 */
		private void walk(string root, string relative, Gee.ArrayList<Argus.Shared.SQT.Script> scripts)
		{
			var directory = relative == "" ? root : GLib.Path.build_filename(root, relative);
			GLib.Dir opened;
			try {
				opened = GLib.Dir.open(directory);
			} catch (GLib.Error e) {
				GLib.warning("could not scan %s: %s", directory, e.message);
				return;
			}
			var child = "";
			while ((child = opened.read_name()) != null) {
				if (child.has_prefix(".")) {
					continue;
				}
				if (relative == "" && child != "bin") {
					continue;
				}
				var child_relative = relative == "" ? child : GLib.Path.build_filename(relative, child);
				var child_path = GLib.Path.build_filename(root, child_relative);
				if (GLib.FileUtils.test(child_path, GLib.FileTest.IS_DIR) &&
					!GLib.FileUtils.test(child_path, GLib.FileTest.IS_SYMLINK)) {
					this.walk(root, child_relative, scripts);
					continue;
				}
				var app = "";
				var parts = child_relative.split("/");
				if (parts.length >= 3) {
					app = parts[1];
				}
				scripts.add(new Argus.Shared.SQT.Script() {
					script_repository_id = this.script_repository_id,
					path = child_relative,
					app = app,
					description = this.describe(child_path),
					allow_all = true
				});
			}
		}

		/**
		 * Hash comment on the first or second line after ''#!''.
		 *
		 * A blank first line still leaves the second line in play.
		 * No other comment form is read, and nothing past those
		 * two lines is read.
		 *
		 * @param full_path file to read
		 * @return the comment text, or empty
		 */
		private string describe(string full_path)
		{
			var text = "";
			try {
				GLib.FileUtils.get_contents(full_path, out text);
			} catch (GLib.Error e) {
				return "";
			}
			var lines = text.split("\n");
			if (lines.length < 2 || !lines[0].has_prefix("#!")) {
				return "";
			}
			var line = lines[1].strip();
			if (line.has_prefix("#") && !line.has_prefix("#!")) {
				return line.substring(1).strip();
			}
			if (lines.length < 3) {
				return "";
			}
			line = lines[2].strip();
			if (line.has_prefix("#") && !line.has_prefix("#!")) {
				return line.substring(1).strip();
			}
			return "";
		}
	}
}
