project(
	'ime-focus',
	'c',
	version: '1',
	meson_version: '>= 1.8.0',
)

gtk_dep = dependency('gtk4')

exe_kwargs = {}
if host_machine.system() == 'android'
	exe_kwargs += {'android_exe_type': 'application'}
endif

executable(
	'ime-focus',
	'main.c',
	dependencies: gtk_dep,
	install: true,
	install_dir: get_option('libdir'),
	kwargs: exe_kwargs,
)
