#pragma once

#include <jni.h>

#include <glib.h>

G_BEGIN_DECLS

/**
 * WinPR JNI forwarding and HOME / XDG paths before the controller
 * uses FreeRDP. Called from PairBrowse.nativeBind on library load.
 */
void argus_android_freerdp_bind (JNIEnv *env, jobject context);

/**
 * JNIEnv for Vala/C calling back into Java (pair browse, etc.).
 * The JavaVM is captured in {@link argus_android_freerdp_bind}.
 */
JNIEnv *argus_android_jni_env (void);

G_END_DECLS