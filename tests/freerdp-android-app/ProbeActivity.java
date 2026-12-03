package org.roojs.argus.freerdpprobe;

import android.app.Activity;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.os.Bundle;
import android.util.Log;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.TextView;

import java.io.File;
import java.io.FileInputStream;

public class ProbeActivity extends Activity {
	private static final String TAG = "FreerdpProbe";
	private TextView view;
	private ImageView picture;
	private Bitmap shown;

	static {
		System.loadLibrary("argus-freerdp-android-probe");
	}

	private native int nativeRun();

	@Override
	protected void onCreate(Bundle savedInstanceState) {
		super.onCreate(savedInstanceState);
		picture = new ImageView(this);
		picture.setScaleType(ImageView.ScaleType.FIT_CENTER);
		picture.setBackgroundColor(0xFF101010);
		view = new TextView(this);
		view.setText("FreeRDP probe running");
		view.setTextColor(0xFFFFFFFF);
		FrameLayout root = new FrameLayout(this);
		root.addView(picture, new FrameLayout.LayoutParams(
			ViewGroup.LayoutParams.MATCH_PARENT,
			ViewGroup.LayoutParams.MATCH_PARENT));
		root.addView(view);
		setContentView(root);
		if (checkSelfPermission("android.permission.ACCESS_LOCAL_NETWORK")
			!= PackageManager.PERMISSION_GRANTED) {
			requestPermissions(
				new String[] { "android.permission.ACCESS_LOCAL_NETWORK" }, 1);
			return;
		}
		startProbe(view);
	}

	@Override
	public void onRequestPermissionsResult(
		int requestCode, String[] permissions, int[] grantResults)
	{
		super.onRequestPermissionsResult(requestCode, permissions, grantResults);
		if (grantResults.length == 0
			|| grantResults[0] != PackageManager.PERMISSION_GRANTED) {
			view.setText("local network permission denied");
			return;
		}
		startProbe(view);
	}

	public void onFrame(int width, int height, int[] pixels) {
		final Bitmap bitmap = Bitmap.createBitmap(
			pixels, width, height, Bitmap.Config.ARGB_8888);
		Log.i(TAG, "drew " + width + "x" + height);
		runOnUiThread(new Runnable() {
			@Override
			public void run() {
				picture.setImageBitmap(bitmap);
				view.setText("");
				if (shown != null) {
					shown.recycle();
				}
				shown = bitmap;
			}
		});
	}

	private void startProbe(TextView view)
	{
		Thread worker = new Thread(new Runnable() {
			@Override
			public void run() {
				String shown;
				try {
					int code = nativeRun();
					shown = "probe finished " + code + "\n" + readResult();
				} catch (Throwable thrown) {
					shown = "probe threw " + thrown;
				}
				Log.i(TAG, shown);
				final String text = shown;
				runOnUiThread(new Runnable() {
					@Override
					public void run() {
						view.setText(text);
					}
				});
			}
		}, "freerdp-probe-ui");
		worker.start();
	}

	private String readResult() {
		File result = new File(getFilesDir(), "freerdp-probe.txt");
		if (!result.isFile()) {
			return "";
		}
		try {
			FileInputStream in = new FileInputStream(result);
			byte[] body = in.readAllBytes();
			in.close();
			return new String(body);
		} catch (Exception error) {
			return error.toString();
		}
	}
}
