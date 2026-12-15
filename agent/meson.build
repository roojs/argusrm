# NOTE: If you add/remove/change source files in this directory, you MUST also
# update docs/meson.build to include the same files in the valadoc input list.

deps = [
	shared_dep,
	dependency('gtk4'),
	dependency('libadwaita-1'),
]
sources = files(
	'namespace.vala',
	'Application.vala',
	'Connection.vala',
	'Monitoring/Client.vala',
	'Monitoring/Schedule.vala',
	'Download.vala',
	'SQT/Server.vala',
)
vala_args = ocrpc_vala_args + ocsqlite_vala_args + [
	'--pkg', 'gtk4', '--pkg', 'libadwaita-1', '--pkg', 'libsoup-3.0',
	'--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
]
# Android passes gee-0.8.vapi as a source via dependency('gee-0.8').
# --pkg=gee-0.8 looks for a host package and fails in the Pixiewood build.
if host_machine.system() != 'android'
	vala_args += ['--pkg', 'gee-0.8']
endif
c_args = ocsqlite_c_args

if host_machine.system() == 'linux'
	nrpe_tls_bindings = files('../vapi/gnutls-extra.vapi')
	nrpe_tls_sources = nrpe_tls_bindings + files('Monitoring/LocalTls.vala')
	nrpe_tls_dep = dependency('gnutls')
	deps += [dependency('gio-unix-2.0'), nrpe_tls_dep]
	sources += nrpe_tls_sources
	register_policy = configure_file(
		input: 'linux/org.roojs.ArgusAgent.register.policy.in',
		output: 'org.roojs.ArgusAgent.register.policy',
		configuration: {
			'AGENT_EXECUTABLE': agent_executable,
		},
	)
	sources += files(
		'Monitoring/Audit.vala',
		'OSQuery/Initialize.vala',
		'OSQuery/Execute.vala',
		'OSQuery/LoggedInUsers.vala',
		'OSQuery/InterfaceAddresses.vala',
		'OSQuery/Package.vala',
		'OSQuery/DebPackages.vala',
		'OSQuery/RpmPackages.vala',
		'linux/Programs.vala',
		'linux/WinFileIdentity.vala',
		'linux/Application.vala',
		'linux/LocalRegistration.vala',
		'linux/ServiceManager.vala',
		'SQT/Task.vala',
		'linux/Command.vala',
		'linux/PackageMonitor.vala',
		'linux/UserMonitor.vala',
		'linux/UpdatesAvailable.vala',
		'linux/Apt/History.vala',
		'linux/Apt/PackageExeValidator.vala',
		'linux/main.vala',
	)
	vala_args += [
		'-D', 'LINUX', '--pkg', 'gio-unix-2.0', '--pkg', 'posix',
	]
	install_data(
		register_policy,
		install_dir: get_option('datadir') / 'polkit-1' / 'actions',
	)
endif

