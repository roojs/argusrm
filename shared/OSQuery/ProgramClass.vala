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

namespace Argus.Shared.OSQuery
{
	/**
	 * One software-tab category.
	 *
	 * Not a ''programs'' row. The agent sync does not write this
	 * table. {@link ref} is the source, a newline, and the name.
	 * {@link rating} is a {@link Rating} number.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.OSQuery.ProgramClass.init_db(db);
	 * }}}
	 */
	public class ProgramClass : GLib.Object
	{
		/**
		 * Category stored for one software-tab row.
		 *
		 * The number is ''program_class.rating''. {@link Rating.NONE}
		 * is not stored. A row with no ''program_class'' entry has
		 * no category.
		 */
	 
		public enum Rating
		{
			/**
			 * No category. This is the property default, so the
			 * flag column can install. It is not written to
			 * ''program_class''.
			 */
			NONE = 0,
			SYSTEM = 1,
			INSTALLED = 2,
			UNKNOWN = 3,
			BAD = 4,
			/**
			 * Controller-only after classify System while Hide system
			 * is on. Not sent to ''program_class'' or classify RPC.
			 */
			PENDING_SYSTEM = 5;

			/**
			 * Short name on a category button.
			 *
			 * System, Keep, Unknown, or Bad. No category is an
			 * empty string.
			 *
			 * @return the button label
			 */
			public unowned string label()
			{
				switch (this) {
					case SYSTEM:
					case PENDING_SYSTEM:
						return "System";
					case INSTALLED:
						return "Keep";
					case UNKNOWN:
						return "Unknown";
					case BAD:
						return "Bad";
					default:
						return "";
				}
			}

			/**
			 * Sentence for this category.
			 *
			 * The flag tooltip and the footer tooltip use this.
			 * No category is an empty string.
			 *
			 * @return the text the person sees
			 */
			public unowned string to_string()
			{
				switch (this) {
					case SYSTEM:
					case PENDING_SYSTEM:
						return "System - included with Windows";
					case INSTALLED:
						return "Keep - regular application";
					case UNKNOWN:
						return "Unknown - need to check";
					case BAD:
						return "Bad - this should probably be removed";
					default:
						return "";
				}
			}

			/**
			 * Symbolic icon for this category.
			 *
			 * System, Unknown, and Bad are icons shipped with the
			 * controller. Keep uses the select icon. The same names
			 * are used on every platform. No category is an empty
			 * string, which clears the flag.
			 *
			 * @return an icon name, or an empty string
			 */
			public unowned string icon()
			{
				switch (this) {
					case SYSTEM:
					case PENDING_SYSTEM:
						return "argus-program-system-symbolic";
					case INSTALLED:
						return "object-select-symbolic";
					case UNKNOWN:
						return "argus-program-unknown-symbolic";
					case BAD:
						return "argus-program-bad-symbolic";
					default:
						return "";
				}
			}

			/**
			 * Style class for this category's flag.
			 *
			 * No category is an empty string.
			 *
			 * @return a program- class name, or an empty string
			 */
			public unowned string css_class()
			{
				switch (this) {
					case SYSTEM:
					case PENDING_SYSTEM:
						return "program-system";
					case INSTALLED:
						return "program-installed";
					case UNKNOWN:
						return "program-unknown";
					case BAD:
						return "program-bad";
					default:
						return "";
				}
			}

			/**
			 * Set the icon properties on ''target''.
			 *
			 * Writes ''icon-name'', ''tooltip-text'', ''visible'',
			 * and ''css-classes''. Zero clears the icon.
			 *
			 * @param target object that shows the category
			 */
			public void show(Object target)
			{
				var icon_value = Value(typeof(string));
				var tip_value = Value(typeof(string));
				var shown = Value(typeof(bool));
				var classes = Value(typeof(string[]));
				icon_value.set_string("");
				tip_value.set_string("");
				shown.set_boolean(false);
				var current = Value(typeof(string[]));
				target.get_property("css-classes", ref current);
				string[] next = {};
				var existing = (string[]) current.get_boxed();
				if (existing != null) {
					foreach (unowned string item in existing) {
						if (item.has_prefix("program-")) {
							continue;
						}
						next += item;
					}
				}
				var icon_name = this.icon();
				icon_value.set_string(icon_name);
				tip_value.set_string(this.to_string());
				shown.set_boolean(icon_name != "");
				var css_name = this.css_class();
				if (css_name != "") {
					next += css_name;
				}
				classes.set_boxed(next);
				target.set_property("icon-name", icon_value);
				target.set_property("tooltip-text", tip_value);
				target.set_property("visible", shown);
				target.set_property("css-classes", classes);
			}
		}

		private static SQ.Database db;

		/**
		 * Create ''program_class''.
		 *
		 * @param database Argus database
		 */
		public static void init_db(SQ.Database database)
		{
			ProgramClass.db = database;
			database.exec("""
				CREATE TABLE IF NOT EXISTS program_class (
					ref     TEXT NOT NULL PRIMARY KEY,
					rating  INTEGER NOT NULL
				);
				""");
		}

		/**
		 * Register ''ProgramClass.classify''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"ProgramClass", typeof(ProgramClass),
				"classify", "iS"
			);
		}

		/**
		 * Store a software-tab category for the selected rows.
		 *
		 * A controller calls this. ''rating'' is a {@link Rating}
		 * number. Each entry in ''refs'' is the source, a newline,
		 * and the name. That is the software-tab row.
		 *
		 * @param request inbound RPC from a controller
		 * @param rating {@link Rating} value
		 * @param refs one source, newline, and name per selected row
		 */
		[CCode (cname = "argus_shared_os_query_program_class_classify")]
		public void classify(OLLMrpc.Request request, int rating, string[] refs)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (rating != Rating.SYSTEM && rating != Rating.INSTALLED &&
				rating != Rating.UNKNOWN && rating != Rating.BAD) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("Unknown category")
				});
				return;
			}
			var query = new SQ.Query<ProgramClass>(ProgramClass.db, "program_class");
			var stmt = query.selectPrepare("""
				INSERT OR REPLACE INTO program_class (
					ref,
					rating
				) VALUES (
					$ref,
					$rating
				)
				""");
			foreach (var key in refs) {
				if (key == null || key.index_of("\n") < 1) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST(
							"The row has no source and name")
					});
					return;
				}
				stmt.reset();
				stmt.clear_bindings();
				stmt.bind_text(stmt.bind_parameter_index("$ref"), key);
				stmt.bind_int(stmt.bind_parameter_index("$rating"), rating);
				string err = null;
				ProgramClass.db.db_mutex.lock();
				if (stmt.step() != Sqlite.DONE) {
					err = ProgramClass.db.db.errmsg();
				}
				ProgramClass.db.db_mutex.unlock();
				if (err != null) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST(err)
					});
					return;
				}
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
	}
}
