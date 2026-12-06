#include "etc2shim.h"
#include <vector>
#include <cstring>
#include "ProcessRGB.hpp"
#include "Decode.hpp"

// etcpak's ETC paths take pixels as BGRA (Bitmap loads PNGs with png_set_bgr for ETC) and need 4-aligned sizes
extern "C" void etc2_compress(const uint8_t* rgba, int w, int h, int withAlpha, uint8_t* out)
{
    const int pw = (w + 3) & ~3, ph = (h + 3) & ~3;
    std::vector<uint32_t> px(size_t(pw) * ph);
    for (int y = 0; y < ph; ++y)
        for (int x = 0; x < pw; ++x)
        {
            const uint8_t* s = rgba + (size_t(std::min(y, h - 1)) * w + std::min(x, w - 1)) * 4;  // pad by repeating edges
            px[size_t(y) * pw + x] = uint32_t(s[2]) | uint32_t(s[1]) << 8 | uint32_t(s[0]) << 16 | uint32_t(s[3]) << 24;
        }
    const uint32_t blocks = uint32_t(pw / 4) * uint32_t(ph / 4);
    std::vector<uint64_t> dst(size_t(blocks) * (withAlpha ? 2 : 1));
    // the compressors walk blocks left to right, 4 rows at a time, so hand them one 4-row strip per call
    for (int by = 0; by < ph / 4; ++by)
    {
        const uint32_t* src = px.data() + size_t(by) * 4 * pw;
        uint64_t* d = dst.data() + size_t(by) * (pw / 4) * (withAlpha ? 2 : 1);
        if (withAlpha) CompressEtc2Rgba(src, d, pw / 4, pw, true);
        else CompressEtc2Rgb(src, d, pw / 4, pw, true);
    }
    memcpy(out, dst.data(), dst.size() * 8);
}

extern "C" void etc2_decode(const uint8_t* blocks, int w, int h, int withAlpha, uint8_t* rgba)
{
    const int pw = (w + 3) & ~3, ph = (h + 3) & ~3;
    std::vector<uint32_t> px(size_t(pw) * ph);
    if (withAlpha) DecodeRGBA((const uint64_t*)blocks, px.data(), pw, ph);
    else DecodeRGB((const uint64_t*)blocks, px.data(), pw, ph);
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x)
        {
            uint32_t v = px[size_t(y) * pw + x];
            uint8_t* d = rgba + (size_t(y) * w + x) * 4;
            d[0] = v & 0xFF; d[1] = (v >> 8) & 0xFF; d[2] = (v >> 16) & 0xFF; d[3] = v >> 24;
        }
}
