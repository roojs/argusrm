# NOTE: If you add/remove/change source files in this directory, you MUST also
# update docs/meson.build to include the same files in the valadoc input list.

# The server links shared_server_dep. That library has the database rows.
# The command-line agent links shared_cli_dep. That library adds Linux
# broadcast browse and does not link GTK.
# GTK, Adwaita, libsecret, and the controller registration result
# belong to the agent and controller library in shared_dep.
shared_deps = [
	dependency('glib-2.0'),
	dependency('gobject-2.0'),
	dependency('gio-2.0'),
	dependency('gee-0.8'),
	dependency('json-glib-1.0'),
	dependency('libsoup-3.0'),
	dependency('sqlite3'),
	ocrpc_dep,
	ocsqlite_dep,
]
shared_osquery_sources = files(
	'SQ/Interface.vala',
	'OSQuery/namespace.vala',
	'OSQuery/AgentInfo.vala',
	'OSQuery/Row.vala',
	'OSQuery/Package.vala',
	'OSQuery/SystemInfo.vala',
	'OSQuery/CpuInfo.vala',
	'OSQuery/Uptime.vala',
	'OSQuery/Mounts.vala',
	'OSQuery/LoggedInUsers.vala',
	'OSQuery/Users.vala',
	'OSQuery/Groups.vala',
	'OSQuery/UserGroups.vala',
	'OSQuery/InterfaceAddresses.vala',
	'OSQuery/OsVersion.vala',
	'OSQuery/DebPackages.vala',
	'OSQuery/RpmPackages.vala',
	'OSQuery/Programs.vala',
	'OSQuery/ProgramClass.vala',
	'OSQuery/PackageUpdates.vala',
	'OSQuery/AptSources.vala',
	'OSQuery/AptExplicitInstall.vala',
)
shared_sqt_sources = files(
	'SQT/namespace.vala',
	'SQT/Task.vala',
	'SQT/TaskTarget.vala',
	'SQT/Script.vala',
	'SQT/ScriptPerm.vala',
	'SQT/ScriptRepository.vala',
	'SQT/Distributable.vala',
	'SQT/DistributableVersion.vala',
	'SQT/AptUrl.vala',
	'SQT/AptPkg.vala',
	'SQT/AptPkgDepends.vala',
	'SQT/MonitorGroup.vala',
	'SQT/MonitorGroupMember.vala',
	'SQT/MonitorService.vala',
	'SQT/MonitorResolution.vala',
	'SQT/MonitorCheck.vala',
	'SQT/MonitorState.vala',
	'SQT/Server.vala',
)
shared_sqv_sources = files(
	'SQV/namespace.vala',
	'SQV/DistributeMachine.vala',
	'SQV/PackageMachine.vala',
	'SQV/ProgramMatrix.vala',
	'SQV/MachineSheet.vala',
	'SQV/MachineGeneral.vala',
	'SQV/Company.vala',
	'SQV/AptDepends.vala',
	'SQV/MonitorAsset.vala',
	'SQV/MonitorSummary.vala',
)
shared_core_sources = files(
	'namespace.vala',
	'Monitoring/CheckStatus.vala',
	'Rdp.vala',
	'Agent.vala',
	'ConnectionStatus.vala',
	'AgentPending.vala',
	'OsReleases.vala',
)
if host_machine.system() != 'android'
	shared_core_sources += files('Tls.vala')
	shared_deps += dependency('gnutls')
endif
shared_core_sources += paths_vala
shared_core_sources += shared_osquery_sources
shared_core_sources += shared_sqt_sources
shared_core_sources += shared_sqv_sources
if host_machine.system() == 'linux'
	shared_core_sources += files('linux/Net/Route.vala', 'linux/Restart.vala')
elif host_machine.system() == 'windows'
	shared_core_sources += files('windows/Net/Route.vala')
elif host_machine.system() == 'android'
	shared_core_sources += files('android/Net/Route.vala')
endif
shared_vala_args = ocrpc_vala_args + ocsqlite_vala_args + [
	'--pkg', 'sqlite3',
]
shared_c_args = ocsqlite_c_args

if host_machine.system() == 'linux'
	libnl = dependency('libnl-3.0')
	nl_route = meson.get_compiler('c').find_library('nl-route-3', required: false)
	if not nl_route.found()
		nl_route = declare_dependency(link_args: ['-l:libnl-route-3.so.200'])
	endif
	shared_deps += [libnl, nl_route]
	shared_vala_args += [
		'-D', 'LINUX', '--pkg', 'posix', '--pkg', 'linux',
		'--vapidir', meson.project_source_root() / 'server/vapi',
		'--pkg', 'libnl-3.0',
	]
endif

