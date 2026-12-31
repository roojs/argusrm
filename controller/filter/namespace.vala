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
 * Local filters for controller lists.
 *
 * {@link SystemInfo} filters one Machines row.
 * {@link SystemInfoTree} filters the nested Machines tree.
 * {@link DebPackages} filters the Debian package grid.
 * {@link RpmPackages} filters the RPM package grid.
 * {@link Programs} filters the Windows program grid.
 * {@link InterfaceAddresses} filters the per-machine interfaces grid.
 * {@link Distributables} filters the Distributables grid.
 * {@link Distribute} filters the installer grid by machine name
 * or logged-in user.
 * {@link Upgrade} filters the upgrade-all grid by platform tab,
 * by machines with a software update waiting, and by machine
 * name or logged-in user.
 * {@link Pairing} filters the registration list by address.
 *
 * == Example ==
 *
 * {{{
 * var filter = new Argus.Controller.Filters.SystemInfo();
 * }}}
 */
namespace Argus.Controller.Filters
{
	internal class NamespaceDoc {}
}
