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

namespace Argus.Shared.SQT
{
	/**
	 * One ''task'' row.
	 *
	 * The activity. A script or a command. The machines it runs on
	 * are {@link TaskTarget}. The wire alias is ''Argus.Task''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQT.Task.rpc_register();
	 * var rows = new Gee.ArrayList<Argus.Shared.SQT.Task>();
	 * Argus.Shared.SQT.Task.query(db).select("", rows);
	 * }}}
	 */
	public class Task : GLib.Object, SQ.Interface, OLLMrpc.Bin.Serializable
	{
		private static SQ.Database db;

		/**
		 * Row id in ''task''.
		 */
		public int64 id { get; set; default = 0; }
		/**
		 * Optional task title. Empty for a one-off command.
		 */
		public string name { get; set; default = ""; }
		/**
		 * True for a script, false for a one-line shell command.
		 */
		public bool is_script { get; set; default = false; }
		/**
		 * Shell command line, or generated script body when
		 * {@link script_id} is zero.
		 */
		public string command { get; set; default = ""; }
		/**
		 * Script arguments, stored as a variant string array.
		 *
		 * Empty means the script has no arguments.
		 */
		public string args { get; set; default = ""; }
		/**
		 * Library {@link Script.id}, or ''0'' for an inline command.
		 */
		public int64 script_id { get; set; default = 0; }
		/**
		 * Post exec check. The monitor ''check_name'' to run on a
		 * machine after its target finishes. Empty runs nothing.
		 */
		public string post_exec_check { get; set; default = ""; }
		/**
		 * {@link DistributableVersion.id} of the installer to fetch,
		 * or ''0'' when this task has no installer.
		 *
		 * Stored on the task. Each target does not keep its own.
		 */
		public int64 dist_version_id { get; set; default = 0; }
		/**
		 * Login account to execute as. Empty uses the agent account.
		 */
		public string run_as { get; set; default = ""; }
		/**
		 * True when saved as a reusable template (never run directly).
		 */
		public bool is_template { get; set; default = false; }
		/**
		 * True while still being edited; false once approved and queued.
		 */
		public bool is_draft { get; set; default = true; }
		/**
		 * Unix time to run, or negative on a template.
		 */
		public int64 scheduled { get; set; default = 0; }
		/**
		 * Unix time the last target finished, or ''0'' if still open.
		 */
		public int64 completed { get; set; default = 0; }
		/**
		 * Controller ''agent.id'' that created this task.
		 *
		 * ''0'' indicates the local Unix socket controller.
		 */
		public int64 created_by { get; set; default = 0; }
		/**
		 * Controller ''agent.id'' that approved this task.
		 *
		 * ''0'' indicates the local Unix socket controller.
		 */
		public int64 approved_by { get; set; default = 0; }
		/**
		 * Controller signature of this task. Empty until signing exists.
		 */
		public string controller_sig { get; set; default = ""; }
		/**
		 * Server execution grant signature attached on approval.
		 */
		public string server_sig { get; set; default = ""; }
		/**
		 * Unix time expiry for a signed execution grant. ''0'' when unset.
		 */
		public int64 expires_at { get; set; default = 0; }

		/**
		 * HTTPS GET path on the download socket at dispatch. Empty when
		 * there is no installer. Not stored in ''task''.
		 */
		public string download_path { get; set; default = ""; }

		/**
		 * Log identifier for this target run. Not stored in ''task''.
		 */
		public int identifier { get; set; default = 0; }

		/**
		 * Environment for the child. Not stored in ''task''.
		 */
		public string[] environment { get; set; default = {}; }

		/**
		 * Working directory for the child. Not stored in ''task''.
		 */
		public string cwd { get; set; default = ""; }

		/**
		 * Register the wire name ''Argus.Task''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.Task", typeof(Task));
		}

		/**
		 * Rows in ''task''.
		 *
		 * @param db Argus database
		 * @return the query
		 */
		public static SQ.Query<Task> query(SQ.Database db)
		{
			return new SQ.Query<Task>(db, "task");
		}

		/**
		 * Library script for {@link script_id}, or an empty {@link Script}
		 * (''id == 0'') when unset or not found.
		 *
		 * @return matching {@link Script} row
		 */
		public Script script()
		{
			if (this.script_id < 1 || Task.db == null) {
				return new Script();
			}
			var rows = new Gee.ArrayList<Script>();
			var binds = new Gee.HashMap<string, int>();
			binds.set("id", (int) this.script_id);
			Script.query(Task.db).selectWhere(
				"WHERE id = $id AND deleted_dt = 0", binds, null, rows);
			if (rows.size == 0) {
				return new Script();
			}
			return rows.get(0);
		}

		/**
		 * Daemon of the peer that will read this object.
		 *
		 * Not stored, and not a property.
		 */
		public OLLMrpc.Daemon peer = new OLLMrpc.Daemon();

		/**
		 * Leave {@link args} off the wire when the peer is older than 0.1.154.
		 *
		 * An older peer rejects a property it does not know.
		 */
		public override void bin_write_prop(
			OLLMrpc.Bin.Stream ctx,
			GLib.ParamSpec prop
		) throws GLib.Error {
			if (prop.name == "args" && this.peer.compare("0.1.154", 3) < 0) {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}

		/**
		 * Create ''task''.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			Task.db = db;
			var errmsg = "";
			var ddl = """
				CREATE TABLE IF NOT EXISTS task (
					id          INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
					name        TEXT NOT NULL DEFAULT '',
					is_script   INTEGER NOT NULL DEFAULT 0,
					command     TEXT NOT NULL DEFAULT '',
					script_id   INTEGER NOT NULL DEFAULT 0,
					dist_version_id INTEGER NOT NULL DEFAULT 0,
					run_as      TEXT NOT NULL DEFAULT '',
					is_template    INTEGER NOT NULL DEFAULT 0,
					is_draft       INTEGER NOT NULL DEFAULT 1,
					scheduled      INT64 NOT NULL DEFAULT 0,
					completed      INT64 NOT NULL DEFAULT 0,
					created_by     INTEGER NOT NULL DEFAULT 0,
					approved_by    INTEGER NOT NULL DEFAULT 0,
					controller_sig TEXT NOT NULL DEFAULT '',
					server_sig     TEXT NOT NULL DEFAULT '',
					expires_at     INT64 NOT NULL DEFAULT 0
				);
				""";
			if (Sqlite.OK != db.db.exec(ddl, null, out errmsg)) {
				GLib.warning("task create failed: %s", db.db.errmsg());
			}
			Argus.Shared.init_db_audit(db, "task");
			db.db.exec(
				"ALTER TABLE task ADD COLUMN is_draft INTEGER NOT NULL DEFAULT 1;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN run_as TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"UPDATE task SET is_draft = 0 WHERE id IN " +
					"(SELECT task_id FROM task_target WHERE is_draft = 0);",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN created_by INTEGER NOT NULL DEFAULT 0;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN approved_by INTEGER NOT NULL DEFAULT 0;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task DROP COLUMN payload_hash;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN controller_sig TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN server_sig TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN expires_at INT64 NOT NULL DEFAULT 0;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN dist_version_id INTEGER NOT NULL DEFAULT 0;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN post_exec_check TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE task ADD COLUMN args TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
		}
	}
}
