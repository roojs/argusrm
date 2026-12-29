#pragma once

#include <glib.h>

G_BEGIN_DECLS

typedef void (*ArgusAndroidBack) (void *user_data);

void argus_android_back_bind (ArgusAndroidBack handler, void *user_data);

void argus_android_back (void);

G_END_DECLS
