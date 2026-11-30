# Debian: argusrm-server not restarted after upgrade on SysV init

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 `apt upgrade` of `argusrm-server` on a SysV init host does not restart the running server process after install.

### Success scenario

- After `apt upgrade argusrm-server` when the service was enabled or already running, the new binary is running without a manual `restart`.

### Current behavior

- ✅ User confirmed fixed after postinst and `debian/rules` update in tree.

### Codebase observed behavior

- `debian/argusrm-server.postinst` and `debian/argusrm-agent.postinst`: `pid1_is_systemd`, SysV `rc?.d` and `rc.d/rc?.d` globs, restart when enabled or `status` shows running.
- `debian/rules`: `dh_installsystemd` and `dh_installinit` use `--restart-after-upgrade` for `argusrm-server`.

### Debugging

#### Current debug output

None archived.

#### Debug code added

None.

### Proposed fix

- ✅ Applied — see postinst and `debian/rules` above.

### LLM

- ℹ️ Ships in the package after the next Debian build that includes these maintainer scripts (after v0.1.72 tag postinst).