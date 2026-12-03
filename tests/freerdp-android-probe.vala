/*
 * Android throwaway: FreeRDP startup against a known Remote Desktop listener.
 *
 * No Gtk, no management socket, no Relay.start.
 *
 * Usage:
 *   argus-freerdp-android-probe [HOST PORT [USER PASS]]
 *
 * HOST and PORT default to 192.168.88.244 3389. Empty user and password
 * become the placeholder pair probe / probe so NLA still runs.
 * Set HOME before launch. freerdp_context_new runs on a worker thread.
 */

[CCode (cheader_filename = "probe-frame.h")]
extern void argus_freerdp_android_probe_note (string text);

[CCode (cheader_filename = "probe-frame.h")]
extern void argus_freerdp_android_probe_allow_large_updates (void* settings);

[CCode (cheader_filename = "probe-frame.h")]
extern void argus_freerdp_android_probe_frame (void* data, int width, int height, int stride);

class FreerdpAndroidProbe
{
	private static bool frame_dirty;
	private static string host_name;
	private static string user_name;
	private static string password;
	private static uint16 port_no;

	public static int main(string[] args)
	{
		host_name = "192.168.88.244";
		port_no = 3389;
		user_name = "";
		password = "";
		if (args.length > 1) {
			host_name = args[1];
		}
		if (args.length > 2) {
			int parsed = 0;
			if (!int.try_parse(args[2], out parsed) || parsed < 1 || parsed > 65535) {
				GLib.printerr("freerdp probe: invalid port\n");
				return 1;
			}
			port_no = (uint16) parsed;
		}
		if (args.length > 3) {
			user_name = args[3];
		}
		if (args.length > 4) {
			password = args[4];
		}
		if (user_name == "" || password == "") {
			user_name = "probe";
			password = "probe";
			GLib.print("freerdp probe: using placeholder credentials\n");
		}
		var home = GLib.Environment.get_variable("HOME") ?? ".";
		var config = GLib.Path.build_filename(home, ".config");
		var cache = GLib.Path.build_filename(home, ".cache");
		GLib.Environment.set_variable("HOME", home, true);
		GLib.Environment.set_variable("XDG_CONFIG_HOME", config, true);
		GLib.Environment.set_variable("XDG_CACHE_HOME", cache, true);
		DirUtils.create_with_parents(GLib.Path.build_filename(config, "freerdp"), 0700);
		DirUtils.create_with_parents(GLib.Path.build_filename(cache, "freerdp"), 0700);
		var worker = new GLib.Thread<int>("freerdp-probe", () => {
			GLib.print("freerdp probe: worker home=%s\n", home);
			FreeRDP.register_addin_provider(FreeRDP.static_addin_loader, 0);
			var instance = new FreeRDP.Instance();
			if (!instance.context_new()) {
				GLib.print("freerdp probe: context_new failed\n");
				return 1;
			}
			GLib.print("freerdp probe: context_new ok\n");
			instance.PreConnect = FreerdpAndroidProbe.pre_connect;
			instance.PostConnect = FreerdpAndroidProbe.connected;
			instance.Authenticate = FreerdpAndroidProbe.authenticate;
			instance.VerifyCertificateEx = FreerdpAndroidProbe.verify;
			instance.VerifyChangedCertificateEx = FreerdpAndroidProbe.verify_changed;
			unowned FreeRDP.Settings settings = instance.context.settings;
			settings.set_bool(FreeRDP.SettingsBool.IgnoreCertificate, true);
			argus_freerdp_android_probe_allow_large_updates(settings);
			settings.set_bool(FreeRDP.SettingsBool.NlaSecurity, false);
			settings.set_bool(FreeRDP.SettingsBool.TlsSecurity, true);
			settings.set_bool(FreeRDP.SettingsBool.RdpSecurity, false);
			settings.set_string(FreeRDP.SettingsString.ServerHostname, host_name);
			settings.set_uint32(FreeRDP.SettingsUint32.ServerPort, port_no);
			settings.set_uint32(FreeRDP.SettingsUint32.DesktopWidth, 1280);
			settings.set_uint32(FreeRDP.SettingsUint32.DesktopHeight, 720);
			settings.set_uint32(FreeRDP.SettingsUint32.ColorDepth, 32);
			settings.set_bool(FreeRDP.SettingsBool.SupportMultitransport, false);
			settings.set_uint32(FreeRDP.SettingsUint32.MultitransportFlags, 0);
			settings.set_bool(FreeRDP.SettingsBool.BitmapCacheEnabled, true);
			settings.set_bool(FreeRDP.SettingsBool.BitmapCacheV3Enabled, true);
			settings.set_bool(FreeRDP.SettingsBool.RemoteFxCodec, false);
			settings.set_bool(FreeRDP.SettingsBool.NSCodec, false);
			settings.set_bool(FreeRDP.SettingsBool.SurfaceCommandsEnabled, false);
			settings.set_bool(FreeRDP.SettingsBool.SupportDynamicChannels, true);
			settings.set_bool(FreeRDP.SettingsBool.SupportGraphicsPipeline, false);
			settings.set_bool(FreeRDP.SettingsBool.GfxProgressive, false);
			settings.set_bool(FreeRDP.SettingsBool.GfxProgressiveV2, false);
			settings.set_bool(FreeRDP.SettingsBool.GfxH264, false);
			settings.set_bool(FreeRDP.SettingsBool.GfxAVC444, false);
			settings.set_bool(FreeRDP.SettingsBool.GfxAVC444v2, false);
			settings.set_bool(FreeRDP.SettingsBool.RedirectDrives, false);
			settings.set_bool(FreeRDP.SettingsBool.AudioPlayback, false);
			settings.set_bool(FreeRDP.SettingsBool.RedirectClipboard, false);
			var code = 2;
			if (!instance.connect()) {
				var err = FreeRDP.get_last_error(instance.context);
				var name = FreeRDP.get_last_error_name(err) ?? "";
				if (err == 0x00020014 || name.contains("LOGON")) {
					GLib.print("freerdp probe: startup ok, logon rejected 0x%08x %s\n", err, name);
					code = 0;
				} else {
					GLib.print("freerdp probe: connect failed 0x%08x %s\n", err, name);
					code = 2;
				}
			} else {
				unowned FreeRDP.Gdi? gdi = instance.context.gdi;
				var width = gdi == null ? 0 : gdi.width;
				var height = gdi == null ? 0 : gdi.height;
				GLib.print("freerdp probe: startup ok, connected %dx%d\n", width, height);
				argus_freerdp_android_probe_note("connected");
				var handles = new void*[64];
				while (!instance.shall_disconnect()) {
					var count = FreeRDP.get_event_handles(instance.context, handles, 64);
					if (count == 0) {
						argus_freerdp_android_probe_note("no handles");
						break;
					}
					var wait_ms = frame_dirty ? (uint32) 16 : (uint32) 100;
					var waited = WinPr.wait(count, handles, false, wait_ms);
					if (waited == WinPr.WAIT_FAILED) {
						argus_freerdp_android_probe_note("wait failed");
						break;
					}
					if (waited != WinPr.WAIT_TIMEOUT &&
						!FreeRDP.check_event_handles(instance.context)) {
						argus_freerdp_android_probe_note("check failed");
						break;
					}
					if (!frame_dirty) {
						continue;
					}
					unowned FreeRDP.Gdi? live = instance.context.gdi;
					if (live != null && live.width > 0 && live.height > 0) {
						argus_freerdp_android_probe_frame(live, live.width, live.height, (int) live.stride);
					}
					frame_dirty = false;
				}
				instance.disconnect();
				code = 0;
			}
			FreeRDP.gdi_free(instance);
			instance.context_free();
			return code;
		});
		return worker.join();
	}

