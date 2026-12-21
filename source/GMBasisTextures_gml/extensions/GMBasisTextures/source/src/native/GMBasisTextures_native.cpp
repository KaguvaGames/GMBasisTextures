// GMBasisTextures extension: the GML functions (declarations generated from spec.gmidl in code_gen/native). The work is in src/core.
#include "GMBasisTextures_native.h"

#include "core/GMExtUtils.h"
#include "jobs.h"

#include <cstring>
#include <limits>

using namespace gmbasis;
using gm::wire::GMBuffer;
using gm::wire::GMFunction;

#define GMBASISTEXTURES_VERSION "1.0.0"

namespace
{

// Only the game's thread calls these functions
std::string gError;
Jobs gJobs;

double bad(int code, std::string message)
{
    gError = std::move(message);
    return code;
}
double bad(const Fail& f) { return bad(f.code, f.message); }

unsigned char* bytes(const GMBuffer& b)
{
    return reinterpret_cast<unsigned char*>(const_cast<std::byte*>(reinterpret_cast<const std::byte*>(b.data())));
}

// GameMaker gives a buffer's whole room; `size` says how much of it is the file
bool sizeOf(const GMBuffer& b, double size, std::size_t& n)
{
    if (!(size >= 0) || size > static_cast<double>(b.length()))
    {
        bad(InvalidArgument, "the buffer is smaller than that");
        return false;
    }
    n = static_cast<std::size_t>(size);
    return true;
}

int whole(double v)
{
    return v >= -1e9 && v <= 1e9 ? static_cast<int>(v) : std::numeric_limits<int>::min();
}

Request requestOf(double format, double container, double first, double count, double layer)
{
    Request r;
    r.format = whole(format);
    r.container = whole(container);
    r.first = whole(first);
    r.count = whole(count);
    r.layer = whole(layer);
    return r;
}

// The bytes of the result, 0 = it can't be done
std::size_t resultSize(const GMBuffer& data, std::size_t size, const Request& r, Fail& f)
{
    Info info;
    Layout l;
    return inspect(bytes(data), size, info, f) && layout(info, r, l, f) ? l.bytes : 0;
}

} // namespace

std::string __basis_native_version() { return GMBASISTEXTURES_VERSION; }

std::string __basis_native_error() { return gError; }

gm_structs::BasisNativeInfo __basis_native_inspect(GMBuffer data, double size)
{
    gm_structs::BasisNativeInfo out{};
    Info info;
    Fail f;
    std::size_t n = 0;
    if (!sizeOf(data, size, n))
    {
        f.code = InvalidArgument;
        f.message = gError;
    }
    else
        inspect(bytes(data), n, info, f);
    out.code = f.code;
    out.message = f.message;
    out.width = info.width;
    out.height = info.height;
    out.levels = info.levels;
    out.layers = info.layers;
    out.source = info.source;
    out.block_width = info.blockWidth;
    out.block_height = info.blockHeight;
    out.alpha = info.alpha;
    out.srgb = info.srgb;
    return out;
}

std::string __basis_native_metadata(GMBuffer data, double size, std::string_view key)
{
    std::size_t n = 0;
    std::string value;
    if (sizeOf(data, size, n))
        metadata(bytes(data), n, std::string(key).c_str(), value);
    return value;
}

double __basis_native_size(GMBuffer data, double size, double format, double container, double first, double count, double layer)
{
    std::size_t n = 0;
    if (!sizeOf(data, size, n))
        return InvalidArgument;
    Fail f;
    const std::size_t result = resultSize(data, n, requestOf(format, container, first, count, layer), f);
    return result == 0 ? bad(f) : static_cast<double>(result);
}

double __basis_native_decode(GMBuffer data, double size, double format, double container, double first, double count, double layer, GMBuffer destination)
{
    std::size_t n = 0;
    if (!sizeOf(data, size, n))
        return InvalidArgument;
    Fail f;
    return transcode(bytes(data), n, requestOf(format, container, first, count, layer), bytes(destination), static_cast<std::size_t>(destination.length()), f) ? static_cast<double>(Ok) : bad(f);
}

double __basis_native_start(GMBuffer data, double size, double format, double container, double first, double count, double layer, const GMFunction& callback)
{
    std::size_t n = 0;
    if (!sizeOf(data, size, n))
        return InvalidArgument;
    auto job = std::make_shared<Job>();
    job->request = requestOf(format, container, first, count, layer);
    job->outBytes = resultSize(data, n, job->request, job->fail);
    if (job->outBytes == 0)
        return bad(job->fail);
    job->in.reset(new (std::nothrow) unsigned char[n]);
    if (!job->in)
        return bad(OutOfMemory, "not enough memory");
    std::memcpy(job->in.get(), bytes(data), n);
    job->inBytes = n;
    job->finished = [callback](const Job& j) {
        callback.call(static_cast<double>(j.id), static_cast<double>(j.fail.code), j.fail.message, static_cast<double>(j.outBytes), j.milliseconds);
    };
    const std::uint64_t id = gJobs.start(job);
    return id == 0 ? bad(NotSupported, "no thread could be started") : static_cast<double>(id);
}

double __basis_native_take(double job, GMBuffer destination)
{
    const auto id = job > 0 && job < 9e15 ? static_cast<std::uint64_t>(job) : 0;
    const JobPtr j = gJobs.finished(id);
    if (!j)
        return gJobs.known(id) ? bad(NotFinished, "the job has not finished") : bad(InvalidHandle, "no such job");
    if (j->fail.code != Ok)
        return bad(j->fail);
    if (static_cast<double>(destination.length()) < static_cast<double>(j->outBytes))
        return bad(BufferTooSmall, "the buffer is too small");
    std::memcpy(bytes(destination), j->out.get(), j->outBytes);
    gJobs.drop(id);
    return Ok;
}

double __basis_native_drop(double job)
{
    if (job > 0 && job < 9e15)
        gJobs.drop(static_cast<std::uint64_t>(job));
    return Ok;
}

double __basis_native_frame()
{
    gJobs.frame();
    return Ok;
}

void __basis_native_shutdown() { gJobs.shutdown(); }