if host_machine.system() == 'windows'
	deps += meson.get_compiler('c').find_library('advapi32')
	deps += meson.get_compiler('c').find_library('user32')
	deps += meson.get_compiler('c').find_library('shell32')
	deps += meson.get_compiler('c').find_library('psapi')
	deps += meson.get_compiler('c').find_library('wtsapi32')
	deps += meson.get_compiler('c').find_library('userenv')
	deps += meson.get_compiler('c').find_library('wevtapi')
	deps += meson.get_compiler('c').find_library('crypt32')
	deps += meson.get_compiler('c').find_library('wintrust')
	deps += meson.get_compiler('c').find_library('iphlpapi')
	deps += meson.get_compiler('c').find_library('ws2_32')
	deps += meson.get_compiler('c').find_library('ole32')
	deps += meson.get_compiler('c').find_library('oleaut32')
	deps += meson.get_compiler('c').find_library('uuid')
	sources += win32_c_sources
	sources += files(
		'../shared/windows/session.c',
		'../shared/windows/rdp.c',
	)
	sources += files(
		'OSQuery/Initialize.vala',
		'OSQuery/Execute.vala',
		'OSQuery/Package.vala',
		'OSQuery/DebPackages.vala',
		'OSQuery/RpmPackages.vala',
		'windows/Programs.vala',
		'SQT/WinFileIdentity.vala',
		'windows/ExeEnrichment.vala',
		'windows/Application.vala',
		'windows/DesktopShare.vala',
		'windows/TrayServer.vala',
		'windows/Service.vala',
		'windows/tray/Tray.vala',
		'windows/Task.vala',
		'windows/Command.vala',
		'windows/PackageMonitor.vala',
		'windows/UserMonitor.vala',
		'windows/UpdatesAvailable.vala',
		'windows/main.vala',
		'Rdp/Tunnel.vala',
		'windows/Adapter.vala',
	)
	gnome = import('gnome')
	agent_icon_resources = gnome.compile_resources(
		'argus-agent-icons',
		meson.project_source_root() / 'pixmaps' / 'argus-icons.gresource.xml',
		source_dir: meson.project_source_root(),
		c_name: 'argus_agent_icons',
	)
	sources += agent_icon_resources
	agent_windows_resources = gnome.compile_resources(
		'argus-agent-windows',
		meson.project_source_root() / 'agent' / 'windows' / 'resources' / 'argus-windows.gresource.xml',
		source_dir: meson.project_source_root() / 'agent' / 'windows' / 'resources',
		c_name: 'argus_agent_windows',
	)
	sources += agent_windows_resources
	vala_args += win32_vala_args + ['-D', 'WINDOWS']
	c_args += [
		'-D_WIN32_WINNT=0x0601',
		'-D_WIN32_IE=0x0601',
		'-I' + meson.project_source_root() / 'shared' / 'windows',
	] + win32_c_args
	win_mod = import('windows')
	sources += win_mod.compile_resources(
		files('../packaging/windows/argusrm.rc'),
		include_directories: include_directories('../packaging/windows'),
	)
endif

if host_machine.system() == 'android'
	# A phone can register and then sends no inventory. osquery publishes
	# no Android package. The agent is not built until a phone can report.
	message('Android agent is not built')
else
	installed_name = 'argus-agent'
	if host_machine.system() == 'linux'
		installed_name = 'argusrm-agent-gtk'
	endif
	executable(
		installed_name,
		sources,
		dependencies: deps,
		export_dynamic: true,
		vala_args: vala_args,
		c_args: c_args,
		install: true,
	)
	if host_machine.system() == 'linux'
		# Same classes as the desktop agent, without the registration window.
		# Left out of valadoc because the type names are already documented.
		executable(
			'argusrm-agent',
			files(
				'namespace.vala',
				'Application.vala',
				'Connection.vala',
				'Download.vala',
				'SQT/Server.vala',
				'SQT/Task.vala',
				'Monitoring/Audit.vala',
				'Monitoring/Client.vala',
				'Monitoring/Schedule.vala',
				'OSQuery/Initialize.vala',
				'OSQuery/Execute.vala',
				'OSQuery/LoggedInUsers.vala',
				'OSQuery/InterfaceAddresses.vala',
				'OSQuery/Package.vala',
				'OSQuery/DebPackages.vala',
				'OSQuery/RpmPackages.vala',
				'linux/Programs.vala',
				'linux/WinFileIdentity.vala',
				'linux/Application.cli.vala',
				'linux/ServiceManager.vala',
				'linux/Command.vala',
				'linux/PackageMonitor.vala',
				'linux/UserMonitor.vala',
				'linux/UpdatesAvailable.vala',
				'linux/Apt/History.vala',
				'linux/Apt/PackageExeValidator.vala',
				'linux/main.vala',
			),
			nrpe_tls_sources,
			dependencies: [
				shared_cli_dep,
				dependency('gio-unix-2.0'),
				nrpe_tls_dep,
			],
			vala_args: ocrpc_vala_args + ocsqlite_vala_args + [
				'--pkg', 'gee-0.8', '--pkg', 'libsoup-3.0',
				'--pkg', 'json-glib-1.0', '--pkg', 'sqlite3',
				'--pkg', 'gio-unix-2.0', '--pkg', 'posix',
				'-D', 'LINUX',
			],
			c_args: c_args,
			install: true,
		)
	endif
endif
