[CCode (cheader_filename = "ldns/ldns.h", cprefix = "ldns_", lower_case_cprefix = "ldns_")]
namespace Ldns {
	[CCode (cname = "LDNS_STATUS_OK")]
	public const int STATUS_OK;
	[CCode (cname = "LDNS_RDF_TYPE_A")]
	public const int RDF_TYPE_A;
	[CCode (cname = "LDNS_RDF_TYPE_DNAME")]
	public const int RDF_TYPE_DNAME;
	[CCode (cname = "LDNS_RR_TYPE_A")]
	public const int RR_TYPE_A;
	[CCode (cname = "LDNS_RR_CLASS_IN")]
	public const int RR_CLASS_IN;
	[CCode (cname = "LDNS_RD")]
	public const uint16 RD;
	[CCode (cname = "LDNS_SECTION_ANSWER")]
	public const int SECTION_ANSWER;

	[SimpleType]
	[CCode (cname = "struct timeval", cheader_filename = "ldns/ldns.h", has_type_id = false)]
	public struct TimeVal {
		public time_t tv_sec;
		public long tv_usec;
	}

	[Compact]
	[CCode (cname = "ldns_resolver", free_function = "ldns_resolver_deep_free")]
	public class Resolver {
		[CCode (cname = "ldns_resolver_new")]
		public Resolver();
		[CCode (cname = "ldns_resolver_push_nameserver")]
		public int push_nameserver(Rdf address);
		public uint8 retrans {
			[CCode (cname = "ldns_resolver_set_retrans")]
			set;
		}
		public uint8 retry {
			[CCode (cname = "ldns_resolver_set_retry")]
			set;
		}
		[CCode (cname = "ldns_resolver_set_timeout")]
		public void set_timeout(TimeVal timeout);
		[CCode (cname = "ldns_resolver_query")]
		public Pkt? query(Rdf name, int type, int klass, uint16 flags);
	}

	[Compact]
	[CCode (cname = "ldns_rdf", free_function = "ldns_rdf_deep_free")]
	public class Rdf {
		[CCode (cname = "ldns_rdf_new_frm_str")]
		public static Rdf? from_str(int type, string str);
		[CCode (cname = "ldns_rdf_compare")]
		public static int compare(Rdf a, Rdf b);
		[CCode (cname = "ldns_rdf2str")]
		public static string? rdf2str(Rdf rdf);
	}

	[Compact]
	[CCode (cname = "ldns_rr", free_function = "")]
	public class Rr {
		[CCode (cname = "ldns_rr_a_address")]
		public unowned Rdf? a_address();
	}

	[Compact]
	[CCode (cname = "ldns_rr_list", free_function = "ldns_rr_list_deep_free")]
	public class RrList {
		[CCode (cname = "ldns_rr_list_rr_count")]
		public size_t count();
		[CCode (cname = "ldns_rr_list_rr")]
		public unowned Rr rr(size_t index);
	}

	[Compact]
	[CCode (cname = "ldns_pkt", free_function = "ldns_pkt_free")]
	public class Pkt {
		[CCode (cname = "ldns_pkt_rr_list_by_type")]
		public RrList? by_type(int type, int section);
	}
}