	private static bool pre_connect(FreeRDP.Instance instance)
	{
		unowned FreeRDP.Context ctx = instance.context;
		FreeRDP.subscribe_channel_connected(ctx.pubSub, FreerdpAndroidProbe.channel_connected);
		FreeRDP.subscribe_channel_disconnected(ctx.pubSub, FreerdpAndroidProbe.channel_disconnected);
		return FreeRDP.client_load_addins(ctx.channels, ctx.settings);
	}

	private static bool connected(FreeRDP.Instance instance)
	{
		if (!FreeRDP.gdi_init(instance, FreeRDP.PIXEL_FORMAT_BGRX32)) {
			return false;
		}
		instance.context.update.EndPaint = FreerdpAndroidProbe.end_paint;
		instance.context.update.DesktopResize = FreerdpAndroidProbe.desktop_resize;
		return true;
	}

	private static bool end_paint(FreeRDP.Context context)
	{
		frame_dirty = true;
		return true;
	}

	private static bool desktop_resize(FreeRDP.Context context)
	{
		return true;
	}

	private static void channel_connected(void* context, FreeRDP.ChannelConnectedEventArgs e)
	{
		unowned FreeRDP.Context ctx = (FreeRDP.Context) context;
		if (e.name == FreeRDP.RDPGFX_DVC_CHANNEL_NAME && ctx.gdi != null) {
			FreeRDP.gdi_graphics_pipeline_init(ctx.gdi, e.pInterface);
		}
	}

	private static void channel_disconnected(void* context, FreeRDP.ChannelDisconnectedEventArgs e)
	{
		unowned FreeRDP.Context ctx = (FreeRDP.Context) context;
		if (e.name == FreeRDP.RDPGFX_DVC_CHANNEL_NAME && ctx.gdi != null) {
			FreeRDP.gdi_graphics_pipeline_uninit(ctx.gdi, e.pInterface);
		}
	}

	private static bool authenticate(
		FreeRDP.Instance instance,
		out string username,
		out string password,
		out string domain)
	{
		username = user_name;
		password = FreerdpAndroidProbe.password;
		domain = "";
		return username != "" && password != "";
	}

	private static uint32 verify(
		FreeRDP.Instance instance,
		string host,
		uint16 port,
		string common_name,
		string subject,
		string issuer,
		string fingerprint,
		uint32 flags)
	{
		return 2;
	}

	private static uint32 verify_changed(
		FreeRDP.Instance instance,
		string host,
		uint16 port,
		string common_name,
		string subject,
		string issuer,
		string new_fingerprint,
		string old_subject,
		string old_issuer,
		string old_fingerprint,
		uint32 flags)
	{
		return 2;
	}
}
