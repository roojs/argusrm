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
	 * One ''script'' row.
	 *
	 * A file in the library. ''script_repository_id'' 0 is a file
	 * under ''scripts/''. The wire alias is ''Argus.Script''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQT.Script.rpc_register();
	 * var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
	 * Argus.Shared.SQT.Script.query(db).select("", rows);
	 * }}}
	 */
	public class Script : GLib.Object, 
		SQ.Interface, OLLMrpc.Bin.Serializable, Json.Serializable
	{
		public int64 id { get; set; default = 0; }
		public int64 script_repository_id { get; set; default = 0; }
		public string path { get; set; default = ""; }
		/**
		 * Target OS family, e.g. ''linux'' or ''windows''.
		 */
		public string platform { get; set; default = ""; }
		/**
		 * Target tool or subsystem, e.g. ''apt'' or ''dnf''.
		 */
		public string app { get; set; default = ""; }
		/**
		 * File name from {@link path}, for the script column.
		 *
		 * An empty path uses {@link action}, so a stored script
		 * still has a name. A ''view_'' getter is not stored.
		 */
		public string view_file {
			owned get {
				if (this.path != "") {
					return GLib.Path.get_basename(this.path);
				}
				return this.action;
			}
		}
		/**
		 * Application and file name for the narrow script column.
		 */
		public string view_app_file {
			owned get {
				var name = this.view_file;
				if (this.app == "") {
					return name;
				}
				return this.app + " / " + name;
			}
		}
		/**
		 * Mouseover for the script name. The stored description.
		 */
		public string tooltip_view_file {
			owned get {
				return this.description;
			}
		}
		/**
		 * Repository label for the scripts grid. Not stored.
		 *
		 * The controller sets this from the clone name. Repository
		 * 0 is ''scripts/''.
		 */
		public string view_repo { get; set; default = ""; }
		/**
		 * True when a live monitor resolution offers this script.
		 *
		 * ''Script.resolutions'' fills this from the join. It is not
		 * a column of ''script''. Other script calls leave it false.
		 */
		public bool resolution_is_selected { get; set; default = false; }
		/**
		 * True when the offered resolution runs as soon as the check fails.
		 *
		 * ''Script.resolutions'' fills this from
		 * ''monitor_resolution.is_automatic''. False when the script
		 * is not offered. It is not a column of ''script''.
		 */
		public bool resolution_is_automatic { get; set; default = false; }
		/**
		 * Hash comment from one of the two lines after ''#!''.
		 * Empty when neither line is a hash comment.
		 */
		public string description { get; set; default = ""; }
		/**
		 * Action verb, e.g. ''update'' or ''upgrade''.
		 */
		public string action { get; set; default = ""; }
		/**
		 * Script body stored in the database when {@link path} is empty.
		 */
		public string body { get; set; default = ""; }
		/**
		 * True when any active agent may run this script without a {@link ScriptPerm} row.
		 */
		public bool allow_all { get; set; default = false; }
		/**
		 * Unix time this row was inserted.
		 */
		public int added_dt { get; set; default = 0; }
		/**
		 * Unix time this row was last updated.
		 */
		public int updated_dt { get; set; default = 0; }
		/**
		 * Unix time this row was soft-deleted, or ''0'' when active.
		 */
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Skip rendering values. {@link view_file} and {@link view_repo}
		 * are two of them.
		 *
		 * @param ctx active binary RPC stream
		 * @param prop property to serialize
		 * @throws GLib.Error if writing the property fails
		 */
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "view-repo") {
				return;
			}
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0) {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}

		/**
		 * Register the wire name ''Argus.Script''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.Script", typeof(Script));
		}

		/**
		 * Rows in ''script''.
		 *
		 * @param db Argus database
		 * @return the query
		 */
		public static SQ.Query<Script> query(SQ.Database db)
		{
			return new SQ.Query<Script>(db, "script");
		}

		/**
		 * Create ''script''.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			var errmsg = "";
			var ddl = """
				CREATE TABLE IF NOT EXISTS script (
					id                    INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
					script_repository_id  INTEGER NOT NULL DEFAULT 0,
					path                  TEXT NOT NULL DEFAULT '',
					platform              TEXT NOT NULL DEFAULT '',
					app                   TEXT NOT NULL DEFAULT '',
					action                TEXT NOT NULL DEFAULT '',
					body                  TEXT NOT NULL DEFAULT '',
					allow_all             INTEGER NOT NULL DEFAULT 0
				);
				""";
			if (Sqlite.OK != db.db.exec(ddl, null, out errmsg)) {
				GLib.warning("script create failed: %s", db.db.errmsg());
			}
			Argus.Shared.init_db_audit(db, "script");
			db.db.exec(
				"ALTER TABLE script ADD COLUMN platform TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script ADD COLUMN app TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script ADD COLUMN action TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script ADD COLUMN body TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script ADD COLUMN allow_all INTEGER NOT NULL DEFAULT 0;",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script ADD COLUMN description TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
			db.db.exec(
				"ALTER TABLE script DROP COLUMN filetype;",
				null, out errmsg);
		}
	}
}
