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
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301 USA
 */

namespace Argus.Agent.Monitoring
{
	/**
	 * Find the check names configured in local NRPE files.
	 *
	 * Skip checks that call check_nrpe directly or through a shell
	 * wrapper. The audit never runs a check or its script. Use
	 * {@link Client} to run one of the discovered names through NRPE.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var audit = new Argus.Agent.Monitoring.Audit();
	 * if (!audit.scan()) return 1;
	 * GLib.print("%s\n", new GLib.Variant.strv(audit.checks).print(false));
	 * }}}
	 */
	internal class Audit : GLib.Object
	{
		private Gee.ArrayQueue<GLib.File> pending { get; set; default = new Gee.ArrayQueue<GLib.File>(); }
		private Gee.TreeSet<string> names {
			get; set; default = new Gee.TreeSet<string>((a, b) => GLib.strcmp(a, b));
		}

		/**
		 * File or directory to start from. Defaults to the NRPE config.
		 */
		public string path { get; set; default = "/etc/nagios/nrpe.cfg"; }

		/**
		 * Sorted check names from the scan, with duplicates removed.
		 */
		public string[] checks { get; private set; default = {}; }

		/**
		 * Follow the includes from the configured path and fill checks.
		 *
		 * @return true on success, false if a file or directory cannot
		 *   be read. On failure, checks is empty.
		 */
		internal bool scan()
		{
			this.checks = {};
			this.pending.clear();
			this.names.clear();
			var visited = new Gee.HashSet<string>();
			this.pending.offer(GLib.File.new_for_path(this.path));
			while (!this.pending.is_empty) {
				var file = this.pending.poll();
				try {
					var info = file.query_info("standard::type,id::file", GLib.FileQueryInfoFlags.NONE);
					var id = info.get_attribute_string(GLib.FileAttribute.ID_FILE);
					if (!visited.add(id != null ? id : file.get_path())) {
						continue;
					}
					if (info.get_file_type() == GLib.FileType.DIRECTORY) {
						this.scan_directory(file);
						continue;
					}
					if (info.get_file_type() == GLib.FileType.REGULAR) {
						this.read_file(file);
					}
				} catch (GLib.Error e) {
					return false;
				}
			}
			this.checks = this.names.to_array();
			return true;
		}

		/**
		 * Read one file and collect its check names and includes.
		 *
		 * @param file configuration file to read
		 * @throws GLib.Error if the file cannot be read
		 */
		private void read_file(GLib.File file) throws GLib.Error
		{
			var contents = "";
			GLib.FileUtils.get_contents(file.get_path(), out contents);
			// Match a command, not the name in a comment or echo argument.
			var relay_call = """(?m)^[ \t]*(?:[A-Za-z_][A-Za-z_0-9]*="?\$\([ \t]*)?(?:(?:exec|command)[ \t]+)?"""
				+ """(?:"(?:[^"\r\n]*/)?check_nrpe"|'(?:[^'\r\n]*/)?check_nrpe'|"""
				+ """(?:[^ \t\r\n"'#=;|&<>]*/)?check_nrpe)(?=[ \t;&|<>)\r\n]|$)""";
			foreach (var raw_line in contents.split("\n")) {
				var line = raw_line.strip();
				if (line.has_prefix("#")) {
					continue;
				}
				var separator = line.index_of("=");
				if (separator < 0) {
					continue;
				}
				var key = line.substring(0, separator).chomp();
				var value = line.substring(separator + 1).strip();
				if (value == "") {
					continue;
				}
				if (key == "include" || key == "include_dir") {
					this.pending.offer(GLib.File.new_for_path(GLib.Filename.canonicalize(value,
						GLib.Path.get_dirname(file.get_path()))));
					continue;
				}
				if (!key.has_prefix("command[") || !key.has_suffix("]")) {
					continue;
				}
				var name = key.substring(8, key.length - 9);
				if (name == "" || !name.validate() || name.contains("!")) {
					continue;
				}
				var argv = new string[] {};
				try {
					GLib.Shell.parse_argv(value, out argv);
				} catch (GLib.ShellError e) {
					this.names.add(name);
					continue;
				}
				var index = 0;
				if (argv.length > 1 && (argv[0] == "exec" || argv[0] == "command")) {
					index++;
				}
				var program = GLib.Path.get_basename(argv[index]);
				if (program == "check_nrpe") {
					continue;
				}
				var script = argv[index];
				var shell = program == "sh" || program == "bash" || program == "dash";
				if (shell && argv.length > index + 1) {
					script = argv[index + 1];
				}
				// Don't guess at the daemon's working directory or PATH.
				if (!GLib.Path.is_absolute(script) || !GLib.FileUtils.test(script, GLib.FileTest.IS_REGULAR)) {
					this.names.add(name);
					continue;
				}
				var stream = GLib.FileStream.open(script, "rb");
				if (stream == null) {
					this.names.add(name);
					continue;
				}
				var data = new uint8[65537];
				var length = stream.read(data);
				unowned var text = (string) data;
				if (length < data.length && stream.error() == 0 && text.validate((ssize_t) length) &&
					(shell || GLib.Regex.match_simple(
						"""\A#![ \t]*(?:[^ \t\r\n]+/)?(?:env[ \t]+)?(?:ba|da|k|z)?sh(?=[ \t\r\n]|$)""", text)) &&
					GLib.Regex.match_simple(relay_call, text)) {
					continue;
				}
				this.names.add(name);
			}
		}

		/**
		 * Queue the .cfg files and subdirectories of one directory.
		 *
		 * @param directory included directory to list
		 * @throws GLib.Error if the directory cannot be read
		 */
		private void scan_directory(GLib.File directory) throws GLib.Error
		{
			var entries = directory.enumerate_children("standard::name,standard::type",
				GLib.FileQueryInfoFlags.NONE);
			for (var entry = entries.next_file(); entry != null; entry = entries.next_file()) {
				if (entry.get_file_type() == GLib.FileType.DIRECTORY ||
					(entry.get_file_type() == GLib.FileType.REGULAR && entry.get_name().has_suffix(".cfg"))) {
					this.pending.offer(directory.get_child(entry.get_name()));
				}
			}
			entries.close();
		}
	}
}
