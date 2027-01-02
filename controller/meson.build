# NOTE: If you add/remove/change source files in this directory, you MUST also
# update docs/meson.build to include the same files in the valadoc input list.

gnome = import('gnome')
controller_resources = gnome.compile_resources(
	'argus-controller-resources',
	'resources/argusrm.gresource.xml',
	source_dir: 'resources',
	c_name: 'argus_controller_resources',
)
controller_icon_resources = gnome.compile_resources(
	'argus-controller-icons',
	meson.project_source_root() / 'pixmaps' / 'argus-icons.gresource.xml',
	source_dir: meson.project_source_root(),
	c_name: 'argus_controller_icons',
)

deps = [
	dependency('glib-2.0'),
	dependency('gobject-2.0'),
	dependency('gio-2.0'),
	dependency('gee-0.8'),
	dependency('json-glib-1.0'),
	dependency('libsoup-3.0'),
	dependency('gtk4'),
	dependency('libadwaita-1'),
	ocrpc_dep,
]
deps += shared_dep
deps += dependency('libdex-1')
controller_vala_args = ocrpc_vala_args + ocsqlite_vala_args + [
	'--pkg', 'json-glib-1.0', '--pkg', 'libsoup-3.0',
	'--pkg', 'sqlite3',
	'--pkg', 'gtk4', '--pkg', 'libadwaita-1',
	'--pkg', 'libdex-1',
]
# FreeRDP is the desktop picture. The Windows controller does not link it.
if host_machine.system() != 'windows'
	dependency('freerdp3')
	dependency('freerdp-client3')
	dependency('winpr3')
	pkgconfig = find_program('pkg-config', native: false)
	freerdp_cflags = run_command(pkgconfig, '--cflags', 'freerdp3', check: true).stdout().split()
	freerdp_libs = run_command(pkgconfig, '--libs', 'freerdp3', check: true).stdout().split()
	freerdp_client_cflags = run_command(pkgconfig, '--cflags', 'freerdp-client3', check: true).stdout().split()
	freerdp_client_libs = run_command(pkgconfig, '--libs', 'freerdp-client3', check: true).stdout().split()
	winpr_cflags = run_command(pkgconfig, '--cflags', 'winpr3', check: true).stdout().split()
	winpr_libs = run_command(pkgconfig, '--libs', 'winpr3', check: true).stdout().split()
	deps += declare_dependency(
		compile_args: freerdp_cflags + freerdp_client_cflags + winpr_cflags,
		link_args: freerdp_libs + freerdp_client_libs + winpr_libs,
	)
	controller_vala_args += [
		'--vapidir', meson.project_source_root() / 'server' / 'vapi',
		'--pkg', 'freerdp',
	]
endif
controller_c_args = ocsqlite_c_args
# Android passes gee-0.8.vapi as a source via dependency('gee-0.8').
# --pkg=gee-0.8 looks for a host package and fails in the Pixiewood build.
if host_machine.system() == 'android'
	if not meson.version().version_compare('>=1.8.0')
		error('Android requires Meson >= 1.8.0 for android_exe_type')
	endif
	gioopenssl_dep = dependency('gioopenssl', static: true, allow_fallback: false)
	deps += gioopenssl_dep
	controller_vala_args += [
		'-D', 'ANDROID',
		'--vapidir', meson.project_source_root() / 'android' / 'vapi',
		'--pkg', 'gioopenssl',
	]
	controller_c_args += ['-I' + meson.current_source_dir() / 'android']
	controller_c_args += [
		'-I' + meson.project_source_root() / 'shared' / 'android',
	]
else
	controller_vala_args += ['--pkg', 'gee-0.8']
endif
if host_machine.system() == 'linux'
	controller_vala_args += ['-D', 'LINUX', '--pkg', 'posix', '--pkg', 'libsecret-1']
	deps += dependency('libsecret-1')
	register_policy = configure_file(
		input: 'linux/org.roojs.ArgusController.register.policy.in',
		output: 'org.roojs.ArgusController.register.policy',
		configuration: {
			'CONTROLLER_EXECUTABLE': bindir / 'argusrm-controller',
		},
	)
	install_data(
		register_policy,
		install_dir: get_option('datadir') / 'polkit-1' / 'actions',
	)
endif
if host_machine.system() != 'android'
	deps += dependency('xlsxwriter')
	controller_vala_args += [
		'--vapidir', meson.project_source_root() / 'vapi',
		'--pkg', 'xlsxwriter',
	]
	controller_c_args += ['-I' + meson.project_source_root() / 'vapi']
