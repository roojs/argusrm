#pragma once

#include <glib.h>

G_BEGIN_DECLS

/**
 * True when Android reports {@code Configuration.ORIENTATION_PORTRAIT}.
 *
 * False when landscape, JNI is not ready, or
 * {@link org.roojs.argus.Orientation#bind} has not run.
 */
gboolean argus_android_portrait (void);

G_END_DECLS