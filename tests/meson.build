# Test programs. The top-level meson.build includes this directory.
# Nothing here is installed, and none of it is in the default ninja target.
# meson test builds the registered programs. Name a target to build a probe.

if host_machine.system() != 'android'
	watch_test = executable(
		'argus-agent-watch',
		files('watch.vala', 'TlsClient.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'libsoup-3.0',
		],
		build_by_default: false,
		install: false,
	)
	test('agent-watch', watch_test, timeout: 10)
	sync_lag_test = executable(
		'argus-agent-sync-lag',
		files('sync-lag.vala', 'TlsClient.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'libsoup-3.0',
		],
		build_by_default: false,
		install: false,
	)
	test('agent-sync-lag', sync_lag_test, timeout: 15)
	debpackages_compare_test = executable(
		'argus-debpackages-compare',
		files('debpackages-compare.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_server_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('debpackages-compare', debpackages_compare_test, timeout: 10)
endif

if host_machine.system() == 'linux'
	controller_cli_hello_test = executable(
		'argus-controller-cli-hello',
		files('controller-cli-hello.vala'),
		paths_vala,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gio-unix-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0',
			'--pkg', 'libsoup-3.0', '--pkg', 'gio-unix-2.0',
		],
		export_dynamic: true,
		build_by_default: false,
		install: false,
	)
	test('controller-cli-hello', controller_cli_hello_test, timeout: 15, is_parallel: false)
	monitoring_audit_live = custom_target(
		'monitoring-audit-vala',
		input: files('../agent/Monitoring/Audit.vala'),
		output: 'monitoring-Audit.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	executable(
		'argus-monitoring-audit',
		files('monitoring-audit.vala'),
		monitoring_audit_live,
		dependencies: [dependency('gio-2.0'), dependency('gee-0.8')],
		vala_args: ['--pkg', 'gio-2.0', '--pkg', 'gee-0.8'],
		build_by_default: false,
		install: false,
	)
	monitoring_client_live = custom_target(
		'monitoring-client-vala',
		input: files('../agent/Monitoring/Client.vala'),
		output: 'monitoring-Client.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	monitoring_local_tls_live = custom_target(
		'monitoring-local-tls-vala',
		input: files('../agent/Monitoring/LocalTls.vala'),
		output: 'monitoring-LocalTls.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	executable(
		'argus-monitoring-client',
		files('monitoring-client.vala'),
		monitoring_client_live,
		monitoring_local_tls_live,
		nrpe_tls_bindings,
		dependencies: [dependency('gio-2.0'), nrpe_tls_dep],
		vala_args: ocrpc_vala_args + ['--pkg', 'gio-2.0', '-D', 'LINUX'],
		build_by_default: false,
		install: false,
	)

	# Valac writes C for a source outside this directory somewhere
	# other than Meson looks. Copy the live file into this build
	# so both agree.
	command_live = custom_target(
		'linux-command-vala',
		input: files('../agent/linux/Command.vala'),
		output: 'linux-Command.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	history_live = custom_target(
		'linux-history-vala',
		input: files('../agent/linux/Apt/History.vala'),
		output: 'linux-History.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	command_test = executable(
		'argus-agent-command',
		files('command.vala'),
		command_live,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
			dependency('gio-unix-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0',
			'--pkg', 'libsoup-3.0', '--pkg', 'gio-unix-2.0', '--pkg', 'posix',
		],
		build_by_default: false,
		install: false,
	)
	test('agent-command', command_test, timeout: 8, is_parallel: false)
	agent_download_live = custom_target(
		'agent-download-vala',
		input: files('../agent/Download.vala'),
		output: 'agent-Download.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	server_download_live = custom_target(
		'server-download-vala',
		input: files('../server/Net/Download.vala'),
		output: 'server-Download.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	download_test = executable(
		'argus-download',
		files('download.vala'),
		agent_download_live,
		server_download_live,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'libsoup-3.0',
			'-D', 'LINUX',
		],
		build_by_default: false,
		install: false,
	)
	test('download', download_test, timeout: 15)
	apt_history_test = executable(
		'argus-apt-history-test',
		files('apt-history.vala'),
		history_live,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'gio-2.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('apt-history', apt_history_test, timeout: 30)
	registration_wire_test = executable(
		'argus-registration-wire',
		files('registration-wire.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('registration-wire', registration_wire_test, timeout: 30)
	store_server_src = files('StoreServer.vala')
	registration_enroll_test = executable(
		'argus-registration-enroll',
		store_server_src,
		files('registration-enroll.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('registration-enroll', registration_enroll_test, timeout: 30)
	registration_bootstrap_test = executable(
		'argus-registration-bootstrap',
		store_server_src,
		files('registration-bootstrap.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('registration-bootstrap', registration_bootstrap_test, timeout: 30)
	registration_known_host_test = executable(
		'argus-registration-known-host',
		store_server_src,
		files('registration-known-host.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	test('registration-known-host', registration_known_host_test, timeout: 30)
	list_probe_server = custom_target(
		'list-probe-server-vala',
		input: files('../controller/linux/Server.vala'),
		output: 'list-probe-Server.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	debpackages_snapshot_server = custom_target(
		'debpackages-snapshot-server-vala',
		input: files('../controller/linux/Server.vala'),
		output: 'debpackages-snapshot-Server.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	executable(
		'argus-debpackages-snapshot-decode',
		files('debpackages-snapshot-decode.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	executable(
		'argus-debpackages-reply-snapshot',
		files('debpackages-reply-snapshot.vala'),
		debpackages_snapshot_server,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsecret-1'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
			'-D', 'LINUX', '--pkg', 'libsecret-1', '--pkg', 'posix',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	gnome_offtest = import('gnome')
	programs_offtest_resources = gnome_offtest.compile_resources(
		'programs-offtest-resources',
		'../controller/resources/argusrm.gresource.xml',
		source_dir: '../controller/resources',
		c_name: 'argus_programs_offtest_resources',
		build_by_default: false,
	)
	# Offline Windows programs grid repro — manual / xvfb; see
	# docs/bugs/2026-12-22-ISSUE-windows-programs-grid-freeze.md
	executable(
		'argus-programs-grid-offtest',
		files(
			'programs-grid-offtest.vala',
			'programs-grid-offtest-rpc.vala',
			'programs-grid-offtest-store.vala',
			'programs-grid-offtest-page.vala',
			'programs-grid-offtest-lib/server/Daemon.vala',
			'programs-grid-offtest-lib/tab/Base.vala',
			'programs-grid-offtest-lib/store/Base.vala',
			'programs-grid-offtest-lib/store/ColumnSchema.vala',
			'programs-grid-offtest-lib/store/KeyValue.vala',
			'programs-grid-offtest-lib/widget/HoldButton.vala',
			'programs-grid-offtest-lib/filter/Programs.vala',
		),
		programs_offtest_resources,
		list_probe_server,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gtk4'),
			dependency('libadwaita-1'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsecret-1'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
			'-D', 'LINUX', '--pkg', 'libsecret-1', '--pkg', 'posix',
			'--pkg', 'gtk4', '--pkg', 'libadwaita-1',
		],
		c_args: ocsqlite_c_args,
		export_dynamic: true,
		build_by_default: false,
		install: false,
	)
	# Manual throwaway; not registered with test() — needs live server + credentials.
	executable(
		'argus-list-probe',
		files('list-probe.vala'),
		list_probe_server,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsecret-1'),
			shared_cli_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
			'-D', 'LINUX', '--pkg', 'libsecret-1',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	executable(
		'argus-programs-exe-pipeline-mock',
		files('programs-exe-pipeline-mock.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gee-0.8'),
		],
		vala_args: ['--pkg', 'gee-0.8'],
		build_by_default: false,
		install: false,
	)
	if host_machine.system() == 'windows'
		programs_pe_winfileidentity_vala = custom_target(
			'programs-pe-winfileidentity-vala',
			input: files('../agent/SQT/WinFileIdentity.vala'),
			output: 'programs-pe-WinFileIdentity.vala',
			command: ['cp', '@INPUT@', '@OUTPUT@'],
		)
		programs_pe_exeenrich_vala = custom_target(
			'programs-pe-exeenrich-vala',
			input: files('../agent/windows/ExeEnrichment.vala'),
			output: 'programs-pe-ExeEnrichment.vala',
			command: ['cp', '@INPUT@', '@OUTPUT@'],
		)
		executable(
			'argus-programs-pe-pipeline-agent',
			files(
				'programs-pe-pipeline-agent.vala',
				'../win32/pe-authenticode.c',
			),
			programs_pe_winfileidentity_vala,
			programs_pe_exeenrich_vala,
			dependencies: [
				dependency('glib-2.0'),
				dependency('gobject-2.0'),
				dependency('gee-0.8'),
				shared_dep,
				ocrpc_dep,
				meson.get_compiler('c').find_library('crypt32'),
				meson.get_compiler('c').find_library('wintrust'),
			],
			vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
				'--vapidir', meson.project_source_root() / 'win32', '--pkg', 'win32',
				'-D', 'WINDOWS',
				'--pkg', 'gee-0.8', '--pkg', 'sqlite3',
			],
			c_args: ocsqlite_c_args + [
				'-I' + meson.project_source_root() / 'win32',
			],
			build_by_default: false,
			install: false,
		)
	endif
	# Manual throwaway; needs a copy of /var/lib/argusrm/argus.sqlite (see agent-list-offline.vala).
	executable(
		'argus-db-startup-probe',
		files('db-startup-probe.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_server_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
	executable(
		'argus-agent-list-offline',
		files('agent-list-offline.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_server_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args,
		build_by_default: false,
		install: false,
	)
elif host_machine.system() == 'android'
	executable(
		'argus-android-demo-session-probe',
		files('android-demo-session-probe.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ['--pkg', 'gee-0.8'],
		build_by_default: false,
		install: false,
	)
	android_probe_server = custom_target(
		'debpackages-android-probe-server-vala',
		input: files('../controller/android/Server.vala'),
		output: 'debpackages-android-probe-Server.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	executable(
		'argus-debpackages-android-list-probe',
		files('debpackages-android-list-probe.vala'),
		android_probe_server,
		files('../controller/android/android-gio-tls.c'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('gioopenssl', static: true, allow_fallback: false),
			shared_dep,
			ocrpc_dep,
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args + [
			'-I' + meson.project_source_root() / 'controller' / 'android',
		],
		build_by_default: false,
		install: false,
	)
	pkgconfig = find_program('pkg-config', native: false)
	freerdp_cflags = run_command(pkgconfig, '--cflags', 'freerdp3', check: true).stdout().split()
	freerdp_libs = run_command(pkgconfig, '--libs', 'freerdp3', check: true).stdout().split()
	freerdp_client_cflags = run_command(pkgconfig, '--cflags', 'freerdp-client3', check: true).stdout().split()
	freerdp_client_libs = run_command(pkgconfig, '--libs', 'freerdp-client3', check: true).stdout().split()
	winpr_cflags = run_command(pkgconfig, '--cflags', 'winpr3', check: true).stdout().split()
	winpr_libs = run_command(pkgconfig, '--libs', 'winpr3', check: true).stdout().split()
	freerdp_probe_dep = declare_dependency(
		compile_args: freerdp_cflags + freerdp_client_cflags + winpr_cflags,
		link_args: freerdp_libs + freerdp_client_libs + winpr_libs,
	)
	shared_library(
		'argus-freerdp-android-probe',
		files(
			'freerdp-android-probe.vala',
			'freerdp-android-app/probe-jni.c',
			'../shared/android/freerdp-android.c',
		),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			freerdp_probe_dep,
		],
		vala_args: [
			'--vapidir', meson.project_source_root() / 'server' / 'vapi',
			'--pkg', 'freerdp',
		],
		c_args: [
			'-I' + meson.project_source_root() / 'shared' / 'android',
			'-I' + meson.project_source_root() / 'tests' / 'freerdp-android-app',
		],
		link_args: ['-llog'],
		build_by_default: false,
		install: false,
	)
endif

if host_machine.system() == 'windows'
	# Manual throwaway. Runs the programs snapshot and enrichment
	# and prints the rows the agent would post. No server connection.
	programs_report_winfileidentity_vala = custom_target(
		'programs-report-winfileidentity-vala',
		input: files('../agent/SQT/WinFileIdentity.vala'),
		output: 'programs-report-WinFileIdentity.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	programs_report_exeenrich_vala = custom_target(
		'programs-report-exeenrich-vala',
		input: files('../agent/windows/ExeEnrichment.vala'),
		output: 'programs-report-ExeEnrichment.vala',
		command: ['cp', '@INPUT@', '@OUTPUT@'],
	)
	executable(
		'argus-programs-osquery-report',
		files(
			'programs-osquery-report.vala',
			'../win32/pe-authenticode.c',
		),
		programs_report_winfileidentity_vala,
		programs_report_exeenrich_vala,
		dependencies: [
			dependency('glib-2.0'),
			dependency('gobject-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			shared_dep,
			ocrpc_dep,
			meson.get_compiler('c').find_library('crypt32'),
			meson.get_compiler('c').find_library('wintrust'),
		],
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--vapidir', meson.project_source_root() / 'win32', '--pkg', 'win32',
			'-D', 'WINDOWS',
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
		],
		c_args: ocsqlite_c_args + [
			'-I' + meson.project_source_root() / 'win32',
		],
		build_by_default: false,
		install: false,
	)
endif
