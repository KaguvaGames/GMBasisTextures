// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMBasisTexturesInternal_native.h"
#include "GMBasisTexturesInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMBasisTextures_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMBasisTextures_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE____basis_native_version()
{
    static std::string __result;
    __result = __basis_native_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE____basis_native_error()
{
    static std::string __result;
    __result = __basis_native_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE____basis_native_inspect(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: data, type: Buffer
    gm::wire::GMBuffer data = __buffer_queue.front();
    __buffer_queue.pop();

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    auto&& __result = __basis_native_inspect(data, size);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct BasisNativeInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT char* __EXT_NATIVE____basis_native_metadata(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: data, type: Buffer
    gm::wire::GMBuffer data = __buffer_queue.front();
    __buffer_queue.pop();

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    // field: key, type: String
    std::string_view key = gm::wire::codec::readValue<std::string_view>(__br);

    static std::string __result;
    __result = __basis_native_metadata(data, size, key);
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE____basis_native_size(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: data, type: Buffer
    gm::wire::GMBuffer data = __buffer_queue.front();
    __buffer_queue.pop();

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    // field: format, type: Float64
    double format = gm::wire::codec::readValue<double>(__br);

    // field: container, type: Float64
    double container = gm::wire::codec::readValue<double>(__br);

    // field: first, type: Float64
    double first = gm::wire::codec::readValue<double>(__br);

    // field: count, type: Float64
    double count = gm::wire::codec::readValue<double>(__br);

    // field: layer, type: Float64
    double layer = gm::wire::codec::readValue<double>(__br);

    auto&& __result = __basis_native_size(data, size, format, container, first, count, layer);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_decode(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: data, type: Buffer
    gm::wire::GMBuffer data = __buffer_queue.front();
    __buffer_queue.pop();

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    // field: format, type: Float64
    double format = gm::wire::codec::readValue<double>(__br);

    // field: container, type: Float64
    double container = gm::wire::codec::readValue<double>(__br);

    // field: first, type: Float64
    double first = gm::wire::codec::readValue<double>(__br);

    // field: count, type: Float64
    double count = gm::wire::codec::readValue<double>(__br);

    // field: layer, type: Float64
    double layer = gm::wire::codec::readValue<double>(__br);

    // field: destination, type: Buffer
    gm::wire::GMBuffer destination = __buffer_queue.front();
    __buffer_queue.pop();

    auto&& __result = __basis_native_decode(data, size, format, container, first, count, layer, destination);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_start(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: data, type: Buffer
    gm::wire::GMBuffer data = __buffer_queue.front();
    __buffer_queue.pop();

    // field: size, type: Float64
    double size = gm::wire::codec::readValue<double>(__br);

    // field: format, type: Float64
    double format = gm::wire::codec::readValue<double>(__br);

    // field: container, type: Float64
    double container = gm::wire::codec::readValue<double>(__br);

    // field: first, type: Float64
    double first = gm::wire::codec::readValue<double>(__br);

    // field: count, type: Float64
    double count = gm::wire::codec::readValue<double>(__br);

    // field: layer, type: Float64
    double layer = gm::wire::codec::readValue<double>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __basis_native_start(data, size, format, container, first, count, layer, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_take(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: job, type: Float64
    double job = gm::wire::codec::readValue<double>(__br);

    // field: destination, type: Buffer
    gm::wire::GMBuffer destination = __buffer_queue.front();
    __buffer_queue.pop();

    auto&& __result = __basis_native_take(job, destination);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_drop(double job)
{
    auto&& __result = __basis_native_drop(static_cast<double>(job));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_frame()
{
    auto&& __result = __basis_native_frame();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____basis_native_shutdown()
{
    __basis_native_shutdown();
    return 0;
}