endif
sources = files(
	'namespace.vala',
	'Demo/namespace.vala',
	'About.vala',
	'Command.vala',
	'dialog/Bootstrap.vala',
	'Session.vala',
	'dialog/Pairing.vala',
	'dialog/Repository.vala',
	'dialog/Upload.vala',
	'dialog/Distribute.vala',
	'dialog/PackageMachines.vala',
	'dialog/Upgrade.vala',
	'dialog/AptDepends.vala',
	'dialog/EditMonitor.vala',
	'widget/HoldButton.vala',
	'widget/HeaderBar.vala',
	'widget/CategoryBar.vala',
	'widget/MachineDrop.vala',
	'widget/DashboardButton.vala',
	'widget/DashboardIssue.vala',
	'widget/CompanyCard.vala',
	'store/ColumnSchema.vala',
	'store/Base.vala',
	'store/KeyValueData.vala',
	'store/KeyValue.vala',
	'store/Agent.vala',
	'store/SystemInfo.vala',
	'store/Users.vala',
	'store/Groups.vala',
	'store/InterfaceAddresses.vala',
	'store/DebPackages.vala',
	'store/RpmPackages.vala',
	'store/Programs.vala',
	'store/Repository.vala',
	'store/Script.vala',
	'store/Distributable.vala',
	'store/Distribute.vala',
	'store/UpgradeMachines.vala',
	'store/PackageMachines.vala',
	'store/AptDepends.vala',
	'store/MachineGeneral.vala',
	'store/CompanyPlatform.vala',
	'store/MonitorState.vala',
	'store/Mounts.vala',
	'store/TaskTarget.vala',
	'store/Pairing.vala',
	'store/Server.vala',
	'store/Monitoring/Issues.vala',
	'store/Monitoring/Services.vala',
	'store/Monitoring/EditAssets.vala',
	'store/Monitoring/EditResolutions.vala',
	'store/Monitoring/AgentChecks.vala',
	'filter/namespace.vala',
	'filter/SystemInfo.vala',
	'filter/SystemInfoTree.vala',
	'filter/DebPackages.vala',
	'filter/RpmPackages.vala',
	'filter/Programs.vala',
	'filter/Users.vala',
	'filter/Groups.vala',
	'filter/Mounts.vala',
	'filter/InterfaceAddresses.vala',
	'filter/Tasks.vala',
	'filter/Distributables.vala',
	'filter/Scripts.vala',
	'filter/MonitorIssues.vala',
	'filter/MonitorServices.vala',
	'filter/EditAssets.vala',
	'filter/EditResolutions.vala',
	'filter/AgentChecks.vala',
	'filter/Distribute.vala',
	'filter/PackageMachines.vala',
	'filter/Upgrade.vala',
	'filter/AptDepends.vala',
	'filter/Pairing.vala',
	'tab/Register/namespace.vala',
	'tab/Register/Agent.vala',
	'tab/Register/Current.vala',
	'tab/Register/Pending.vala',
	'tab/Pairing.vala',
	'tab/Assets.vala',
	'tab/Asset/namespace.vala',
	'tab/Asset/Machine/namespace.vala',
	'tab/Asset/Machine/General.vala',
	'tab/Asset/Machine/Users.vala',
	'tab/Asset/Machine/Groups.vala',
	'tab/Asset/Machine/DebPackages.vala',
	'tab/Asset/Machine/RpmPackages.vala',
	'tab/Asset/Machine/Programs.vala',
	'tab/Asset/Machine/InterfaceAddresses.vala',
	'tab/Asset/Machine/Storage.vala',
	'tab/Asset/Machine/Monitors.vala',
	'tab/Asset/Machine/Detail.vala',
	'tab/Asset/SystemInfo.vala',
	'tab/Asset/Software.vala',
	'tab/Asset/DebPackages.vala',
	'tab/Asset/RpmPackages.vala',
	'tab/Asset/Programs.vala',
	'tab/Base.vala',
	'tab/column_renderer/ColumnRenderer.vala',
	'tab/column_renderer/TreeMachine.vala',
	'tab/column_renderer/Status.vala',
	'tab/column_renderer/InstalledStatus.vala',
	'tab/column_renderer/MonitorStatus.vala',
	'tab/column_renderer/MachineName.vala',
	'tab/column_renderer/ControllerKind.vala',
	'tab/CompanyDashboard.vala',
	'tab/Companies.vala',
	'tab/Repository.vala',
	'tab/DistributableDetail.vala',
	'tab/Distributables.vala',
	'tab/ScriptDetail.vala',
	'tab/Scripts.vala',
	'tab/Monitoring/Issues.vala',
	'tab/Monitoring/Output.vala',
	'tab/Monitoring/Services.vala',
	'tab/Monitoring/EditAssets.vala',
	'tab/Monitoring/EditResolutions.vala',
	'tab/Monitoring/EditSettings.vala',
	'tab/Monitoring/EditMachine.vala',
	'tab/Monitoring/Page.vala',
	'tab/Settings.vala',
	'tab/Tasks.vala',
	'tab/UpgradeMachines.vala',
	'TabList.vala',
)
if host_machine.system() == 'windows'
	sources += files('windows/Server.vala')
elif host_machine.system() == 'android'
	sources += files('android/Server.vala')
else
	sources += files('linux/Server.vala')
endif
sources += files(
	'Demo/Session.vala',
	'Demo/Rows.vala',
)
if host_machine.system() == 'android'
	sources += files('android/Demo/Setup.vala')
