#include "freerdp-android.h"

#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static JavaVM *argus_android_vm = NULL;
static char *argus_android_home_env = NULL;
static char *argus_android_xdg_config_env = NULL;
static char *argus_android_xdg_cache_env = NULL;

/**
 * libwinpr3.so has its own JNI_OnLoad to set jniVm, but Android only
 * calls JNI_OnLoad on the library System.loadLibrary opens (argus-controller).
 */
static void
argus_winpr_jni_init (JavaVM *vm, void *reserved)
{
	void *handle;
	jint (*winpr_on_load) (JavaVM *, void *);

	handle = dlopen ("libwinpr3.so", RTLD_NOW | RTLD_NOLOAD);
	if (handle == NULL) {
		handle = dlopen ("libwinpr3.so", RTLD_NOW);
	}
	if (handle == NULL) {
		g_warning ("android winpr: dlopen libwinpr3.so failed: %s",
			dlerror ());
		return;
	}
	winpr_on_load = (jint (*) (JavaVM *, void *)) dlsym (handle, "JNI_OnLoad");
	if (winpr_on_load == NULL) {
		g_warning ("android winpr: JNI_OnLoad missing in libwinpr3.so: %s",
			dlerror ());
		return;
	}
	winpr_on_load (vm, reserved);
	g_message ("android winpr: JNI_OnLoad forwarded");
}

JNIEXPORT jint JNICALL
JNI_OnLoad (JavaVM *vm, void *reserved)
{
	argus_winpr_jni_init (vm, reserved);
	return JNI_VERSION_1_6;
}

static gboolean
argus_android_env_assign (char **slot, const char *name, const char *value)
{
	size_t len;

	if (value == NULL || value[0] == '\0') {
		return FALSE;
	}
	len = strlen (name) + 1 + strlen (value) + 1;
	g_free (*slot);
	*slot = g_malloc (len);
	g_snprintf (*slot, len, "%s=%s", name, value);
	if (putenv (*slot) != 0) {
		g_warning ("android freerdp: putenv %s failed", name);
		return FALSE;
	}
	return TRUE;
}

static void
argus_android_ensure_dir (const char *path)
{
	struct stat st;

	if (path == NULL || path[0] == '\0') {
		return;
	}
	if (stat (path, &st) == 0) {
		return;
	}
	(void) mkdir (path, 0700);
}

static void
argus_android_set_freerdp_paths (JNIEnv *env, jobject context)
{
	jclass context_class;
	jclass file_class;
	jmethodID get_files_dir;
	jmethodID get_cache_dir;
	jmethodID get_absolute_path;
	jobject files_dir;
	jobject cache_dir;
	jstring home_path;
	jstring cache_path;
	const char *home_raw;
	const char *cache_raw;
	char argusrm_config[512];

	context_class = (*env)->FindClass (env, "android/content/Context");
	file_class = (*env)->FindClass (env, "java/io/File");
	if (context_class == NULL || file_class == NULL) {
		g_warning ("android freerdp: Context/File class missing");
		return;
	}
	get_files_dir = (*env)->GetMethodID (env, context_class, "getFilesDir",
		"()Ljava/io/File;");
	get_cache_dir = (*env)->GetMethodID (env, context_class, "getCacheDir",
		"()Ljava/io/File;");
	get_absolute_path = (*env)->GetMethodID (env, file_class, "getAbsolutePath",
		"()Ljava/lang/String;");
	if (get_files_dir == NULL || get_cache_dir == NULL
		|| get_absolute_path == NULL) {
		g_warning ("android freerdp: getFilesDir/getCacheDir missing");
		return;
	}
	files_dir = (*env)->CallObjectMethod (env, context, get_files_dir);
	cache_dir = (*env)->CallObjectMethod (env, context, get_cache_dir);
	if (files_dir == NULL || cache_dir == NULL) {
		g_warning ("android freerdp: files or cache dir unavailable");
		return;
	}
	home_path = (*env)->CallObjectMethod (env, files_dir, get_absolute_path);
	cache_path = (*env)->CallObjectMethod (env, cache_dir, get_absolute_path);
	if (home_path == NULL || cache_path == NULL) {
		g_warning ("android freerdp: absolute path unavailable");
		return;
	}
	home_raw = (*env)->GetStringUTFChars (env, home_path, NULL);
	cache_raw = (*env)->GetStringUTFChars (env, cache_path, NULL);
	if (home_raw == NULL || cache_raw == NULL) {
		g_warning ("android freerdp: UTF path missing");
		return;
	}
	if (!argus_android_env_assign (&argus_android_home_env, "HOME", home_raw)) {
		g_warning ("android freerdp: HOME assignment failed");
	}
	if (g_snprintf (argusrm_config, sizeof (argusrm_config), "%s/argusrm",
		home_raw) >= (int) sizeof (argusrm_config)) {
		g_warning ("android freerdp: config path truncated");
	} else {
		argus_android_ensure_dir (argusrm_config);
		if (!argus_android_env_assign (&argus_android_xdg_config_env,
			"XDG_CONFIG_HOME", argusrm_config)) {
			g_warning ("android freerdp: XDG_CONFIG_HOME assignment failed");
		}
	}
	if (g_snprintf (argusrm_config, sizeof (argusrm_config), "%s/argusrm",
		cache_raw) >= (int) sizeof (argusrm_config)) {
		g_warning ("android freerdp: cache path truncated");
	} else {
		argus_android_ensure_dir (argusrm_config);
		if (!argus_android_env_assign (&argus_android_xdg_cache_env,
			"XDG_CACHE_HOME", argusrm_config)) {
			g_warning ("android freerdp: XDG_CACHE_HOME assignment failed");
		}
	}
	g_message ("android freerdp: HOME=%s XDG_CACHE_HOME=%s/argusrm",
		home_raw, cache_raw);
	(*env)->ReleaseStringUTFChars (env, home_path, home_raw);
	(*env)->ReleaseStringUTFChars (env, cache_path, cache_raw);
}

void
argus_android_freerdp_bind (JNIEnv *env, jobject context)
{
	if ((*env)->GetJavaVM (env, &argus_android_vm) != JNI_OK) {
		g_message ("android freerdp: GetJavaVM failed");
		return;
	}
	argus_winpr_jni_init (argus_android_vm, NULL);
	argus_android_set_freerdp_paths (env, context);
}

JNIEnv *
argus_android_jni_env (void)
{
	JNIEnv *env = NULL;

	if (argus_android_vm == NULL) {
		g_message ("android freerdp: JavaVM not bound");
		return NULL;
	}
	if ((*argus_android_vm)->GetEnv (argus_android_vm, (void **) &env,
		JNI_VERSION_1_6) == JNI_OK) {
		return env;
	}
	if ((*argus_android_vm)->AttachCurrentThread (argus_android_vm, &env,
		NULL) != JNI_OK) {
		g_message ("android freerdp: attach failed");
		return NULL;
	}
	return env;
}