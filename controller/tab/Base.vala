/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Tab
{
	/**
	 * Shared behaviour for a controller page.
	 *
	 * A grid page sets {@link table} and {@link grid}, then calls {@link column_menu}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * base("system_info", "cpu-brand");
	 * this.column_grid(this.store);
	 * this.content.append(this.overlay);
	 * }}}
	 */
	public abstract class Base : Adw.Bin, Argus.Controller.Store.Base
	{
		/**
		 * File name under columns, without ''.csv''.
		 */
		public string table { get; set; default = ""; }
		/**
		 * Grid that receives the columns.
		 */
		public Gtk.ColumnView grid { get; set; }
		/**
		 * Bold the first column as a row header.
		 */
		public bool bold_header { get; set; default = true; }
		/**
		 * Database name of the column that expands to fill spare width.
		 */
		public string expand_column { get; set; default = ""; }
		/**
		 * Database names that stay visible on a narrow grid.
		 *
		 * Empty means the grid keeps every turned-on column.
		 * A repeated name marks the first column only.
		 */
		protected string[] core_columns = {};
		/**
		 * Column file rows, in file order.
		 */
		private Gee.ArrayList<Argus.Controller.Store.ColumnSchema> columns {
			get; set; default = new Gee.ArrayList<Argus.Controller.Store.ColumnSchema>();
		}
		/**
		 * Grid columns keyed by {@link Gtk.ColumnViewColumn.id}.
		 *
		 * The id is the database name. A repeated id keeps the first column.
		 */
		protected Gee.HashMap<string, Gtk.ColumnViewColumn> columns_by_id {
			get; set; default = new Gee.HashMap<string, Gtk.ColumnViewColumn>();
		}
		/**
		 * Registered {@link Tab.ColumnRenderer.ColumnRenderer} rows.
		 *
		 * {@link column_factory} returns only each renderer's
		 * {@link Tab.ColumnRenderer.ColumnRenderer.factory}. These
		 * references keep renderers alive while the grid is shown.
		 */
		private Gee.ArrayList<Tab.ColumnRenderer.ColumnRenderer> column_renderers {
			get; set; default = new Gee.ArrayList<Tab.ColumnRenderer.ColumnRenderer>();
		}
		/**
		 * Header menu actions, named with the column id.
		 */
		private GLib.SimpleActionGroup column_actions;
		/**
		 * True after the grid has fitted once.
		 */
		private bool fitted = false;
		/**
		 * Toast overlay wrapping {@link content}.
		 */
		public Adw.ToastOverlay toasts { get; private set; }
		/**
		 * Vertical box inside {@link toasts} where subclasses pack widgets.
		 */
		public Gtk.Box content { get; private set; }
		/**
		 * Scrolled grid overlay carrying {@link spinner}.
		 */
		public Gtk.Overlay overlay { get; private set; }
		/**
		 * Centered loading spinner over {@link grid} when empty.
		 */
		public Adw.Spinner spinner { get; private set; }
		/**
		 * True while a later list call is in flight and rows are already
		 * shown.
		 */
		public bool refreshing { get; protected set; default = false; }
		/**
		 * Controller window when this page belongs to one.
		 */
		public Argus.Controller.Window window { get; protected set; }
		/**
		 * Selected machine ''agent_id'' on per-agent detail tabs.
		 */
		protected int agent_id = 0;
		/**
		 * True when {@link load} should fetch for the current machine.
		 */
		public bool dirty { get; set; default = false; }
		/**
		 * Scrolled container whose child is replaced by {@link fill_detail}.
		 */
		protected Gtk.ScrolledWindow detail_scroll;

		/**
		 * Emitted when a hold button in a ''bin'' or ''remove'' cell is
		 * held for the full duration.
		 *
		 * @param row model item bound to that grid row
		 */
		public signal void remove_confirmed(GLib.Object row);

		/**
		 * Emitted when an ''install'', ''edit'', or ''play'' cell is
		 * clicked, or when a row in a grid with an ''edit'' column is
		 * activated.
		 *
		 * @param row model item bound to that grid row
		 */
		public signal void action_confirmed(GLib.Object row);

		/**
		 * Emitted when the user changes a ''check'' cell.
		 *
		 * @param row model item bound to that grid row
		 * @param column property name from the column definition
		 * @param active requested checkbox state
		 */
		public signal void toggle_changed(GLib.Object row, string column, bool active);

		/**
		 * Build the shared vertical {@link content} container inside
		 * {@link toasts}.
		 *
		 * @param table file name under columns without ''.csv''
		 * @param expand_column database name of the expanding column
		 */
		protected Base(string table, string expand_column = "")
		{
			Object(
				table: table,
				expand_column: expand_column
			);
			this.hexpand = true;
			this.vexpand = true;
			this.content = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			this.toasts = new Adw.ToastOverlay() {
				child = this.content,
				hexpand = true,
				vexpand = true
			};
			this.child = this.toasts;
			this.detail_scroll = new Gtk.ScrolledWindow() {
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
		}

		/**
		 * On a narrow window, fit the grid the first time this page is mapped.
		 *
		 * {@link Adw.Bin} has a layout manager, so
		 * {@link Gtk.Widget.size_allocate} is never called.
		 * The scrolled width is known once the page is on screen.
		 * A wide window keeps every turned-on column. The desktop
		 * window is never narrow.
		 */
		public override void map()
		{
			base.map();
			var window = this.get_root() as Argus.Controller.Window;
			if (window == null || !window.is_narrow) {
				return;
			}
			if (this.fitted || this.core_columns.length < 1) {
				return;
			}
			if (this.grid.parent.get_width() > 0) {
				this.fitted = true;
				this.fit_columns();
				return;
			}
			this.add_tick_callback(() => {
				if (this.fitted || this.core_columns.length < 1 || !this.get_mapped()) {
					return false;
				}
				if (this.grid.parent.get_width() < 1) {
					return true;
				}
				this.fitted = true;
				this.fit_columns();
				return false;
			});
		}

		/**
		 * Show the core columns, then turned-on columns that fit.
		 *
		 * A narrow window calls this. A wide window does not, so
		 * that grid keeps every turned-on column.
		 * Turned-on core widths are counted before that scan.
		 *
		 * The menu action keeps the user's choice. This only
		 * changes whether the column is on the grid. An empty
		 * {@link core_columns} leaves the grid alone.
		 * Core names are a {@link Gee.HashMap}. The first
		 * column of a repeated name takes that entry.
		 * A column whose width is not positive stays shown and
		 * does not consume width.
		 * The named {@link expand_column} takes the spare width
		 * when it is still shown. Otherwise the last visible text
		 * column does. When the shown widths are wider than the
		 * space, that column is narrowed so the grid stays within it.
		 */
		private void fit_columns()
		{
			if (this.core_columns.length < 1) {
				return;
			}
			foreach (var column in this.columns) {
				if (column.width > 0) {
					this.columns_by_id.get(column.name).fixed_width = column.width;
				}
			}
			var space = this.grid.parent.get_width();
			var here = this.get_width();
			if (here > 0 && (space < 1 || here < space)) {
				space = here;
			}
			var root = this.get_root() as Gtk.Widget;
			if (root != null && root.get_width() > 0 && (space < 1 || root.get_width() < space)) {
				space = root.get_width();
			}
			if (space < 1) {
				return;
			}
			var cores = new Gee.HashMap<string, bool>();
			foreach (var name in this.core_columns) {
				cores.set(name, true);
			}
			var used = 0;
			foreach (var column in this.columns) {
				var action = (GLib.SimpleAction) this.column_actions.lookup_action(column.name);
				if (!action.state.get_boolean()) {
					continue;
				}
				if (!cores.unset(column.name)) {
					continue;
				}
				if (column.width > 0) {
					used += column.width;
				}
			}
			foreach (var name in this.core_columns) {
				cores.set(name, true);
			}
			foreach (var column in this.columns) {
				var action = (GLib.SimpleAction) this.column_actions.lookup_action(column.name);
				var view = this.columns_by_id.get(column.name);
				if (!action.state.get_boolean()) {
					view.visible = false;
					continue;
				}
				if (cores.unset(column.name)) {
					view.visible = true;
					continue;
				}
				if (column.width < 1) {
					view.visible = true;
					continue;
				}
				if (used + column.width > space) {
					view.visible = false;
					continue;
				}
				view.visible = true;
				used += column.width;
			}
			Argus.Controller.Store.ColumnSchema? named = null;
			Argus.Controller.Store.ColumnSchema? text = null;
			Argus.Controller.Store.ColumnSchema? last = null;
			foreach (var column in this.columns) {
				var view = this.columns_by_id.get(column.name);
				if (!view.visible) {
					view.expand = false;
					continue;
				}
				last = column;
				if (column.name == this.expand_column) {
					named = column;
				}
				if (column.format == "text" || column.format == "tree-text") {
					text = column;
				}
			}
			var grow = named;
			if (grow == null) {
				grow = text;
			}
			if (grow == null) {
				grow = last;
			}
			foreach (var column in this.columns) {
				var view = this.columns_by_id.get(column.name);
				view.expand = grow != null && column == grow;
			}
			var sum = 0;
			foreach (var column in this.columns) {
				var view = this.columns_by_id.get(column.name);
				if (!view.visible || column.width < 1) {
					continue;
				}
				sum += column.width;
			}
			if (grow == null || grow.width < 1 || sum <= space) {
				return;
			}
			var next = space - (sum - grow.width);
			if (next < 1) {
				next = 1;
			}
			this.columns_by_id.get(grow.name).fixed_width = next;
		}

		/**
		 * Add this table's columns and its header menu.
		 *
		 * The file is ''/argusrm/columns/'' plus {@link table}.
		 * A narrow window loads ''<table>.narrow.csv'' when that
		 * file is packed.
		 *
		 *  * The first row is headings. Blank lines are skipped.
		 *  * Each row is the header, the JSON name, ''ON'' or ''off'',
		 *    the width, the format, and sort. Widths are pixels. Which
		 *    column expands is {@link expand_column} on the tab, not the CSV.
		 *  * Sort is ''ON'' or ''off''. ''ON'' sorts. A missing field
		 *    does not.
		 *  * A hyphen in the JSON name stands in for an underscore.
		 *  * The file order is the column order. The first column is the row header.
		 *  * The menu stays open so several columns can be chosen.
		 *  * A right-click on a column header opens the menu.
		 *  * Hiding the last visible column does nothing.
		 *  * An ''edit'' column enables row activation by double click,
		 *    keyboard, or touch and hold.
		 *  * The popover custom id is {@link table}, the column name,
		 *    and the column index. Two columns may share a database name.
		 *
		 * @return the group whose actions show and hide columns
		 */
		public GLib.SimpleActionGroup column_menu()
		{
			this.columns = this.read_columns(this.table);
			this.columns_by_id.clear();
			this.column_renderers.clear();
			var menu = new GLib.Menu();
			var menu_popup = new Gtk.PopoverMenu.from_model(menu) {
				has_arrow = false,
				position = Gtk.PositionType.BOTTOM
			};
			menu_popup.add_css_class("column-menu");
			menu_popup.set_parent(this.grid);
			this.column_actions = new GLib.SimpleActionGroup();
			var first = true;
			var editable = false;
			var menu_index = 0;
			this.insert_action_group(this.table, this.column_actions);
			foreach (var col in this.columns) {
				if (col.format == "edit") {
					editable = true;
				}
				var header_column = false;
				if (this.bold_header) {
					if (this.expand_column != "") {
						header_column = col.name == this.expand_column;
					} else {
						header_column = first;
					}
				}
				first = false;
				var factory = this.column_factory(col, header_column);
				var column_id = col.name;
				var column = new Gtk.ColumnViewColumn(col.title, factory) {
					id = column_id,
					resizable = true,
					visible = col.visible,
					fixed_width = col.width,
					expand = column_id == this.expand_column
				};
				if (col.sort) {
					column.sorter = this.column_sorter(column_id, col.format);
				}
				this.grid.append_column(column);
				if (!this.columns_by_id.has_key(column_id)) {
					this.columns_by_id.set(column_id, column);
				}
				var action = new GLib.SimpleAction.stateful(
					column_id, null, new GLib.Variant.boolean(col.visible));
				action.change_state.connect((value) => {
					if (!value.get_boolean()) {
						var others = 0;
						foreach (var other in this.columns) {
							if (other.name == column_id) {
								continue;
							}
							var other_action = (GLib.SimpleAction) this.column_actions.lookup_action(other.name);
							if (!other_action.state.get_boolean()) {
								continue;
							}
							others++;
						}
						if (others < 1) {
							return;
						}
					}
					action.set_state(value);
					var window = this.get_root() as Argus.Controller.Window;
					if (window != null && window.is_narrow && this.core_columns.length > 0) {
						this.fit_columns();
						return;
					}
					column.visible = value.get_boolean();
				});
				this.column_actions.add_action(action);
				var menu_id = this.table + "-" + col.name + "-" + menu_index.to_string();
				var item = new GLib.MenuItem(null, null);
				item.set_attribute("custom", "s", menu_id);
				menu.append_item(item);
				var row = new Gtk.CheckButton.with_label(col.title) {
					active = col.visible,
					hexpand = true,
					halign = Gtk.Align.FILL
				};
				row.toggled.connect(() => {
					action.change_state(new GLib.Variant.boolean(row.active));
					if (row.active == action.state.get_boolean()) {
						return;
					}
					row.active = action.state.get_boolean();
				});
				var tick = new Gtk.GestureClick() {
					button = 1,
					exclusive = true,
					propagation_phase = Gtk.PropagationPhase.CAPTURE
				};
				tick.pressed.connect((n_press, x, y) => {
					tick.set_state(Gtk.EventSequenceState.CLAIMED);
				});
				row.add_controller(tick);
				menu_popup.add_child(row, menu_id);
				menu_index++;
			}
			var open = new Gtk.GestureClick() {
				button = Gdk.BUTTON_SECONDARY,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			open.pressed.connect((n_press, x, y) => {
				var header = this.grid.pick(x, y, Gtk.PickFlags.DEFAULT);
				var on_header = false;
				while (header != null && header != this.grid) {
					if (header.get_type().name() == "GtkColumnViewTitle") {
						on_header = true;
						break;
					}
					header = header.parent;
				}
				if (!on_header) {
					open.set_state(Gtk.EventSequenceState.DENIED);
					return;
				}
				open.set_state(Gtk.EventSequenceState.CLAIMED);
				var where = Gdk.Rectangle() {
					x = (int) x,
					y = (int) y,
					width = 1,
					height = 1
				};
				menu_popup.set_pointing_to(where);
				menu_popup.popup();
			});
			this.grid.add_controller(open);
			if (!editable) {
				return this.column_actions;
			}

			this.grid.activate.connect((position) => {
				if (this.refreshing) {
					return;
				}
				var row = this.grid.model.get_item(position);
				if (row != null) {
					this.action_confirmed(row);
				}
			});
			var hold = new Gtk.GestureLongPress() {
				touch_only = true,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			hold.pressed.connect((x, y) => {
				if (this.refreshing) {
					return;
				}
				var item = this.pick(x, y);
				if (item == null || item.child is Gtk.Button || item.child is Gtk.CheckButton) {
					return;
				}
				hold.set_state(Gtk.EventSequenceState.CLAIMED);
				this.grid.activate(item.position);
			});
			this.grid.add_controller(hold);
			return this.column_actions;
		}

		/**
		 * Grid row under a coordinate.
		 *
		 * The return value is the {@link Gtk.ListItem} stored on the widget
		 * under that point, or on an ancestor. A press on a
		 * {@link Argus.Controller.Widget.HoldButton} is that button, so
		 * this returns null. A coordinate that is not a row returns null.
		 *
		 * @param x pointer x in {@link grid} coordinates
		 * @param y pointer y in {@link grid} coordinates
		 * @return the list item for that row, or null
		 */
		protected new Gtk.ListItem? pick(double x, double y)
		{
			var row_widget = this.grid.pick(x, y, Gtk.PickFlags.DEFAULT);
			while (row_widget != null && row_widget != this.grid) {
				if (row_widget is Argus.Controller.Widget.HoldButton) {
					return null;
				}
				var row_item = row_widget.get_data<Gtk.ListItem>("argus-grid-row");
				if (row_item != null) {
					return row_item;
				}
				row_widget = row_widget.parent;
			}
			return null;
		}

		/**
		 * Build {@link grid} over ''model'' with sorting and column menu.
		 *
		 * Wraps ''model'' in a {@link Gtk.SortListModel} bound to the
		 * grid's own sorter, then sets up {@link column_menu}.
		 *
		 * @param model store or filter model supplying rows
		 * @param multi true for {@link Gtk.MultiSelection}, false for
		 *   {@link Gtk.SingleSelection}
		 * @return the group whose actions show and hide columns
		 */
		protected GLib.SimpleActionGroup column_grid(GLib.ListModel model, bool multi = false)
		{
			var sorted = new Gtk.SortListModel(model, null) {
				incremental = false
			};
			this.grid = new Gtk.ColumnView(multi
				? (Gtk.SelectionModel) new Gtk.MultiSelection(sorted)
				: (Gtk.SelectionModel) new Gtk.SingleSelection(sorted)) {
				hexpand = true,
				vexpand = true,
				show_row_separators = true
			};
			if (model is Gtk.TreeListModel) {
				sorted.sorter = new Gtk.TreeListRowSorter(this.grid.sorter);
			}
			if (!(model is Gtk.TreeListModel)) {
				sorted.sorter = this.grid.sorter;
			}
			this.spinner = new Adw.Spinner() {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				width_request = 48,
				height_request = 48,
				visible = false,
				css_classes = { "package-wait" }
			};
			this.overlay = new Gtk.Overlay() {
				child = new Gtk.ScrolledWindow() {
					child = this.grid,
					hexpand = true,
					vexpand = true,
					propagate_natural_width = false,
					hscrollbar_policy = Gtk.PolicyType.AUTOMATIC
				},
				hexpand = true,
				vexpand = true
			};
			this.overlay.add_overlay(this.spinner);
			var source = model;
			while (source is Gtk.FilterListModel) {
				source = ((Gtk.FilterListModel) source).model;
			}
			if (((GLib.Object) source).get_class().find_property("busy") == null) {
				return this.column_menu();
			}
			((GLib.Object) source).notify["busy"].connect(() => {
				var busy_val = GLib.Value(GLib.Type.BOOLEAN);
				((GLib.Object) source).get_property("busy", ref busy_val);
				var busy = busy_val.get_boolean();
				var count = source.get_n_items();
				this.spinner.visible = busy && count == 0;
				this.refreshing = busy && count > 0;
			});
			return this.column_menu();
		}

		/**
		 * Sorter for one column, chosen from the row property's type.
		 *
		 *  * Numeric and boolean properties return
		 *    {@link Gtk.NumericSorter}.
		 *  * Enum properties return {@link Gtk.CustomSorter}
		 *    on the enum value.
		 *  * ''remove'' sorts by ''installed''.
		 *  * ''tree-machine'' on ''computer-name'' sorts by ''view-computer-name''.
		 *  * String properties return {@link Gtk.StringSorter}
		 *    ignoring case.
		 *  * Returns null when the property is not on the row class yet.
		 *
		 * @param name JSON name. A hyphen is an underscore.
		 * @param format column format from the CSV
		 * @return the sorter for this column, or null when missing
		 */
		private Gtk.Sorter? column_sorter(string name, string format)
		{
			var sort_name = format == "remove" ? "installed" : name;
			if (format == "tree-machine" && name == "computer-name") {
				sort_name = "view-computer-name";
			}
			var model = (GLib.ListModel) this.grid.model;
			while (true) {
				if (model is Gtk.SingleSelection) {
					model = ((Gtk.SingleSelection) model).model;
					continue;
				}
				if (model is Gtk.MultiSelection) {
					model = ((Gtk.MultiSelection) model).model;
					continue;
				}
				if (model is Gtk.NoSelection) {
					model = ((Gtk.NoSelection) model).model;
					continue;
				}
				if (model is Gtk.SortListModel) {
					model = ((Gtk.SortListModel) model).model;
					continue;
				}
				if (model is Gtk.FilterListModel) {
					model = ((Gtk.FilterListModel) model).model;
					continue;
				}
				break;
			}
			var item_type = model.get_item_type();
			Gtk.Expression? through = null;
			if (model is Gtk.TreeListModel) {
				item_type = ((Gtk.TreeListModel) model).model.get_item_type();
				through = new Gtk.PropertyExpression(typeof(Gtk.TreeListRow), null, "item");
			}
			var klass = (GLib.ObjectClass) item_type.class_ref();
			var prop = klass.find_property(sort_name);
			if (prop == null) {
				return null;
			}
			var expr = (Gtk.Expression) new Gtk.PropertyExpression(item_type, through, sort_name);
			switch (prop.value_type) {
				case GLib.Type.INT:
				case GLib.Type.INT64:
				case GLib.Type.UINT:
				case GLib.Type.UINT64:
				case GLib.Type.FLOAT:
				case GLib.Type.DOUBLE:
				case GLib.Type.BOOLEAN:
					return new Gtk.NumericSorter(expr);

				default:
					break;
			}
			if (!prop.value_type.is_enum()) {
				return new Gtk.StringSorter(expr) {
					ignore_case = true
				};
			}
			return new Gtk.CustomSorter((oa, ob) => {
				var row_a = (GLib.Object) oa;
				var row_b = (GLib.Object) ob;
				if (row_a is Gtk.TreeListRow) {
					row_a = ((Gtk.TreeListRow) row_a).item;
					row_b = ((Gtk.TreeListRow) row_b).item;
				}
				var va = GLib.Value(prop.value_type);
				var vb = GLib.Value(prop.value_type);
				row_a.get_property(sort_name, ref va);
				row_b.get_property(sort_name, ref vb);
				if (va.get_enum() < vb.get_enum()) {
					return Gtk.Ordering.SMALLER;
				}
				if (va.get_enum() > vb.get_enum()) {
					return Gtk.Ordering.LARGER;
				}
				return Gtk.Ordering.EQUAL;
			});
		}

		/**
		 * Factory for one column format.
		 *
		 *  * ''text'', ''dim-text'', ''date'', ''elapsed'', and ''cidr'' are labels.
		 *  * ''dim-text'' is muted body text.
		 *  * ''controller-kind'' is {@link Tab.ColumnRenderer.ControllerKind}.
		 *  * ''recent-created'' / ''recent-last-connected'' bind ''display-created'' / ''display-last''.
		 *  * ''tick-registered'' / ''tick-connected'' are ticks with live ''status'' / ''connected'' bindings.
		 *  * ''elapsed'' shows relative time since a unix timestamp, with
		 *    the local date and time in the tooltip.
		 *  * ''cidr'' appends the prefix length from ''mask'' to ''address''.
		 *  * ''number'' is right aligned.
		 *  * ''percent'' is that number with a ''%'' sign.
		 *  * ''mhz'' is a megahertz count with commas and '' MHz'', right aligned.
		 *  * ''bytes'' is a byte count, shown as a size, right aligned.
		 *  * ''maxver'' is a label. It is red with white text when
		 *    it differs from ''min-version'' on that row.
		 *  * ''bin'' is a rubbish bin. It shows when the count is
		 *    above zero. The mouseover is that count, then
		 *    ''uninstallable''.
		 *  * ''remove'' is that same bin. The count is ''installed''.
		 *    The mouseover is the count alone.
		 *  * ''archive'' is a hold button with an archive icon. Holding
		 *    it emits {@link remove_confirmed}. A short click asks for the hold.
		 *  * ''install'' is an install icon button. A click emits
		 *    {@link action_confirmed}. When the row has ''version-id'' and
		 *    ''filename'', the button is off if either is empty.
		 *  * ''edit'' is an icon button that emits
		 *    {@link action_confirmed} and is disabled during refresh.
		 *  * ''check'' displays a boolean row property and emits
		 *    {@link toggle_changed} for user changes.
		 *  * ''edit-preview'' is an edit icon shown when its boolean
		 *    row property is true. A click emits {@link action_confirmed}.
		 *  * ''status'' is a centered circle. If the row has a
		 *    ''tooltip-<name>'' string property, it is used as the
		 *    mouseover tooltip. A text column does the same when
		 *    that property is set.
		 *  * ''monitor-status'' is the Active Issues status. It shows the
		 *    {@link Argus.Shared.Monitoring.CheckStatus} dot, or a spinner
		 *    while that value is CHECKING.
		 *  * ''machine-kind'' is a 16px image of ''kind''.
		 *    LXC and a virtual machine both use application-x-addon.
		 *    A computer leaves it empty. The tooltip is the kind name.
		 *  * ''tree'' is a {@link Gtk.TreeExpander} with no child.
		 *    The arrow is hidden when the row has no containers.
		 *  * ''tree-text'' is that expander with this column's text
		 *    as its child. A ''kind'' on the row is written in front
		 *    of the text. The arrow is hidden when the row has no
		 *    containers.
		 *  * ''tick'' is an image.
		 *  * ''leaf'' is a leaf icon when the int property is not zero.
		 *    The mouseover says the package is top level. A row whose
		 *    ''agent-id'' is zero says that is true on at least one machine.
		 *  * The row header is bold when {@link bold_header} is true.
		 *
		 * A column whose database name is on the row fills its cell. Other columns stay empty.
		 *
		 * @param column column definition from the CSV
		 * @param header_column true for the row header
		 * @return the factory that sets up each cell
		 */
		private Gtk.SignalListItemFactory column_factory(
			Store.ColumnSchema column,
			bool header_column
		) {
			if (Tab.ColumnRenderer.ColumnRenderer.types.has_key(column.format)) {
				var renderer_type =
					Tab.ColumnRenderer.ColumnRenderer.types.get(column.format);
				var renderer = (Tab.ColumnRenderer.ColumnRenderer) GLib.Object.new(
					renderer_type,
					page: this,
					column: column,
					header_column: header_column);
				this.column_renderers.add(renderer);
				return renderer.factory;
			}
			var name = column.name;
			var format = column.format;
			var attrs = new Pango.AttrList();
			attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
			var factory = new Gtk.SignalListItemFactory();
			factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				switch (format) {
					case "tick":
					case "tick-registered":
					case "tick-connected":
					case "leaf":
					case "rating":
					case "kind":
					case "machine-kind":
						item.child = new Gtk.Image() {
							halign = Gtk.Align.CENTER,
							hexpand = true,
							pixel_size = 16
						};
						break;

					case "check":
						var check = new Gtk.CheckButton() {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER
						};
						check.toggled.connect(() => {
							var row = item.item;
							if (row == null) {
								return;
							}
							var value = GLib.Value(GLib.Type.BOOLEAN);
							row.get_property(name, ref value);
							if (check.active != value.get_boolean()) {
								this.toggle_changed(row, name, check.active);
							}
						});
						item.child = check;
						break;

					case "edit-preview":
						var preview = new Gtk.Button.from_icon_name("document-edit-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Edit",
							css_classes = { "flat" },
							visible = false
						};
						preview.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = preview;
						break;

					case "install":
						var install_button = new Gtk.Button.from_icon_name("system-software-install-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Install"
						};
						install_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = install_button;
						break;

					case "edit":
						var edit_button = new Gtk.Button.from_icon_name("document-edit-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Edit",
							css_classes = { "flat" }
						};
						this.bind_property("refreshing", edit_button, "sensitive",
							GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
						edit_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = edit_button;
						break;

					case "play":
						var play_button = new Gtk.Button.from_icon_name("media-playback-start-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Run"
						};
						play_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = play_button;
						break;

					case "bin":
					case "remove":
					case "archive":
						var hold_button = new Argus.Controller.Widget.HoldButton() {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							visible = false
						};
						if (format == "archive") {
							hold_button.icon_name = "user-trash-symbolic";
						}
						hold_button.short_click.connect(() => {
							var verb = format == "archive" ? "archive" : "remove";
							this.toasts.add_toast(new Adw.Toast("Click and hold to " + verb));
						});
						hold_button.confirmed.connect(() => {
							if (item.item != null) {
								this.remove_confirmed((GLib.Object) item.item);
							}
						});
						item.child = hold_button;
						break;

					case "number":
					case "percent":
					case "bytes":
					case "mhz":
						item.child = new Gtk.Label("") {
							xalign = 1,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						break;

					case "recent-created":
					case "recent-last-connected":
					case "date":
					case "elapsed":
					case "cidr":
						item.child = new Gtk.Label("") {
							xalign = 0,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						break;

					case "dim-text":
						item.child = new Gtk.Label("") {
							xalign = 0,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							css_classes = { "dim-label" },
							attributes = header_column ? attrs : null
						};
						break;

					case "text":
						item.child = new Gtk.Label("") {
							xalign = 0,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						break;

					case "tree":
						item.child = new Gtk.TreeExpander() {
							indent_for_depth = true,
							indent_for_icon = false
						};
						break;

					case "tree-text":
						var tree_label = new Gtk.Label("") {
							xalign = 0,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						item.child = new Gtk.TreeExpander() {
							indent_for_depth = true,
							indent_for_icon = false,
							child = tree_label
						};
						break;

					default:
						item.child = new Gtk.Label("") {
							xalign = 0,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						break;
				}
				item.child.set_data("argus-grid-row", item);
			});
			factory.unbind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				if (item.child == null) {
					return;
				}
				var binding = item.child.get_data<GLib.Binding>("argus-column-binding");
				if (binding != null) {
					binding.unbind();
				}
				item.child.set_data<GLib.Binding>("argus-column-binding", null);
				if (item.child is Argus.Controller.Widget.HoldButton) {
					((Argus.Controller.Widget.HoldButton) item.child).reset();
				}
			});
			factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (GLib.Object) item.item;
				if (item.child == null) {
					return;
				}
				if (format == "tree" || format == "tree-text") {
					var expander = (Gtk.TreeExpander) item.child;
					if (!(row is Gtk.TreeListRow)) {
						expander.hide_expander = true;
					}
					if (row is Gtk.TreeListRow) {
						var list_row = (Gtk.TreeListRow) row;
						expander.list_row = list_row;
						expander.hide_expander = !list_row.expandable;
						if (list_row.item == null) {
							return;
						}
						row = list_row.item;
					}
					if (format == "tree") {
						return;
					}
					var name_label = (Gtk.Label) expander.child;
					var shown_name = "";
					var name_prop = row.get_class().find_property(name);
					if (name_prop != null && name_prop.value_type == GLib.Type.STRING) {
						var name_value = GLib.Value(GLib.Type.STRING);
						row.get_property(name, ref name_value);
						shown_name = name_value.get_string() != null ? name_value.get_string() : "";
					}
					var kind_prop = row.get_class().find_property("kind");
					if (kind_prop != null && kind_prop.value_type == GLib.Type.STRING) {
						var kind_value = GLib.Value(GLib.Type.STRING);
						row.get_property("kind", ref kind_value);
						var kind_text = kind_value.get_string();
						if (kind_text != null && kind_text != "") {
							shown_name = kind_text + " " + shown_name;
						}
					}
					name_label.label = shown_name;
					name_label.tooltip_text = shown_name != "" ? shown_name : null;
					return;
				}
				if (row is Gtk.TreeListRow) {
					var listed = ((Gtk.TreeListRow) row).item;
					if (listed == null) {
						return;
					}
					row = listed;
				}
				var prior = item.child.get_data<GLib.Binding>("argus-column-binding");
				if (prior != null) {
					prior.unbind();
				}
				item.child.set_data<GLib.Binding>("argus-column-binding", null);
				item.child.remove_css_class("dim-label");
				var dim_prop = row.get_class().find_property("dimmed");
				if (format != "dim-text" && dim_prop != null &&
					dim_prop.value_type == GLib.Type.BOOLEAN) {
					var dim_val = GLib.Value(GLib.Type.BOOLEAN);
					row.get_property("dimmed", ref dim_val);
					if (dim_val.get_boolean()) {
						item.child.add_css_class("dim-label");
					}
				}
				var lookup = name;
				switch (format) {
					case "dim-text":
						item.child.add_css_class("dim-label");
						break;

					case "edit":
						return;

					case "play":
						return;

					case "install": //FIXME = this logic shoudl not really be here
						var install_button = (Gtk.Button) item.child;
						install_button.sensitive = true;
						var version_prop = row.get_class().find_property("version-id");
						var file_prop = row.get_class().find_property("filename");
						if (version_prop == null || file_prop == null) {
							return;
						}
						var version_val = GLib.Value(version_prop.value_type);
						var file_val = GLib.Value(GLib.Type.STRING);
						row.get_property("version-id", ref version_val);
						row.get_property("filename", ref file_val);
						var version_id = (int64) 0;
						if (version_prop.value_type == GLib.Type.INT64) {
							version_id = version_val.get_int64();
						}
						if (version_prop.value_type == GLib.Type.INT) {
							version_id = version_val.get_int();
						}
						var filename = file_val.get_string();
						if (filename == null) {
							filename = "";
						}
						install_button.sensitive = version_id > 0 && filename != "";
						return;

					case "remove":
						lookup = "installed";
						break;

					case "archive":
						lookup = "id";
						break;

					case "machine-kind":
						lookup = "kind";
						break;

					case "kind":
						lookup = "source";
						break;

					case "check":
					case "edit-preview":
						if (row.get_class().find_property(name) == null) {
							return;
						}
						item.child.set_data("argus-column-binding", row.bind_property(
							name, item.child, format == "check" ? "active" : "visible",
							GLib.BindingFlags.SYNC_CREATE));
						return;
				}
				var prop = row.get_class().find_property(lookup);
				if (prop == null) {
					return;
				}
				var value = GLib.Value(prop.value_type);
				((GLib.Object) row).get_property(lookup, ref value);
				var shown = "";
				switch (prop.value_type) {
					case GLib.Type.INT:
						shown = value.get_int().to_string();
						break;

					case GLib.Type.INT64:
						shown = value.get_int64().to_string();
						break;

					case GLib.Type.BOOLEAN:
						shown = value.get_boolean() ? "1" : "0";
						break;

					default:
						if (prop.value_type.is_enum()) {
							shown = value.get_enum().to_string();
							break;
						}
						shown = value.get_string();
						break;
				}
				switch (format) {
					case "recent-created":
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								"display-created", item.child, "label",
								GLib.BindingFlags.SYNC_CREATE));
						break;

					case "recent-last-connected":
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								"display-last", item.child, "label",
								GLib.BindingFlags.SYNC_CREATE));
						break;

					case "date":
						var stamp = (int64) 0;
						if (prop.value_type == GLib.Type.INT64) {
							stamp = value.get_int64();
						}
						if (prop.value_type == GLib.Type.INT) {
							stamp = (int64) value.get_int();
						}
						var date_text = "";
						if (stamp > 0) {
							var when = new GLib.DateTime.from_unix_local(stamp);
							if (when != null) {
								var formatted = when.format("%Y-%m-%d");
								date_text = formatted != null ? formatted : "";
							}
						}
						var date_label = (Gtk.Label) item.child;
						date_label.label = date_text;
						date_label.tooltip_text = null;
						if (stamp > 0) {
							var tip_when = new GLib.DateTime.from_unix_local(stamp);
							if (tip_when != null) {
								date_label.tooltip_text = tip_when.format("%Y-%m-%d %H:%M:%S");
							}
						}
						break;

					case "elapsed":
						var elapsed_stamp = (int64) 0;
						if (prop.value_type == GLib.Type.INT64) {
							elapsed_stamp = value.get_int64();
						}
						if (prop.value_type == GLib.Type.INT) {
							elapsed_stamp = (int64) value.get_int();
						}
						var elapsed_label = (Gtk.Label) item.child;
						if (elapsed_stamp < 1) {
							elapsed_label.label = "";
							elapsed_label.tooltip_text = null;
							break;
						}
						var elapsed_when = new GLib.DateTime.from_unix_local(elapsed_stamp);
						elapsed_label.tooltip_text = null;
						if (elapsed_when != null) {
							elapsed_label.tooltip_text = elapsed_when.format("%Y-%m-%d %H:%M:%S");
						}
						var diff = new GLib.DateTime.now_local().to_unix() - elapsed_stamp;
						if (diff < 0) {
							diff = 0;
						}
						if (diff < 60) {
							elapsed_label.label = diff.to_string() + "s";
							break;
						}
						if (diff < 3600) {
							elapsed_label.label = (diff / 60).to_string() + "m";
							break;
						}
						if (diff < 86400) {
							var rem_mins = (diff % 3600) / 60;
							elapsed_label.label = (diff / 3600).to_string() + "h";
							if (rem_mins > 0) {
								elapsed_label.label = elapsed_label.label + " " + rem_mins.to_string() + "m";
							}
							break;
						}
						var rem_hours = (diff % 86400) / 3600;
						elapsed_label.label = (diff / 86400).to_string() + "d";
						if (rem_hours > 0) {
							elapsed_label.label = elapsed_label.label + " " + rem_hours.to_string() + "h";
						}
						break;

					case "mhz":
						var mhz = (int64) 0;
						if (prop.value_type == GLib.Type.INT64) {
							mhz = value.get_int64();
						}
						if (prop.value_type == GLib.Type.INT) {
							mhz = (int64) value.get_int();
						}
						((Gtk.Label) item.child).label = "";
						if (mhz > 0) {
							((Gtk.Label) item.child).label = mhz.to_string("%'" + int64.FORMAT) + " MHz";
						}
						break;

					case "cidr":
						var mask_prop = row.get_class().find_property("mask");
						if (shown == "" || mask_prop == null) {
							((Gtk.Label) item.child).label = shown;
							break;
						}
						var mask_value = GLib.Value(mask_prop.value_type);
						row.get_property("mask", ref mask_value);
						var mask_text = mask_value.get_string();
						if (mask_text == null || mask_text == "") {
							((Gtk.Label) item.child).label = shown;
							break;
						}
						var mask_addr = new GLib.InetAddress.from_string(mask_text);
						if (mask_addr == null) {
							((Gtk.Label) item.child).label = shown;
							break;
						}
						unowned uint8[] bytes = mask_addr.to_bytes();
						var size = mask_addr.get_native_size();
						var prefix = 0;
						var valid = true;
						var finished = false;
						for (var idx = (size_t) 0; idx < size; idx++) {
							var part = bytes[idx];
							if (finished && part != 0) {
								valid = false;
								break;
							}
							if (part == 0xff) {
								prefix += 8;
								continue;
							}
							finished = true;
							var bits = part;
							for (var bit = 0; bit < 8; bit++) {
								if ((bits & 0x80) == 0) {
									if (bits != 0) {
										valid = false;
									}
									break;
								}
								prefix++;
								bits = (uint8) (bits << 1);
							}
							if (!valid) {
								break;
							}
						}
						((Gtk.Label) item.child).label = shown;
						if (valid) {
							((Gtk.Label) item.child).label = shown + "/" + prefix.to_string();
						}
						break;

					case "tick-registered":
						var registered_tick = (Gtk.Image) item.child;
						var registered_on = false;
						if (prop.value_type == GLib.Type.INT) {
							registered_on = value.get_int() == 1;
						}
						if (prop.value_type == GLib.Type.INT64) {
							registered_on = value.get_int64() == 1;
						}
						registered_tick.icon_name = registered_on ?
							"object-select-symbolic" : null;
						registered_tick.visible = registered_on;
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								"status", item.child, "visible",
								GLib.BindingFlags.SYNC_CREATE));
						break;

					case "tick-connected":
						var connected_tick = (Gtk.Image) item.child;
						connected_tick.tooltip_text = null;
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								lookup, connected_tick, "icon-name",
								GLib.BindingFlags.SYNC_CREATE,
								(binding, from_value, ref to_value) => {
									var status = (Argus.Shared.ConnectionStatus) from_value.get_enum();
									var icon = status.icon_name();
									connected_tick.icon_name = icon;
									connected_tick.visible = icon != "";
									if (status.is_flapping()) {
										connected_tick.tooltip_text = "Connection flapping";
									}
									return false;
								}));
						break;

					case "leaf":
						var leaf_image = (Gtk.Image) item.child;
						var leaf_on = false;
						if (prop.value_type == GLib.Type.INT) {
							leaf_on = value.get_int() != 0;
						}
						if (prop.value_type == GLib.Type.INT64) {
							leaf_on = value.get_int64() != 0;
						}
						leaf_image.visible = leaf_on;
						leaf_image.icon_name = leaf_on ? "leaf-symbolic" : null;
						leaf_image.tooltip_text = null;
						if (!leaf_on) {
							break;
						}
						var fleet = false;
						var agent_prop = row.get_class().find_property("agent-id");
						if (agent_prop != null && agent_prop.value_type == GLib.Type.INT64) {
							var agent_value = GLib.Value(GLib.Type.INT64);
							row.get_property("agent-id", ref agent_value);
							fleet = agent_value.get_int64() == 0;
						}
						leaf_image.tooltip_text = fleet ?
							"Top level on at least one machine." :
							"Top level package. Nothing installed on this machine depends on it.";
						break;

					case "rating":
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								lookup, item.child, "icon-name",
								GLib.BindingFlags.SYNC_CREATE,
								(binding, from_value, ref to_value) => {
									var mark = (Argus.Shared.OSQuery.ProgramClass.Rating) from_value.get_int();
									mark.show(item.child);
									return false;
								}));
						break;

					case "machine-kind":
						var machine_image = (Gtk.Image) item.child;
						machine_image.icon_name = null;
						machine_image.visible = false;
						machine_image.tooltip_text = null;
						switch (shown) {
							case "LXC":
							case "virtual machine":
#if ANDROID
								machine_image.icon_name = "application-x-addon-symbolic";
#else
								machine_image.icon_name = "application-x-addon";
#endif
								machine_image.visible = true;
								break;

							default:
								break;
						}
						if (shown != "") {
							machine_image.tooltip_text = shown;
						}
						break;

					case "kind":
						var kind_image = (Gtk.Image) item.child;
						kind_image.icon_name = "video-display-symbolic";
						kind_image.tooltip_text = "Application";
						if (shown == "service") {
							kind_image.icon_name = "network-wireless-symbolic";
							kind_image.tooltip_text = "Service";
						}
						kind_image.visible = true;
						break;

					case "tick":
						var tick_image = (Gtk.Image) item.child;
						var ticked = false;
						if (prop.value_type == GLib.Type.BOOLEAN) {
							ticked = value.get_boolean();
						}
						if (prop.value_type == GLib.Type.INT) {
							ticked = value.get_int() != 0;
						}
						if (prop.value_type == GLib.Type.INT64) {
							ticked = value.get_int64() != 0;
						}
						tick_image.icon_name = ticked ? "object-select-symbolic" : null;
						tick_image.visible = ticked;
						break;

					case "maxver":
						((Gtk.Label) item.child).label = shown;
						((Gtk.Label) item.child).remove_css_class("version-spread");
						var min_prop = row.get_class().find_property("min-version");
						if (min_prop != null) {
							var min_value = GLib.Value(min_prop.value_type);
							row.get_property("min-version", ref min_value);
							var min_text = min_value.get_string();
							if (min_text == null) {
								min_text = "";
							}
							if (min_text != shown) {
								((Gtk.Label) item.child).add_css_class("version-spread");
							}
						}
						break;

					case "bin":
					case "remove":
						var count = 0;
						if (prop.value_type == GLib.Type.INT) {
							count = value.get_int();
						}
						var button = (Argus.Controller.Widget.HoldButton) item.child;
						button.reset();
						button.visible = count > 0;
						button.tooltip_text = count.to_string();
						if (format == "bin") {
							button.tooltip_text = count.to_string() + " uninstallable";
						}
						break;

					case "archive":
						var archive_button = (Argus.Controller.Widget.HoldButton) item.child;
						archive_button.reset();
						archive_button.icon_name = "user-trash-symbolic";
						archive_button.visible = true;
						archive_button.tooltip_text = "Archive";
						break;

					case "bytes":
						var count = (uint64) 0;
						if (prop.value_type == GLib.Type.INT64) {
							count = (uint64) value.get_int64();
						}
						if (prop.value_type == GLib.Type.INT) {
							count = (uint64) value.get_int();
						}
						var size = GLib.format_size(count, GLib.FormatSizeFlags.IEC_UNITS)
							.replace("\xc2\xa0", " ")
							.replace("TiB", "TB")
							.replace("GiB", "GB")
							.replace("MiB", "MB")
							.replace("KiB", "KB")
							.replace(".0 ", " ");
						((Gtk.Label) item.child).label = size;
						break;

					case "percent":
						((Gtk.Label) item.child).label = shown + "%";
						break;

					default:
						var text_label = (Gtk.Label) item.child;
						text_label.label = shown;
						text_label.tooltip_text = shown != "" ? shown : null;
						var tip_prop = row.get_class().find_property("tooltip-" + name);
						if (tip_prop != null) {
							var tip_val = GLib.Value(GLib.Type.STRING);
							row.get_property("tooltip-" + name, ref tip_val);
							var tip = tip_val.get_string();
							if (tip != null && tip != "") {
								text_label.tooltip_text = tip;
							}
						}
						if (name == "name") {
							this.mark_explicit(text_label, row, header_column);
						}
						break;
				}
			});
			return factory;
		}

		/**
		 * Underline a package name that was explicitly installed.
		 *
		 * The row header stays bold. A row without an ''explicit''
		 * property, or with that flag clear, is plain text.
		 *
		 * @param label the name cell
		 * @param row the grid row
		 * @param header_column true when this column is the row header
		 */
		private void mark_explicit(Gtk.Label label, GLib.Object row, bool header_column)
		{
			var attrs = new Pango.AttrList();
			if (header_column) {
				attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
			}
			var on = false;
			var prop = row.get_class().find_property("explicit");
			if (prop != null && prop.value_type == GLib.Type.INT) {
				var value = GLib.Value(GLib.Type.INT);
				row.get_property("explicit", ref value);
				on = value.get_int() != 0;
			}
			label.tooltip_text = null;
			if (on) {
				attrs.insert(Pango.attr_underline_new(Pango.Underline.SINGLE));
				label.tooltip_text = "Explicitly installed";
			}
			label.attributes = attrs;
		}

		/**
		 * Render {@link Argus.Controller.Store.KeyValue.items} into
		 * {@link detail_scroll}.
		 *
		 * Replaces {@link detail_scroll}'s child with a fresh ''.vertical-list''
		 * box. Renders collapsible {@link Gtk.Expander} sections when expander
		 * rows are present, otherwise one flat {@link Gtk.ListBox}.
		 *
		 * @param store key-value store backing this detail view
		 */
		public virtual void fill_detail(Argus.Controller.Store.KeyValue store)
		{
			var list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.detail_scroll.child = list;
			if (store.items.size == 0) {
				return;
			}
			var key_group = new Gtk.SizeGroup(Gtk.SizeGroupMode.HORIZONTAL);
			var section = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.NONE,
				show_separators = true,
				css_classes = { "vertical-list-rows" },
				hexpand = true
			};
			var in_expander = false;
			if (!store.items.get(0).expander) {
				list.append(section);
			}
			foreach (var entry in store.items) {
				if (entry.expander) {
					section = new Gtk.ListBox() {
						selection_mode = Gtk.SelectionMode.NONE,
						show_separators = true,
						css_classes = { "vertical-list-rows" },
						hexpand = true
					};
					list.append(new Gtk.Expander(entry.key) {
						expanded = entry.expanded,
						css_classes = { "vertical-list-expander" },
						child = section
					});
					in_expander = true;
					continue;
				}
				if (in_expander && entry.indent == 0) {
					section = new Gtk.ListBox() {
						selection_mode = Gtk.SelectionMode.NONE,
						show_separators = true,
						css_classes = { "vertical-list-rows" },
						hexpand = true
					};
					list.append(section);
					in_expander = false;
				}
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					css_classes = { "vertical-list-row" },
					margin_start = entry.indent > 1 ? (entry.indent - 1) * 16 : 0,
					hexpand = true
				};
				var key_label = new Gtk.Label(entry.key) {
					xalign = 0,
					yalign = 0,
					css_classes = { "dim-label", "vertical-list-key" }
				};
				key_group.add_widget(key_label);
				line.append(key_label);
				section.append(line);
				var val_label = new Gtk.Label(entry.val) {
					xalign = 0,
					yalign = 0,
					hexpand = true,
					wrap = true,
					wrap_mode = Pango.WrapMode.WORD_CHAR,
					selectable = true,
					valign = Gtk.Align.START,
					css_classes = { "vertical-list-value" }
				};
				if (!entry.css_class.has_prefix("status-")) {
					if (entry.css_class != "") {
						val_label.add_css_class(entry.css_class);
					}
					if (entry.tooltip != "") {
						val_label.tooltip_text = entry.tooltip;
					}
					line.append(val_label);
					continue;
				}
				var status_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true
				};
				status_box.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", entry.css_class },
					halign = Gtk.Align.START,
					valign = Gtk.Align.CENTER
				});
				status_box.append(val_label);
				if (entry.tooltip != "") {
					status_box.tooltip_text = entry.tooltip;
				}
				line.append(status_box);
			}
		}

		/**
		 * Load per-agent data for a machine detail tab.
		 *
		 * {@link Asset.Machine.Detail} calls this on {@link Tab.Base}.
		 * Detail sub-tabs override with the full fetch.
		 *
		 * @param agent_id selected machine agent id
		 * @param force load even when {@link dirty} is false
		 */
		public virtual void load(int agent_id, bool force = false)
		{
		}
	}
}
