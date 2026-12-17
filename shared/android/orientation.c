#include "orientation.h"

#include "freerdp-android.h"

#include <jni.h>

static jclass argus_android_orientation_cls = NULL;
static jmethodID argus_android_orientation_is_portrait = NULL;

JNIEXPORT void JNICALL
Java_org_roojs_argus_Orientation_nativeBind (JNIEnv *env, jclass cls)
{
	if (argus_android_orientation_cls != NULL) {
		(*env)->DeleteGlobalRef (env, argus_android_orientation_cls);
	}
	argus_android_orientation_cls = (*env)->NewGlobalRef (env, cls);
	argus_android_orientation_is_portrait = (*env)->GetStaticMethodID (env, cls,
		"isPortrait", "()Z");
	if (argus_android_orientation_is_portrait == NULL) {
		(*env)->ExceptionClear (env);
		g_warning ("android orient: isPortrait missing at bind");
		return;
	}
	g_message ("android orient: bound");
}

gboolean
argus_android_portrait (void)
{
	JNIEnv *env;
	jboolean val;

	env = argus_android_jni_env ();
	if (env == NULL || argus_android_orientation_cls == NULL
		|| argus_android_orientation_is_portrait == NULL) {
		g_message ("android orient: not bound");
		return FALSE;
	}
	val = (*env)->CallStaticBooleanMethod (env,
		argus_android_orientation_cls,
		argus_android_orientation_is_portrait);
	if ((*env)->ExceptionCheck (env)) {
		(*env)->ExceptionClear (env);
		g_warning ("android orient: isPortrait call failed");
		return FALSE;
	}
	return val == JNI_TRUE;
}