namespace Argus.Agent.Monitoring
{
	/**
	 * Transfer NRPE bytes over one local Linux TLS session.
	 *
	 * The caller supplies a loopback socket and the exchange deadline.
	 */
	internal class LocalTls : GLib.Object
	{
		private GLib.Socket socket;
		private GnuTLS.Session session;
		private GnuTLS.AnonClientCredentials anonymous;
		private GnuTLS.CertificateCredentials certificates;
		private bool ready = false;

		internal LocalTls(GLib.Socket socket) throws GLib.IOError
		{
			this.socket = socket;
			this.anonymous = GnuTLS.AnonClientCredentials.create();
			this.certificates = GnuTLS.CertificateCredentials.create();
			if (GnuTLS.gnutls_init(out this.session,
				GnuTLS.GNUTLS_CLIENT | GnuTLS.GNUTLS_NONBLOCK | GnuTLS.GNUTLS_NO_SIGNAL) < 0 ||
				GnuTLS.gnutls_set_default_priority_append(this.session, "+ANON-DH", null, 0) < 0 ||
				GnuTLS.gnutls_server_name_set(this.session, GnuTLS.ServerNameType.DNS,
					"localhost", "localhost".length) < 0 ||
				this.session.set_credentials(GnuTLS.CredentialsType.ANON, this.anonymous) < 0 ||
				this.session.set_credentials(GnuTLS.CredentialsType.CERTIFICATE, this.certificates) < 0) {
				throw new GLib.IOError.FAILED("Could not configure local NRPE TLS");
			}
			GnuTLS.gnutls_transport_set_int(this.session, socket.fd);
		}

		/**
		 * Handshake on first use, then transfer bytes until full or EOF.
		 *
		 * @param buffer source or destination buffer
		 * @param writing true to send the buffer, false to fill it
		 * @param cancellable cancellation for the entire NRPE exchange
		 * @return the number of bytes transferred
		 */
		internal async size_t transfer(
			uint8[] buffer,
			bool writing,
			GLib.Cancellable cancellable
		) throws GLib.Error {
			var offset = 0;
			while (offset < buffer.length) {
				cancellable.set_error_if_cancelled();
				ssize_t result;
				if (!this.ready) {
					result = yield this.handshake(cancellable);
					if (result == 0) {
						this.ready = true;
						continue;
					}
				} else {
					result = writing ? this.session.send(&buffer[offset], buffer.length - offset) :
						this.session.receive(&buffer[offset], buffer.length - offset);
					if (result == 0) {
						break;
					}
					if (result > 0) {
						offset += (int) result;
						continue;
					}
				}

				switch ((GnuTLS.ErrorCode) result) {
					case GnuTLS.ErrorCode.AGAIN:
						var source = this.socket.create_source(this.session.get_last_direction() == 0 ?
							GLib.IOCondition.IN : GLib.IOCondition.OUT, cancellable);
						source.set_callback((socket, condition) => {
							this.transfer.callback();
							return GLib.Source.REMOVE;
						});
						source.attach(GLib.MainContext.ref_thread_default());
						yield;
						continue;

					case GnuTLS.ErrorCode.INTERRUPTED:
						continue;

					case GnuTLS.ErrorCode.PULL_ERROR:
					case GnuTLS.ErrorCode.PUSH_ERROR:
					case GnuTLS.ErrorCode.UNEXPECTED_PACKET:
					case GnuTLS.ErrorCode.UNEXPECTED_PACKET_LENGTH:
					case GnuTLS.ErrorCode.UNSUPPORTED_VERSION_PACKET:
						if (!this.ready) {
							throw new GLib.TlsError.NOT_TLS("Local NRPE is not speaking TLS");
						}
						break;

					default:
						break;
				}
				if (!this.ready && result == GnuTLS.GNUTLS_E_PREMATURE_TERMINATION) {
					throw new GLib.TlsError.NOT_TLS("Local NRPE is not speaking TLS");
				}
				throw new GLib.IOError.FAILED("Local NRPE TLS: %s",
					((GnuTLS.ErrorCode) result).to_string());
			}
			return (size_t) offset;
		}

		private async int handshake(GLib.Cancellable cancellable) throws GLib.Error
		{
			var result = this.session.handshake();
			if (result != 0 || this.session.get_auth_type() == GnuTLS.CredentialsType.ANON) {
				return result;
			}

			// Loading system roots can touch disk.
			var trust = new GLib.Task(this, cancellable, (obj, task) => {
				this.handshake.callback();
			});
			trust.run_in_thread((task, obj, data, cancel) => {
				task.return_int(GnuTLS.gnutls_certificate_set_x509_system_trust(
					((LocalTls) obj).certificates));
			});
			yield;
			if (trust.propagate_int() < 0) {
				throw new GLib.IOError.FAILED("Could not load system trust for local NRPE TLS");
			}

			uint status;
			var verified = GnuTLS.gnutls_certificate_verify_peers(this.session, {
				{ GnuTLS.GNUTLS_DT_DNS_HOSTNAME, (uint8*) "localhost", 0 },
				{ GnuTLS.GNUTLS_DT_KEY_PURPOSE_OID, (uint8*) GnuTLS.GNUTLS_KP_TLS_WWW_SERVER, 0 }
			}, out status);
			if (verified < 0 || status != 0) {
				throw new GLib.IOError.FAILED("Local NRPE TLS: Certificate verification failed");
			}
			return result;
		}
	}
}
