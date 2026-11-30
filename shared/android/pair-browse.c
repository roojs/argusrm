#include "pair-browse.h"

#include <dlfcn.h>
#include <jni.h>
#include <stdlib.h>
#include <string.h>

static JavaVM *argus_android_vm = NULL;

/**
 * libwinpr3.so has its own JNI_OnLoad to set jniVm, but Android only
 * calls JNI_OnLoad on the library System.loadLibrary opens (argus-controller).
 * Forward the JVM into WinPR before FreeRDP uses Unicode conversion.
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
		g_warning ("android winpr: dlopen libwinpr3.so failed");
		return;
	}
	winpr_on_load = (jint (*) (JavaVM *, void *)) dlsym (handle, "JNI_OnLoad");
	if (winpr_on_load == NULL) {
		g_warning ("android winpr: JNI_OnLoad missing in libwinpr3.so");
		return;
	}
	winpr_on_load (vm, reserved);
}

JNIEXPORT jint JNICALL
JNI_OnLoad (JavaVM *vm, void *reserved)
{
	argus_winpr_jni_init (vm, reserved);
	return JNI_VERSION_1_6;
}

/**
 * WinPR FreeRDP path resolution expects HOME and XDG dirs. GDK Android
 * leaves HOME unset; set them from the app Context like freerdp android client.
 */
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
	if (setenv ("HOME", home_raw, 1) != 0) {
		g_warning ("android freerdp: setenv HOME failed");
	}
	if (g_snprintf (argusrm_config, sizeof (argusrm_config), "%s/argusrm",
		home_raw) >= (int) sizeof (argusrm_config)) {
		g_warning ("android freerdp: config path truncated");
	} else if (setenv ("XDG_CONFIG_HOME", argusrm_config, 1) != 0) {
		g_warning ("android freerdp: setenv XDG_CONFIG_HOME failed");
	}
	if (g_snprintf (argusrm_config, sizeof (argusrm_config), "%s/argusrm",
		cache_raw) >= (int) sizeof (argusrm_config)) {
		g_warning ("android freerdp: cache path truncated");
	} else if (setenv ("XDG_CACHE_HOME", argusrm_config, 1) != 0) {
		g_warning ("android freerdp: setenv XDG_CACHE_HOME failed");
	}
	g_message ("android freerdp: HOME=%s XDG_CACHE_HOME=%s/argusrm",
		home_raw, cache_raw);
	(*env)->ReleaseStringUTFChars (env, home_path, home_raw);
	(*env)->ReleaseStringUTFChars (env, cache_path, cache_raw);
}

static jclass argus_android_pair_cls = NULL;
static jobject argus_android_pair_context = NULL;
static char *argus_android_phone_label_text = NULL;

JNIEXPORT void JNICALL
Java_org_roojs_argus_PairBrowse_nativeBind (JNIEnv *env,
                                            jclass cls,
                                            jobject context)
{
	if ((*env)->GetJavaVM (env, &argus_android_vm) != JNI_OK) {
		g_message ("android pair: GetJavaVM failed");
		return;
	}
	argus_android_set_freerdp_paths (env, context);
	if (argus_android_pair_cls != NULL) {
		(*env)->DeleteGlobalRef (env, argus_android_pair_cls);
	}
	argus_android_pair_cls = (*env)->NewGlobalRef (env, cls);
	if (argus_android_pair_context != NULL) {
		(*env)->DeleteGlobalRef (env, argus_android_pair_context);
	}
	argus_android_pair_context = (*env)->NewGlobalRef (env, context);
	g_message ("android pair: bound");
}

JNIEXPORT void JNICALL
Java_org_roojs_argus_PairBrowse_nativePhoneLabel (JNIEnv *env,
                                                  jclass cls,
                                                  jstring label)
{
	const char *utf;

	(void) cls;
	utf = (*env)->GetStringUTFChars (env, label, NULL);
	g_free (argus_android_phone_label_text);
	argus_android_phone_label_text = g_strdup (utf != NULL ? utf : "");
	if (utf != NULL) {
		(*env)->ReleaseStringUTFChars (env, label, utf);
	}
}

const char *
argus_android_phone_label (void)
{
	if (argus_android_phone_label_text == NULL) {
		return "";
	}
	return argus_android_phone_label_text;
}

static JNIEnv *
argus_android_jni_env (void)
{
	JNIEnv *env = NULL;

	if (argus_android_vm == NULL) {
		g_message ("android pair: JavaVM not bound");
		return NULL;
	}
	if ((*argus_android_vm)->GetEnv (argus_android_vm, (void **) &env,
		JNI_VERSION_1_6) == JNI_OK) {
		return env;
	}
	if ((*argus_android_vm)->AttachCurrentThread (argus_android_vm, &env,
		NULL) != JNI_OK) {
		g_message ("android pair: attach failed");
		return NULL;
	}
	return env;
}

static gboolean
argus_android_pair_ready (JNIEnv **env_out)
{
	JNIEnv *env;

	*env_out = NULL;
	env = argus_android_jni_env ();
	if (env == NULL || argus_android_pair_cls == NULL
		|| argus_android_pair_context == NULL) {
		g_message ("android pair: browse not bound");
		return FALSE;
	}
	*env_out = env;
	return TRUE;
}

void
argus_android_pair_browse_start (void)
{
	JNIEnv *env = NULL;
	jmethodID mid;

	if (!argus_android_pair_ready (&env)) {
		return;
	}
	mid = (*env)->GetStaticMethodID (env, argus_android_pair_cls, "start",
		"(Landroid/content/Context;)V");
	if (mid != NULL && !(*env)->ExceptionCheck (env)) {
		(*env)->CallStaticVoidMethod (env, argus_android_pair_cls, mid,
			argus_android_pair_context);
	}
	if ((*env)->ExceptionCheck (env)) {
		(*env)->ExceptionClear (env);
	}
}

char *
argus_android_pair_browse_poll (void)
{
	JNIEnv *env;
	jmethodID mid;
	jstring value;
	const char *utf;
	char *copy;

	env = argus_android_jni_env ();
	if (env == NULL || argus_android_pair_cls == NULL) {
		return g_strdup ("");
	}
	mid = (*env)->GetStaticMethodID (env, argus_android_pair_cls, "poll",
		"()Ljava/lang/String;");
	if (mid == NULL || (*env)->ExceptionCheck (env)) {
		(*env)->ExceptionClear (env);
		return g_strdup ("");
	}
	value = (*env)->CallStaticObjectMethod (env, argus_android_pair_cls, mid);
	if (value == NULL || (*env)->ExceptionCheck (env)) {
		(*env)->ExceptionClear (env);
		return g_strdup ("");
	}
	utf = (*env)->GetStringUTFChars (env, value, NULL);
	copy = g_strdup (utf != NULL ? utf : "");
	if (utf != NULL) {
		(*env)->ReleaseStringUTFChars (env, value, utf);
	}
	(*env)->DeleteLocalRef (env, value);
	return copy;
}

void
argus_android_pair_browse_stop (void)
{
	JNIEnv *env = NULL;
	jmethodID mid;

	if (!argus_android_pair_ready (&env)) {
		return;
	}
	mid = (*env)->GetStaticMethodID (env, argus_android_pair_cls, "stop",
		"(Landroid/content/Context;)V");
	if (mid != NULL && !(*env)->ExceptionCheck (env)) {
		(*env)->CallStaticVoidMethod (env, argus_android_pair_cls, mid,
			argus_android_pair_context);
	}
	if ((*env)->ExceptionCheck (env)) {
		(*env)->ExceptionClear (env);
	}
}
