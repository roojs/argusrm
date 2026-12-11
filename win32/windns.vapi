/* Windows DNS-SD browse. Names match windns.h and winerror.h. */

[CCode (cprefix = "", lower_case_cprefix = "", cheader_filename = "windns-include.h")]
namespace WinDns {

	[CCode (cheader_filename = "windns-include.h")]
	public const uint16 DNS_TYPE_PTR;
	[CCode (cheader_filename = "windns-include.h")]
	public const uint32 DNS_QUERY_REQUEST_VERSION1;
	[CCode (cheader_filename = "windns-include.h")]
	public const int DNS_REQUEST_PENDING;
	[CCode (cheader_filename = "windns-include.h")]
	public const uint32 ERROR_SUCCESS;
	[CCode (cheader_filename = "windns-include.h")]
	public const uint32 ERROR_CANCELLED;

	[CCode (cprefix = "", cheader_filename = "windns-include.h", has_type_id = false)]
	public enum DNS_FREE_TYPE {
		DnsFreeFlat,
		DnsFreeRecordList,
		DnsFreeParsedMessageFields
	}

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_PTR_DATAW {
		public uint16* pNameHost;
	}

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_RECORDW {
		public DNS_RECORDW* pNext;
		public uint16* pName;
		public uint16 wType;
		public uint16 wDataLength;
		public uint32 Flags;
		public uint32 dwTtl;
		public uint32 dwReserved;
		[CCode (cname = "Data.PTR")]
		public DNS_PTR_DATAW DataPTR;
	}

	[CCode (cname = "PDNS_SERVICE_BROWSE_CALLBACK", cheader_filename = "windns-include.h", has_target = false)]
	public delegate void DNS_SERVICE_BROWSE_CALLBACK (uint32 status, void* context, DNS_RECORDW* record);

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_SERVICE_BROWSE_REQUEST {
		public uint32 Version;
		public uint32 InterfaceIndex;
		public uint16* QueryName;
		[CCode (delegate_target = false)]
		public unowned DNS_SERVICE_BROWSE_CALLBACK pBrowseCallback;
		public void* pQueryContext;
	}

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_SERVICE_CANCEL {
		public void* reserved;
	}

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_SERVICE_INSTANCE {
		public uint16* pszInstanceName;
		public uint16* pszHostName;
		public uint32* ip4Address;
		public void* ip6Address;
		public uint16 wPort;
		public uint16 wPriority;
		public uint16 wWeight;
		public uint32 dwPropertyCount;
		public uint16** keys;
		public uint16** values;
		public uint32 dwInterfaceIndex;
	}

	[CCode (cname = "PDNS_SERVICE_RESOLVE_COMPLETE", cheader_filename = "windns-include.h", has_target = false)]
	public delegate void DNS_SERVICE_RESOLVE_COMPLETE (uint32 status, void* context, DNS_SERVICE_INSTANCE* instance);

	[CCode (cheader_filename = "windns-include.h", has_type_id = false, destroy_function = "")]
	public struct DNS_SERVICE_RESOLVE_REQUEST {
		public uint32 Version;
		public uint32 InterfaceIndex;
		public uint16* QueryName;
		[CCode (delegate_target = false)]
		public unowned DNS_SERVICE_RESOLVE_COMPLETE pResolveCompletionCallback;
		public void* pQueryContext;
	}

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceBrowse (ref DNS_SERVICE_BROWSE_REQUEST request, ref DNS_SERVICE_CANCEL cancel);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceBrowseCancel (ref DNS_SERVICE_CANCEL cancel);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceResolve (ref DNS_SERVICE_RESOLVE_REQUEST request, ref DNS_SERVICE_CANCEL cancel);

	[CCode (cheader_filename = "windns-include.h")]
	public void DnsServiceFreeInstance (DNS_SERVICE_INSTANCE* instance);

	[CCode (cheader_filename = "windns-include.h")]
	public void DnsFree (void* data, DNS_FREE_TYPE free_type);

	[CCode (cname = "PDNS_SERVICE_REGISTER_COMPLETE", cheader_filename = "windns-include.h", has_target = false)]
	public delegate void DNS_SERVICE_REGISTER_COMPLETE (uint32 status, void* context, DNS_SERVICE_INSTANCE* instance);

	[CCode (cheader_filename = "windns-include.h", has_type_id = false,
		has_construct_function = false, destroy_function = "")]
	public struct DNS_SERVICE_REGISTER_REQUEST {
		public uint32 Version;
		public uint32 InterfaceIndex;
		public DNS_SERVICE_INSTANCE* pServiceInstance;
		[CCode (delegate_target = false)]
		public unowned DNS_SERVICE_REGISTER_COMPLETE pRegisterCompletionCallback;
		public void* pQueryContext;
		public bool unicastEnabled;

		public DNS_SERVICE_REGISTER_REQUEST (
			DNS_SERVICE_INSTANCE* instance,
			unowned DNS_SERVICE_REGISTER_COMPLETE callback,
			void* context = null,
			uint32 interface_index = 0,
			bool unicast_enabled = false)
		{
			this.Version = DNS_QUERY_REQUEST_VERSION1;
			this.InterfaceIndex = interface_index;
			this.pServiceInstance = instance;
			this.pRegisterCompletionCallback = callback;
			this.pQueryContext = context;
			this.unicastEnabled = unicast_enabled;
		}
	}

	[CCode (cheader_filename = "windns-include.h")]
	public DNS_SERVICE_INSTANCE* DnsServiceConstructInstance (string16 pszInstanceName,
		string16 pszHostName, uint32* ip4Address, void* ip6Address, uint16 wPort,
		uint16 wPriority, uint16 wWeight, uint32 dwPropertyCount,
		[CCode (array_length = false)] string16[]? keys,
		[CCode (array_length = false)] string16[]? values);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceRegister (ref DNS_SERVICE_REGISTER_REQUEST request, ref DNS_SERVICE_CANCEL cancel);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceDeRegister (ref DNS_SERVICE_REGISTER_REQUEST request, ref DNS_SERVICE_CANCEL cancel);
}
