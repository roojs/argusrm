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
