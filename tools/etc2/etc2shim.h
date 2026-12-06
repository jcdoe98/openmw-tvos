// C interface to etcpak's ETC2 compressor/decoder (github.com/wolfpld/etcpak, BSD-3), for dds2ktx.swift
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
// rgba: straight RGBA8, top row first, w x h (any size). out: ceil(w/4)*ceil(h/4) blocks of 8 bytes (RGB) or 16 (RGBA).
void etc2_compress(const uint8_t* rgba, int w, int h, int withAlpha, uint8_t* out);
// decodes blocks back to RGBA8 (w x h), for checking
void etc2_decode(const uint8_t* blocks, int w, int h, int withAlpha, uint8_t* rgba);
#ifdef __cplusplus
}
#endif
