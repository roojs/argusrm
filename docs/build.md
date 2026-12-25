# Building Argus Remote Manager

Argus Remote Manager uses Meson and Ninja. A source build installs the Linux programs:

- `argusrm-server` — server
- `argusrm-controller-cli` — command-line controller installed with the server
- `argusrm-agent` — command-line agent, and the program the service runs
- `argusrm-agent-gtk` — desktop registration window
- `argusrm-controller` — desktop controller

It also installs the server and agent systemd units and SysV init scripts.
It does not enable or start either service.

A normal installation is system-wide:

- Programs: `/usr/bin`
- Configuration: `/etc/argusrm`
- Runtime data: `/var/lib/argusrm`
- Service logs: `/var/log/argusrm/server.log` for the worker, `/var/log/argusrm/server-root.log` for the root firewall process, and `/var/log/argusrm/agent.log`

The project defaults to the system prefix `/usr`, not `/usr/local` or
`~/.local`.

## Dependencies

`libocrpc` and `libocsqlite` come from the
[roojs package repositories](https://roojs.github.io/repos/). Add that
repository before installing the packages below. Meson also accepts
`ocsqlite.h` from a sibling `OLLMchat/build/libocsqlite` directory when
the header is not installed.

### Debian and Ubuntu

```sh
sudo apt install \
  build-essential \
  meson \
  ninja-build \
  pkg-config \
  valac \
  libglib2.0-dev \
  libdex-dev \
  libgee-0.8-dev \
  libjson-glib-dev \
  libsoup-3.0-dev \
  libgnutls28-dev \
  libsqlite3-dev \
  libgtk-4-dev \
  libadwaita-1-dev \
  libavahi-gobject-dev \
  libavahi-client-dev \
  libsecret-1-dev \
  libgit2-glib-1.0-dev \
  libnftables-dev \
  libnl-3-dev \
  libnl-route-3-dev \
  libldns-dev \
  libocrpc-dev \
  libocsqlite-dev \
  libxlsxwriter-dev \
  zlib1g-dev \
  libminizip-dev \
  libssl-dev
```

### Fedora

```sh
sudo dnf install --setopt=install_weak_deps=False \
  meson ninja-build gcc vala \
  libocrpc-devel libocsqlite-devel \
  'pkgconfig(glib-2.0)' 'pkgconfig(gio-unix-2.0)' \
  'pkgconfig(libdex-1)' \
  'pkgconfig(gee-0.8)' 'pkgconfig(json-glib-1.0)' \
  'pkgconfig(libsoup-3.0)' 'pkgconfig(gnutls)' \
  'pkgconfig(sqlite3)' 'pkgconfig(gtk4)' \
  'pkgconfig(libadwaita-1)' 'pkgconfig(libsecret-1)' \
  'pkgconfig(avahi-gobject)' 'pkgconfig(avahi-client)' \
  'pkgconfig(libgit2-glib-1.0)' 'pkgconfig(libnftables)' \
  'pkgconfig(libnl-3.0)' 'pkgconfig(ldns)' 'pkgconfig(xlsxwriter)'
```

## Configure and build

From the repository root:

```sh
meson setup build
meson compile -C build
```

That builds the programs above. Test binaries are not part of it.
`meson test -C build` builds and runs the registered tests.
A probe that is not registered is built by name, for example
`meson compile -C build tests/argus-list-probe`.

## Install

```sh
sudo meson install -C build
```

`meson install` does not create the `argusrm` system account. The server
worker runs as that account, and `/var/lib/argusrm` has to belong to it.
A package install does this in its scripts. After a source install, create
the account before starting the service.

On Debian and Ubuntu:

```sh
sudo adduser --system --quiet --group --home /var/lib/argusrm --no-create-home argusrm
sudo mkdir -p /var/lib/argusrm /var/log/argusrm
sudo chmod 0700 /var/lib/argusrm
sudo chown -R argusrm:argusrm /var/lib/argusrm /var/log/argusrm
```

On Fedora:

```sh
sudo sh -c 'getent group argusrm >/dev/null || groupadd -r argusrm'
sudo sh -c 'getent passwd argusrm >/dev/null || useradd -r -g argusrm -d /var/lib/argusrm -M -s /sbin/nologin argusrm'
sudo mkdir -p /var/lib/argusrm /var/log/argusrm
sudo chmod 0700 /var/lib/argusrm
sudo chown -R argusrm:argusrm /var/lib/argusrm /var/log/argusrm
```

On systemd, reload the unit files:

```sh
sudo systemctl daemon-reload
```

On SysV init the scripts are `/etc/init.d/argusrm-server` and
`/etc/init.d/argusrm-agent`. Starting the server and registering a managed
machine are in [Setup](setup.md).

## Uninstall

Meson records each installed file in `build/meson-logs/install-log.txt`.
Use the generated Ninja target to remove those files:

```sh
sudo ninja -C build uninstall
```

Run this before deleting or replacing the build directory.

## Reset an existing build configuration

An existing build directory retains the paths with which it was first
configured. Reset it to the project system paths with:

```sh
meson configure build \
  --prefix=/usr \
  --sysconfdir=/etc \
  --localstatedir=/var
meson compile -C build
```

To wipe and regenerate the build directory while explicitly resetting those
paths:

```sh
meson setup --wipe build \
  --prefix=/usr \
  --sysconfdir=/etc \
  --localstatedir=/var
```
