# Software Windows category mark does not appear

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Categorizing Windows rows on the Software page: select several, right-click, choose a category.
- 🔷 Unclear whether that writes the database. It looks like it does not.
- 🔷 The list does not change, and the flag does not change.

### Success scenario

- Choosing System, Keep, Bad, or Unknown stores that number for the source and the name.
- The flag column shows that category's mark on the selected rows without reopening the page.
- Opening the Windows list again still shows those marks.

### Current behavior

- What you said
  - Select Windows software rows, right-click, choose a category.
  - The flag does not change.
- Observable outcome
  - The running server log has `Programs.list` and no `ProgramClass.classify`.
  - Server start logs `g_param_spec_enum: assertion 'g_enum_get_value (enum_class, default_value) != NULL' failed`.

### Codebase observed behavior

- [`shared/OSQuery/Programs.vala`](../../shared/OSQuery/Programs.vala) `rating` is a `ProgramClass.Rating` with `default = 0`.
- [`shared/OSQuery/ProgramClass.vala`](../../shared/OSQuery/ProgramClass.vala) `Rating` started at `SYSTEM = 1`. Zero was not a member.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) flag column returns when `find_property("rating")` is null, so the cell stays empty.
- [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala) `software.classify` calls `ProgramClass.classify` only when the selection is not empty, then sets `row.rating` and reloads the list.

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log` at process start:

```
g_param_spec_enum: assertion 'g_enum_get_value (enum_class, default_value) != NULL' failed
validate_pspec_to_install: assertion 'G_IS_PARAM_SPEC (pspec)' failed
```

- Same log, search for `ProgramClass`: no `method=ProgramClass.classify`.
- Same log, `Programs.list` is present (the Windows list loaded).

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — Install the category property

`Rating` needs a zero value so GObject installs `programs.rating`. Unset stays off the wire.

#### Add

```vala
NONE = 0,
```

in `ProgramClass.Rating`, before `SYSTEM`.

#### Replace with

In `Row.bin_write_prop`, the non-scalar branch omits an enum that is still the default:

```vala
default:
    if (prop.value_type.is_enum() && val.get_enum() == def.get_enum()) {
        return;
    }
    break;
```

### ✔️ Phase 2 — Paint the mark when the number changes

The flag cell reads `rating` once. Setting the property did not paint the icon.

#### Replace with

The rating factory binds `rating` and calls `Rating.show` on each change.

### LLM

- ℹ️ Running binaries are `/usr/bin/argusrm-controller` and `/usr/bin/argusrm-server`, version 0.1.94, started before this change. The installed process still has the missing property.
- ℹ️ `ProgramClass.classify` is in that server (`argus_shared_os_query_program_class_classify`). The earlier symbol mismatch is not this failure.
- ℹ️ Menu wiring in 0.1.94 matches the tree: action `software.classify(n)`, submenu Categorize, right-click popover. A click with a non-empty selection calls the server. This log has no such call, so this server has no new `program_class` rows from that controller session.
- ℹ️ Open inventory work remains `docs/bugs/2026-11-23-ISSUE-programs-windows-installed-vs-noise.md`. This report is only the manual category mark.
- ✔️ The list crash is `sq_query_setObjectProperty` → `g_value_init` during `Programs.list`. The fault address `ffffffffefee0c3e` is a sign-extended GType. `SQ.Query.has_property` stores the type in an `int`. The category enum's type does not fit. Fundamental types on the other columns do. The property is now an `int`. The flag column reads that number.
- ⏳ The installed `/usr/bin/argusrm-server` still has the enum property. It segfaults on the next Windows list until that binary is replaced.
