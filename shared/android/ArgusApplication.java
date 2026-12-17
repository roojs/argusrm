package org.roojs.argus;

import org.gtk.android.RuntimeApplication;

public class ArgusApplication extends RuntimeApplication {
	@Override
	public void onCreate() {
		PairBrowse.bindLibrary(this, "argus-controller");
		Orientation.bind(this);
		super.onCreate();
	}
}
