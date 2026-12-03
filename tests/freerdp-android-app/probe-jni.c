#include "freerdp-android.h"
#include "probe-frame.h"

#include <freerdp/gdi/gdi.h>
#include <freerdp/settings.h>
#include <freerdp/settings_keys.h>

#include <android/log.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main (int argc, char **argv);

static jobject probe_activity = NULL;
static jmethodID probe_on_frame = NULL;

static void
probe_capture_stdio (void)
{
	const char *home;
	char path[512];
	FILE *out;

	home = getenv ("HOME");
	if (home == NULL || home[0] == '\0') {
		return;
	}
	if (snprintf (path, sizeof (path), "%s/freerdp-probe.txt", home)
		>= (int) sizeof (path)) {
		return;
	}
	out = fopen (path, "w");
	if (out == NULL) {
		return;
	}
	setvbuf (out, NULL, _IONBF, 0);
	dup2 (fileno (out), STDOUT_FILENO);
	dup2 (fileno (out), STDERR_FILENO);
}

void
argus_freerdp_android_probe_allow_large_updates (void *settings)
{
	freerdp_settings_set_uint32 (settings, FreeRDP_MultifragMaxRequestSize,
		8 * 1024 * 1024);
}

void
argus_freerdp_android_probe_note (const char *text)
{
	__android_log_print (ANDROID_LOG_INFO, "FreerdpProbe", "%s", text);
}

void
argus_freerdp_android_probe_frame (void *gdi_ptr, int width, int height, int stride)
{
	JNIEnv *env;
	rdpGdi *gdi;
	const uint8_t *src;
	jintArray pixels;
	jint *dst;
	int y;
	int x;
	int step;

	gdi = gdi_ptr;
	if (probe_activity == NULL || probe_on_frame == NULL || gdi == NULL) {
		return;
	}
	if (gdi->primary_buffer == NULL || gdi->width < 1 || gdi->height < 1) {
		return;
	}
	width = gdi->width;
	height = gdi->height;
	step = (int) gdi->bitmap_stride;
	if (step < width * 4) {
		step = width * 4;
	}
	__android_log_print (ANDROID_LOG_INFO, "FreerdpProbe",
		"frame %dx%d stride=%u bitmap_stride=%u step=%d fmt=%08x",
		width, height, gdi->stride, gdi->bitmap_stride, step, gdi->dstFormat);
	env = argus_android_jni_env ();
	if (env == NULL) {
		return;
	}
	pixels = (*env)->NewIntArray (env, width * height);
	if (pixels == NULL) {
		return;
	}
	dst = (*env)->GetIntArrayElements (env, pixels, NULL);
	if (dst == NULL) {
		(*env)->DeleteLocalRef (env, pixels);
		return;
	}
	src = gdi->primary_buffer;
	(void) stride;
	for (y = 0; y < height; y++) {
		const uint8_t *row = src + (size_t) y * (size_t) step;
		for (x = 0; x < width; x++) {
			uint32_t pix;

			memcpy (&pix, row + (size_t) x * 4, 4);
			dst[(size_t) y * (size_t) width + (size_t) x] =
				(jint) (pix | 0xFF000000u);
		}
	}
	(*env)->ReleaseIntArrayElements (env, pixels, dst, 0);
	(*env)->CallVoidMethod (env, probe_activity, probe_on_frame,
		width, height, pixels);
	(*env)->DeleteLocalRef (env, pixels);
	if ((*env)->ExceptionCheck (env)) {
		(*env)->ExceptionDescribe (env);
		(*env)->ExceptionClear (env);
	}
}

JNIEXPORT jint JNICALL
Java_org_roojs_argus_freerdpprobe_ProbeActivity_nativeRun (
	JNIEnv *env,
	jobject activity)
{
	char *argv[] = { "argus-freerdp-android-probe", "192.168.88.132", "3391", NULL };
	jclass activity_class;

	setenv ("WLOG_LEVEL", "DEBUG", 1);
	setenv ("WLOG_APPENDER", "console", 1);
	activity_class = (*env)->GetObjectClass (env, activity);
	probe_on_frame = (*env)->GetMethodID (env, activity_class, "onFrame",
		"(II[I)V");
	if (probe_activity != NULL) {
		(*env)->DeleteGlobalRef (env, probe_activity);
	}
	probe_activity = (*env)->NewGlobalRef (env, activity);
	argus_android_freerdp_bind (env, activity);
	probe_capture_stdio ();
	return main (3, argv);
}
