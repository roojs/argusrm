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

/**
 * Check {@link Argus.Shared.OSQuery.DebPackages.compare}.
 */
class DebPackagesCompareTest
{
	static int main()
	{
		var row = new Argus.Shared.OSQuery.DebPackages();

		row.version = "1.0";
		if (row.compare("1.0", 8) != 0) {
			GLib.printerr("fail equal 1.0\n");
			return 1;
		}

		row.version = "1:1.0";
		if (row.compare("2.0", 8) != 1) {
			GLib.printerr("fail epoch 1:1.0 against 2.0\n");
			return 1;
		}

		row.version = "2.0";
		if (row.compare("1:1.0", 8) != -1) {
			GLib.printerr("fail epoch 2.0 against 1:1.0\n");
			return 1;
		}

		row.version = "1.2.3-10";
		if (row.compare("1.2.3-4", 8) != 1) {
			GLib.printerr("fail 1.2.3-10 against 1.2.3-4\n");
			return 1;
		}

		row.version = "1.2.3-4";
		if (row.compare("1.2.3-10", 8) != -1) {
			GLib.printerr("fail 1.2.3-4 against 1.2.3-10\n");
			return 1;
		}

		row.version = "1.22.18ubuntu2.10";
		if (row.compare("1.22.18ubuntu2.2", 8) != 1) {
			GLib.printerr("fail 1.22.18ubuntu2.10 against 1.22.18ubuntu2.2 depth 8\n");
			return 1;
		}

		row.version = "1.22.18ubuntu2.10";
		if (row.compare("1.22.18ubuntu2.2", 3) != 0) {
			GLib.printerr("fail 1.22.18ubuntu2.10 against 1.22.18ubuntu2.2 depth 3\n");
			return 1;
		}

		row.version = "5.2.37-1.1ubuntu2";
		if (row.compare("5.2.37-1.1ubuntu1", 8) != 1) {
			GLib.printerr("fail 5.2.37-1.1ubuntu2 against 5.2.37-1.1ubuntu1\n");
			return 1;
		}

		row.version = " 1:9.9p1-3ubuntu3.2 ";
		if (row.compare("9.9p1-3ubuntu3.2", 8) != 1) {
			GLib.printerr("fail strip and epoch on openssh\n");
			return 1;
		}

		GLib.print("ok debpackages-compare\n");
		return 0;
	}
}
