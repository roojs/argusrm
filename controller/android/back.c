#include "back.h"

#include <jni.h>

static ArgusAndroidBack argus_android_back_handler = NULL;
static void *argus_android_back_target = NULL;

void
argus_android_back_bind (ArgusAndroidBack handler, void *user_data)
{
	argus_android_back_handler = handler;
	argus_android_back_target = user_data;
}

void
argus_android_back (void)
{
	if (argus_android_back_handler == NULL) {
		return;
	}
	argus_android_back_handler (argus_android_back_target);
}

JNIEXPORT void JNICALL
Java_org_roojs_argus_ControllerActivity_nativeBack (JNIEnv *env, jobject self)
{
	argus_android_back ();
}
