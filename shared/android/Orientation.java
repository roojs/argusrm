package org.roojs.argus;

import android.content.Context;
import android.content.res.Configuration;

/**
 * Screen orientation for the native controller.
 *
 * {@link #bind} runs from {@link ArgusApplication#onCreate} after the
 * controller library loads. {@link nativeBind} stores the class for
 * JNI from the GTK thread. {@link #isPortrait} reads
 * {@link Configuration#orientation} from the application context.
 */
public final class Orientation {
	private static Context appContext;

	private Orientation() {
	}

	public static void bind(Context context) {
		appContext = context.getApplicationContext();
		nativeBind();
	}

	private static native void nativeBind();

	public static boolean isPortrait() {
		if (appContext == null) {
			return false;
		}
		return appContext.getResources().getConfiguration().orientation
			== Configuration.ORIENTATION_PORTRAIT;
	}
}