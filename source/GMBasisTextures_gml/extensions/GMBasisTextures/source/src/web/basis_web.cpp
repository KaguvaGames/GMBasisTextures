// HTML5: the few functions that GMBasisTexturesWeb.js calls, in a worker of the browser. Compiled only to WebAssembly.
#include "../core/basis_core.h"

#include <emscripten.h>

#include <string>

using namespace gmbasis;

namespace
{
Fail gFail;
Info gInfo;
Layout gLayout;
int gNumbers[20];
} // namespace

extern "C"
{

EMSCRIPTEN_KEEPALIVE const char* gmb_error() { return gFail.message.c_str(); }
EMSCRIPTEN_KEEPALIVE int gmb_code() { return gFail.code; }
EMSCRIPTEN_KEEPALIVE const int* gmb_numbers() { return gNumbers; }

EMSCRIPTEN_KEEPALIVE int gmb_inspect(const void* data, std::size_t size)
{
    gFail = Fail();
    if (!inspect(data, size, gInfo, gFail))
        return 0;
    const int n[] = {gInfo.width, gInfo.height, gInfo.levels, gInfo.layers, gInfo.source, gInfo.blockWidth, gInfo.blockHeight, gInfo.alpha, gInfo.srgb};
    std::copy(std::begin(n), std::end(n), gNumbers);
    return 1;
}

// After gmb_inspect. Returns the bytes, 0 = it can't be done
EMSCRIPTEN_KEEPALIVE std::size_t gmb_layout(int format, int first, int count, int layer)
{
    Request r;
    r.format = format;
    r.container = Bare;
    r.first = first;
    r.count = count;
    r.layer = layer;
    gFail = Fail();
    if (!layout(gInfo, r, gLayout, gFail))
        return 0;
    const int n[] = {gLayout.width, gLayout.height, gLayout.paddedWidth, gLayout.paddedHeight, gLayout.levels, gLayout.blockWidth, gLayout.blockHeight, gLayout.blockBytes};
    std::copy(std::begin(n), std::end(n), gNumbers);
    return gLayout.bytes;
}

EMSCRIPTEN_KEEPALIVE int gmb_transcode(const void* data, std::size_t size, int format, int first, int count, int layer, void* out, std::size_t capacity)
{
    Request r;
    r.format = format;
    r.container = Bare;
    r.first = first;
    r.count = count;
    r.layer = layer;
    gFail = Fail();
    return transcode(data, size, r, out, capacity, gFail);
}

} // extern "C"
