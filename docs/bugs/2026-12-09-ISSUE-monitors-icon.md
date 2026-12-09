# The Monitors icon does not draw
**Status:** ✔️

### User decisions required

- None.

### User reported

- 🔷 The Monitors icon on the asset page is broken.
- 🔷 The Monitors icon on the Monitors page is broken too.

### Success scenario

- The asset detail Monitors tab shows a monitor icon.
- The Monitoring page Monitors tab shows the same icon.

### Current behavior

- Both tabs asked for `utilities-system-monitor-symbolic`.
- That name is a theme icon. The installed drawing sits outside its own box, so the tab shows a broken image.

### Codebase observed behavior

- [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) passes `utilities-system-monitor-symbolic` to the Monitors stack page.
- [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) uses the same name for the detail toggle.
- The other detail icons that are not in the standard set are files under [`controller/resources/icons/`](../../controller/resources/icons/) and aliases in [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml).

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Ship a monitor drawing with the other controller icons.
- Point both tabs at that name. The theme icon is left unused.

#### The icon

##### `controller/resources/icons/argus-monitors-symbolic.svg`

###### Add — the monitor drawing

A screen, a stand, and a trace. Fill and stroke use `#2e3436`, the same color as the other symbolic icons.

##### `controller/resources/argusrm.gresource.xml`

###### Add — the icon alias after `leaf-symbolic.svg`

```xml
    <file alias="scalable/apps/argus-monitors-symbolic.svg">icons/argus-monitors-symbolic.svg</file>
```

##### `controller/tab/Monitoring/Page.vala` and `controller/tab/Asset/Machine/Detail.vala`

###### Replace with

The stack page and both detail toggle images use `argus-monitors-symbolic`.

### LLM

- ℹ️ `controller/tab/Monitoring/Page.vala`
- ℹ️ `controller/tab/Asset/Machine/Detail.vala`
- ✔️ Applied. The theme file is `/usr/share/icons/Yaru/scalable/apps/utilities-system-monitor-symbolic.svg`. Its path is translated from far outside the 16px box.