else
	sources += files('Demo/Setup.vala')
endif
if host_machine.system() != 'windows'
	sources += files(
		'Rdp/Viewer.vala',
		'Rdp/Screen.vala',
		'tab/Rdp.vala',
	)
endif
if host_machine.system() != 'android'
	sources += files('../shared/xlsxwriter_vala_unref.c')
endif
if host_machine.system() == 'android'
	sources += files(
		'android/Application.vala',
		'android/Window.vala',
		'android/android-gio-tls.c',
		'android/back.c',
	)
else
	sources += files(
		'Application.vala',
		'Window.vala',
	)
endif
if host_machine.system() == 'windows'
	controller_vala_args += win32_vala_args + ['-D', 'WINDOWS']
	controller_c_args += ['-I' + meson.project_source_root() / 'win32']
	deps += meson.get_compiler('c').find_library('crypt32')
	deps += meson.get_compiler('c').find_library('advapi32')
	sources += files('../win32/controller-credential.c')
	sources += files('windows/namespace.vala', 'windows/Rdp.vala')
	win_mod = import('windows')
	sources += win_mod.compile_resources(
		files('../packaging/windows/argusrm.rc'),
		include_directories: include_directories('../packaging/windows'),
	)
endif
if host_machine.system() == 'android'
	executable(
		'argus-controller',
		sources,
		controller_resources,
		controller_icon_resources,
		files('android/main.vala'),
		dependencies: deps,
		c_args: controller_c_args,
		vala_args: controller_vala_args,
		android_exe_type: 'application',
		install: true,
		install_dir: get_option('libdir'),
	)
elif host_machine.system() == 'windows'
	argusrm_controller = executable(
		'argusrm-controller',
		sources,
		controller_resources,
		controller_icon_resources,
		files('main.vala'),
		dependencies: deps,
		c_args: controller_c_args,
		vala_args: controller_vala_args,
		install: true,
		win_subsystem: 'windows',
	)
else
	argusrm_controller = executable(
		'argusrm-controller',
		sources,
		controller_resources,
		controller_icon_resources,
		files('main.vala'),
		dependencies: deps,
		c_args: controller_c_args,
		vala_args: controller_vala_args,
		install: true,
	)
endif
if host_machine.system() == 'linux'
	registration_controller_cli_test = executable(
		'argus-registration-controller-cli',
		files('tests/registration-controller-cli.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
		],
		build_by_default: false,
		install: false,
	)
	server_for_cli_test = join_paths(meson.project_build_root(), 'server', 'argusrm-server')
	test(
		'registration-controller-cli',
		registration_controller_cli_test,
		args: [server_for_cli_test],
		depends: argusrm_controller,
		timeout: 60,
		is_parallel: false,
	)
	command_test = executable(
		'argus-controller-command',
		files('tests/command.vala', 'Command.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
			dependency('gio-unix-2.0'),
			dependency('gee-0.8'),
			dependency('json-glib-1.0'),
			dependency('libsoup-3.0'),
			dependency('gtk4'),
			dependency('libadwaita-1'),
			dependency('sqlite3'),
			meson.get_compiler('c').find_library('ocrpc'),
			shared_dep,
		],
		c_args: ocsqlite_c_args,
		vala_args: ocrpc_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'json-glib-1.0',
			'--pkg', 'libsoup-3.0', '--pkg', 'gio-unix-2.0',
			'--pkg', 'gtk4', '--pkg', 'libadwaita-1',
			'--pkg', 'sqlite3', '--pkg', 'ocsqlite',
		],
		build_by_default: false,
		install: false,
	)
	test('controller-command', command_test, timeout: 10, is_parallel: false)
	system_info_tree_test = executable(
		'argus-controller-system-info-tree',
		files('tests/system-info-tree.vala'),
		dependencies: [
			dependency('glib-2.0'),
			dependency('gio-2.0'),
			dependency('gee-0.8'),
			meson.get_compiler('c').find_library('ocrpc'),
			shared_dep,
		],
		c_args: ocsqlite_c_args,
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'ocsqlite',
		],
		build_by_default: false,
		install: false,
	)
	test('controller-system-info-tree', system_info_tree_test, timeout: 10)
	# Command-line controller for the server package. No GTK.
	# Left out of valadoc because the type name is already documented.
	executable(
		'argusrm-controller-cli',
		files(
			'namespace.vala',
			'cli/Application.vala',
			'cli/main.vala',
			'cli/Pin.vala',
			'Agents.vala',
			'Command.vala',
		),
		dependencies: [
			shared_cli_dep,
			dependency('gio-unix-2.0'),
		],
		c_args: ocsqlite_c_args,
		vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
			'--pkg', 'gee-0.8', '--pkg', 'libsoup-3.0',
			'--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
			'--pkg', 'gio-unix-2.0', '--pkg', 'posix',
			'-D', 'LINUX',
		],
		install: true,
	)
endif
