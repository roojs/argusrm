#pragma once

#include <stdint.h>

void argus_freerdp_android_probe_note (const char *text);

void argus_freerdp_android_probe_allow_large_updates (void *settings);

void argus_freerdp_android_probe_frame (
	void *data, int width, int height, int stride);
