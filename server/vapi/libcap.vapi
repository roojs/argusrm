/* Names match sys/prctl.h and sys/capability.h. sys/capability.h includes linux/capability.h. */

[CCode (cprefix = "", lower_case_cprefix = "", cheader_filename = "sys/prctl.h,sys/capability.h")]
namespace LibCap {

	public const int PR_SET_PDEATHSIG;
	public const int PR_GET_PDEATHSIG;
	public const int PR_GET_KEEPCAPS;
	public const int PR_SET_KEEPCAPS;

	[CCode (sentinel = "")]
	public int prctl (int option, ...);

	public const int CAP_CHOWN;
	public const int CAP_DAC_OVERRIDE;
	public const int CAP_DAC_READ_SEARCH;
	public const int CAP_FOWNER;
	public const int CAP_FSETID;
	public const int CAP_KILL;
	public const int CAP_SETGID;
	public const int CAP_SETUID;
	public const int CAP_SETPCAP;
	public const int CAP_LINUX_IMMUTABLE;
	public const int CAP_NET_BIND_SERVICE;
	public const int CAP_NET_BROADCAST;
	public const int CAP_NET_ADMIN;
	public const int CAP_NET_RAW;
	public const int CAP_IPC_LOCK;
	public const int CAP_IPC_OWNER;
	public const int CAP_SYS_MODULE;
	public const int CAP_SYS_RAWIO;
	public const int CAP_SYS_CHROOT;
	public const int CAP_SYS_PTRACE;
	public const int CAP_SYS_PACCT;
	public const int CAP_SYS_ADMIN;
	public const int CAP_SYS_BOOT;
	public const int CAP_SYS_NICE;
	public const int CAP_SYS_RESOURCE;
	public const int CAP_SYS_TIME;
	public const int CAP_SYS_TTY_CONFIG;
	public const int CAP_MKNOD;
	public const int CAP_LEASE;
	public const int CAP_AUDIT_WRITE;
	public const int CAP_AUDIT_CONTROL;
	public const int CAP_SETFCAP;
	public const int CAP_MAC_OVERRIDE;
	public const int CAP_MAC_ADMIN;
	public const int CAP_SYSLOG;
	public const int CAP_WAKE_ALARM;
	public const int CAP_BLOCK_SUSPEND;
	public const int CAP_AUDIT_READ;
	public const int CAP_PERFMON;
	public const int CAP_BPF;
	public const int CAP_CHECKPOINT_RESTORE;
	public const int CAP_LAST_CAP;

	[CCode (cname = "cap_flag_t", cprefix = "CAP_", has_type_id = false)]
	public enum CapFlag {
		EFFECTIVE,
		PERMITTED,
		INHERITABLE
	}

	[CCode (cname = "cap_flag_value_t", cprefix = "CAP_", has_type_id = false)]
	public enum CapFlagValue {
		CLEAR,
		SET
	}

	[Compact]
	[CCode (cname = "struct _cap_struct", free_function = "cap_free", has_type_id = false)]
	public class Cap {
		[CCode (cname = "cap_init")]
		public Cap ();
	}

	public int cap_set_flag (Cap cap, CapFlag flag, int ncap, [CCode (array_length = false)] int[] values, CapFlagValue value);
	public int cap_set_proc (Cap cap);
}
