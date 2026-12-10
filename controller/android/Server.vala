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
	 * Controller management-server row. PEMs live in a credential file.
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
		 * Load PEMs for {@link name} from the credential file.
		 */
		public override void load_certificates() throws GLib.Error
		{
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
			if (this.name == "") {
				throw new GLib.IOError.FAILED("server name is empty");
			}
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_path = GLib.Path.build_filename(
				app.config_dir, "credentials", this.name + ".json");
			if (!GLib.FileUtils.test(cred_path, GLib.FileTest.EXISTS)) {
				return;
			}
			var secret = "";
			GLib.FileUtils.get_contents(cred_path, out secret);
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
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_path = GLib.Path.build_filename(
				app.config_dir, "credentials", this.name + ".json");
			if (GLib.FileUtils.test(cred_path, GLib.FileTest.EXISTS)) {
				GLib.FileUtils.remove(cred_path);
			}
			this.pem_private_key = "";
			this.pem_client_certificate = "";
			this.pem_ca_certificate = "";
		}

		/**
		 * Write {@link pem_*} to the credential file.
		 */
		public override void store_certificates() throws GLib.Error
		{
			var json = Json.gobject_to_data(this, null);
			var app = (Argus.Controller.Application) GLib.Application.get_default();
			var cred_dir = GLib.Path.build_filename(app.config_dir, "credentials");
			if (GLib.DirUtils.create_with_parents(cred_dir, 0700) != 0) {
				throw new GLib.FileError.FAILED("Could not create the credentials directory");
			}
			var cred_path = GLib.Path.build_filename(cred_dir, this.name + ".json");
			GLib.FileUtils.set_contents(cred_path, json);
			GLib.FileUtils.chmod(cred_path, 0600);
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
