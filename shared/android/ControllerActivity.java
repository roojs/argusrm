package org.roojs.argus;

import android.os.Build;
import android.os.Bundle;
import android.window.OnBackInvokedCallback;
import org.gtk.android.GlibContext;
import org.gtk.android.ToplevelActivity;

public class ControllerActivity extends ToplevelActivity {
	private native void nativeBack();

	@Override
	protected void onCreate(Bundle savedInstanceState) {
		super.onCreate(savedInstanceState);
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
			return;
		}
		getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
			1000000,
			new OnBackInvokedCallback() {
				@Override
				public void onBackInvoked() {
					GlibContext.runOnMain(ControllerActivity.this::nativeBack);
				}
			});
	}

	@Override
	public void onBackPressed() {
		GlibContext.runOnMain(this::nativeBack);
	}
}
