/*
 * ListModel for programs grid off-test (same signals as Store.Programs).
 */

public class ProgramsGridStore : GLib.Object, GLib.ListModel
{
	private Gee.ArrayList<Argus.Shared.OSQuery.Programs> items_store =
		new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();

	public bool busy { get; set; default = false; }

	public GLib.Type get_item_type() { return typeof(Argus.Shared.OSQuery.Programs); }

	public uint get_n_items() { return (uint) this.items_store.size; }

	public GLib.Object? get_item(uint position)
	{
		if (position >= (uint) this.items_store.size) {
			return null;
		}
		return this.items_store.get((int) position);
	}

	public void replace_all(Gee.ArrayList<Argus.Shared.OSQuery.Programs> rows)
	{
		var removed = (uint) this.items_store.size;
		this.items_store = rows;
		this.items_changed(0, removed, (uint) rows.size);
	}

	/**
	 * Same service fold as {@link Argus.Controller.Store.Programs.load}.
	 */
	public static Gee.ArrayList<Argus.Shared.OSQuery.Programs> fold_services(
		Gee.ArrayList<Argus.Shared.OSQuery.Programs> listed)
	{
		var want_translated = false;
		var languages = GLib.Intl.get_language_names();
		if (languages.length > 0 && languages[0].has_prefix("zh")) {
			want_translated = true;
		}
		var folded = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
		var at = new Gee.HashMap<string, int>();
		foreach (var row in listed) {
			if (row.source != "service") {
				folded.add(row);
				continue;
			}
			var service_key = row.identifying_number;
			var comma = service_key.index_of(",");
			if (comma > 0) {
				service_key = service_key.substring(0, comma);
			}
			if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", service_key)) {
				service_key = service_key.substring(0, service_key.last_index_of("_"));
			}
			var shown = row.name;
			if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", shown)) {
				shown = shown.substring(0, shown.last_index_of("_"));
			}
			if (service_key == "") {
				service_key = shown;
			}
			if (!at.has_key(service_key)) {
				at.set(service_key, folded.size);
				folded.add(row);
				continue;
			}
			var have = folded.get(at.get(service_key));
			have.installed = have.installed + row.installed;
			have.uninstall_count = have.uninstall_count + row.uninstall_count;
			var have_name = have.name;
			if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", have_name)) {
				have_name = have_name.substring(0, have_name.last_index_of("_"));
			}
			var have_ascii = GLib.Regex.match_simple("^[\\x00-\\x7F]*$", have_name);
			var shown_ascii = GLib.Regex.match_simple("^[\\x00-\\x7F]*$", shown);
			var have_matches = have_name != "" && want_translated != have_ascii;
			var shown_matches = shown != "" && want_translated != shown_ascii;
			if (shown_matches && !have_matches) {
				row.installed = have.installed;
				row.uninstall_count = have.uninstall_count;
				if (row.rating == 0) {
					row.rating = have.rating;
				}
				folded.set(at.get(service_key), row);
				continue;
			}
			if (have.rating == 0) {
				have.rating = row.rating;
			}
		}
		return folded;
	}
}