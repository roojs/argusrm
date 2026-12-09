// Supplement the system gnutls.vapi without replacing it.
[CCode (cheader_filename = "gnutls/gnutls.h")]
namespace GnuTLS
{
	[CCode (cname = "GNUTLS_CLIENT")]
	internal const uint GNUTLS_CLIENT;
	[CCode (cname = "GNUTLS_NONBLOCK")]
	internal const uint GNUTLS_NONBLOCK;
	[CCode (cname = "GNUTLS_NO_SIGNAL")]
	internal const uint GNUTLS_NO_SIGNAL;
	[CCode (cname = "GNUTLS_DT_DNS_HOSTNAME")]
	internal const uint GNUTLS_DT_DNS_HOSTNAME;
	[CCode (cname = "GNUTLS_DT_KEY_PURPOSE_OID")]
	internal const uint GNUTLS_DT_KEY_PURPOSE_OID;
	[CCode (cname = "GNUTLS_KP_TLS_WWW_SERVER", cheader_filename = "gnutls/x509.h")]
	internal const string GNUTLS_KP_TLS_WWW_SERVER;
	[CCode (cname = "GNUTLS_E_PREMATURE_TERMINATION")]
	internal const int GNUTLS_E_PREMATURE_TERMINATION;

	[CCode (cname = "gnutls_typed_vdata_st", has_type_id = false)]
	internal struct VerifyData
	{
		[CCode (cname = "type")]
		public uint kind;
		public uint8* data;
		public uint size;
	}

	[CCode (cname = "gnutls_init")]
	internal int gnutls_init(out Session session, uint flags);
	[CCode (cname = "gnutls_transport_set_int")]
	internal void gnutls_transport_set_int(Session session, int fd);
	[CCode (cname = "gnutls_server_name_set")]
	internal int gnutls_server_name_set(Session session, ServerNameType type, string name, size_t length);
	[CCode (cname = "gnutls_set_default_priority_append")]
	internal int gnutls_set_default_priority_append(
		Session session,
		string priority,
		out unowned string? position,
		uint flags
	);
	[CCode (cname = "gnutls_certificate_set_x509_system_trust")]
	internal int gnutls_certificate_set_x509_system_trust(CertificateCredentials credentials);
	[CCode (cname = "gnutls_certificate_verify_peers")]
	internal int gnutls_certificate_verify_peers(
		Session session,
		[CCode (array_length_type = "uint")] VerifyData[] data,
		out uint status
	);
}
