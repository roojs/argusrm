# Controller aborts on Connecting after the server answers

**Status:** ✔️

### User decisions required

- 💩 `build/.ninja_log` is owned by root, so the controller was not linked. Make that log writable, then run `ninja -C build controller/argusrm-controller` and install the binary you launch.

### User reported

- 🔷 The controller is just starting on this machine and showing Connecting, then exiting.
- 🔷 Gtk fails to set markup text, then `string_replace` aborts:
  - `Failed to set text '\xbf\x94\xae\u0002PU' from markup due to error parsing markup: Error on line 1 char 15: Invalid UTF-8 encoded text in name — not valid “\xbf\x94\xae\u0002PU”`
  - `ERROR:glib-2.0.vapi:1596:string_replace: code should not be reached`
  - `string_replace (old=", ", replacement="\n")` at `glib-2.0.vapi:1596`

### Success scenario

- The controller shows Connecting, the saved server answers, and the main window stays open.
- The process does not abort in `string_replace`.

### Current behavior

- Connecting appears, TCP to the saved server succeeds, then the process aborts while the main window is built.
- The abort is `string.replace(", ", "\n")` on the company subtitle.

### Codebase observed behavior

- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) sets the company subtitle, then replaces `", "` with a newline for the tooltip:

```vala
server.subtitle = row.addresses_subtitle;
server.tooltip_text = row.addresses_subtitle.replace(", ", "\n");
```

- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `addresses_subtitle` returns a string template around `string.joinv`.
- The generated getter frees that joined string and returns the freed pointer. `string_to_string` does not copy.

```c
_tmp4_ = _vala_g_strjoinv (", ", _tmp3_, (gint) _vala_array_length (_tmp1_));
_tmp6_ = string_to_string (_tmp5_);
_g_free0 (_tmp5_);
result = _tmp7_;
return result;
```

- [`glib-2.0.vapi`](../../build/glib-2.0.vapi) `string.replace` calls `GLib.Regex.replace_literal` and `assert_not_reached` when that throws. Invalid UTF-8 from the freed buffer is that throw.
- Saved `addresses` in `server.sqlite` are ASCII host lists. The bytes in the Gtk warning are not those rows.
- `title` has the same template on the empty-name fallback. That path is not this abort. Saved rows have a name.

### Debugging

#### Current debug output

- Source: `coredumpctl` / gdb on `/usr/bin/argusrm-controller`, 2026-12-09 21:21–21:23. Signal 6. Main thread:

```
#5  string_replace
#6  argus_controller_window_construct
#7  __lambda444_
```

- Journal text before the abort:

```
Duplicate custom ID: os-updated
Duplicate custom ID: os-status
Failed to set text '\xbf\x94\xae\u0002PU' from markup due to error parsing markup: Error on line 1 char 15: Invalid UTF-8 encoded text in name — not valid “\xbf\x94\xae\u0002PU”
ERROR:glib-2.0.vapi:1596:string_replace: code should not be reached
```

- `~/.cache/argusrm/controller.log` for the 21:23 start ends after two successful TCP connects. No warning line. The abort is `g_error`, which does not go through that log.

#### Debug code added (remove when complete)

None.

### Proposed fix

The subtitle getter must return the joined addresses still allocated. Drop the one-line template. `owned get` matches other computed strings (`display_name`, `view_status_output`).

### ✔️ addresses_subtitle returns the joined string

#### [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `addresses_subtitle`

#### Remove

```vala
		public string addresses_subtitle {
			get {
				return @"$(string.joinv(", ", this.addresses.split("\n")))";
			}
		}
```

#### Replace with

```vala
		public string addresses_subtitle {
			owned get {
				return string.joinv(", ", this.addresses.split("\n"));
			}
		}
```

### LLM

- ℹ️ Saved rows in `~/.config/argusrm/server.sqlite`: active `fastboy` and `10.9.188.77`. Addresses are ASCII. No `hostname` column. `init_db` alters that column and ignores failure. Not this abort. Probe reached TCP, so port and addresses were readable.
- ℹ️ `title` fallback `return @"$(hosts.get(0))";` is the same free-then-return in `argus_shared_sqt_server_get_title`. Name is set on these rows, so that branch does not run.
- ℹ️ `Duplicate custom ID: os-updated` and `os-status` are Gtk warnings from the Machines column menu, 120ms before the abort. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `menu_popup.add_child(row, col.name)` uses the CSV name as the menu id. [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) lists `os-updated` and `os-status` twice: the short columns at the top, and `OS updated` / `OS status` at the bottom. The process still reaches `string_replace` and aborts there.
- 🚫 Do not catch the regex error or skip `replace`. The string is freed memory. A guard would hide that.
- ✔️ Getter change is in `shared/SQT/Server.vala`. Regenerated `get_addresses_subtitle` returns `gchar*` and does not free the joined string.
- 🚫 `ninja -C build controller/argusrm-controller` stopped after the Vala compile: `Error writing to build log: Permission denied`. `build/.ninja_log` is root:root mode 644. The installed `/usr/bin/argusrm-controller` is still the aborting binary.