if host_machine.system() != 'android'
	ldns = dependency('ldns')
	shared_deps += ldns
	shared_vala_args += [
		'--vapidir', meson.project_source_root() / 'shared/vapi',
		'--pkg', 'ldns',
	]
	# Meson adds --pkg ldns to every Vala target that links this
	# library. The binding lives in shared/vapi, not on the
	# system Vala path.
	add_project_arguments(
		'--vapidir', meson.project_source_root() / 'shared/vapi',
		language: 'vala')
endif

# Client enroll (argus-shared-server omits this).
shared_register_sources = files('Register.vala')
shared_client_vala_args = shared_vala_args
shared_client_c_args = shared_c_args
if host_machine.system() == 'windows'
	shared_deps += meson.get_compiler('c').find_library('iphlpapi')
endif
shared_client_deps = shared_deps
if host_machine.system() == 'windows'
	shared_vala_args += [
		'-D', 'G_OS_WIN32',
		'--vapidir', meson.project_source_root() / 'win32',
		'--pkg', 'win32',
	]
	shared_client_vala_args += [
		'-D', 'G_OS_WIN32',
		'--pkg', 'win32',
	]
	shared_register_sources += files(
		'windows/Browse.vala',
		'windows/RegistrationBroadcast.vala',
		'windows/TunnelScan.vala',
	)
	shared_client_deps += meson.get_compiler('c').find_library('dnsapi')
	shared_client_vala_args += [
		'--vapidir', meson.project_source_root() / 'win32', '--pkg', 'windns',
		'--pkg', 'posix',
	]
	shared_client_c_args += [
		'-DUNICODE', '-D_UNICODE',
		'-I' + meson.project_source_root() / 'win32',
	]
elif host_machine.system() == 'android'
	shared_register_sources += files(
		'android/Browse.vala',
		'android/freerdp-android.c',
		'android/openssl-legacy.c',
		'android/orientation.c',
		'android/pair-browse.c',
		'RegistrationBroadcast.vala',
		'TunnelScan.vala',
	)
	shared_client_deps += meson.get_compiler('c').find_library('log')
	shared_client_vala_args += [
		'--vapidir', meson.current_source_dir() / 'android',
		'--pkg', 'pair-browse', '--pkg', 'posix',
		'--pkg', 'linux',
		'-D', 'ANDROID',
	]
	shared_client_c_args += ['-I' + meson.current_source_dir() / 'android']
else
	shared_register_sources += files(
		'Browse.vala',
		'RegistrationBroadcast.vala',
		'TunnelScan.vala',
	)
	shared_client_deps += dependency('avahi-gobject')
	shared_client_deps += dependency('avahi-client')
endif
shared_client_sources = shared_core_sources + shared_register_sources

shared_ui_deps = [
	dependency('gtk4'),
	dependency('libadwaita-1'),
]
shared_ui_sources = files(
	'RegisterWindow.vala',
	'Notice.vala',
)
shared_ui_vala_args = [
	'--pkg', 'gtk4', '--pkg', 'libadwaita-1',
]
shared_ui_c_args = []

if host_machine.system() == 'linux'
	shared_ui_deps += dependency('libsecret-1')
	shared_ui_vala_args += ['-D', 'LINUX', '--pkg', 'libsecret-1']
endif

shared_server_lib = static_library(
	'argus-shared-server',
	shared_core_sources,
	dependencies: shared_deps,
	vala_args: shared_vala_args,
	c_args: shared_c_args,
)

shared_server_dep = declare_dependency(
	link_with: shared_server_lib,
	dependencies: shared_deps,
	include_directories: include_directories('.'),
)

shared_register_lib = static_library(
	'argus-shared-register',
	shared_register_sources,
	link_with: [shared_server_lib],
	dependencies: shared_client_deps,
	vala_args: shared_client_vala_args,
	c_args: shared_client_c_args,
)

shared_register_dep = declare_dependency(
	link_with: [shared_register_lib, shared_server_lib],
	dependencies: shared_client_deps,
	include_directories: include_directories('.'),
)

# Linux command-line agent. Browse uses Avahi. The registration window stays
# in shared_lib, so this library does not link GTK, Adwaita, or libsecret.
if host_machine.system() == 'linux'
	shared_cli_lib = static_library(
		'argus-shared-cli',
		shared_client_sources,
		dependencies: shared_client_deps,
		vala_args: shared_client_vala_args,
		c_args: shared_client_c_args,
	)
	shared_cli_dep = declare_dependency(
		link_with: shared_cli_lib,
		dependencies: shared_client_deps,
		include_directories: include_directories('.'),
	)
endif

shared_lib = static_library(
	'argus-shared',
	shared_client_sources + shared_ui_sources,
	dependencies: shared_client_deps + shared_ui_deps,
	vala_args: shared_client_vala_args + shared_ui_vala_args,
	c_args: shared_client_c_args + shared_ui_c_args,
)

shared_dep = declare_dependency(
	link_with: shared_lib,
	dependencies: shared_client_deps + shared_ui_deps,
	include_directories: include_directories('.'),
)