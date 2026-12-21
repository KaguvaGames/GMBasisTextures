#include "basis_core.h"

#include "basisu_transcoder.h"

#include <algorithm>
#include <cstring>
#include <memory>
#include <mutex>
#include <new>

namespace gmbasis
{

namespace
{

using basist::basis_tex_format;
using basist::ktx2_transcoder;
using basist::transcoder_texture_format;

constexpr int kLargest = 16384;

void start()
{
    static std::once_flag once;
    std::call_once(once, [] { basist::basisu_transcoder_init(); });
}

bool failed(Fail& f, int code, std::string message)
{
    f.code = code;
    f.message = std::move(message);
    return false;
}

int sourceOf(const ktx2_transcoder& k)
{
    if (k.is_hdr())
        return Hdr;
    if (k.is_etc1s())
        return Etc1s;
    if (k.is_uastc())
        return Uastc;
    if (k.is_xuastc_ldr())
        return Xuastc;
    if (k.is_astc_ldr())
        return AstcFile;
    return Xubc7;
}

// Basis Universal checks most of a file, but not whether its sizes make sense together
bool open(ktx2_transcoder& k, const void* data, std::size_t size, Info& info, Fail& f)
{
    static const unsigned char kMagic[12] = {0xAB, 'K', 'T', 'X', ' ', '2', '0', 0xBB, '\r', '\n', 0x1A, '\n'};
    if (!data || size < 80 || std::memcmp(data, kMagic, 12) != 0)
        return failed(f, DamagedData, size >= 2 && data && std::memcmp(data, "sB", 2) == 0 ? "this is a .basis file: only .ktx2 files are supported" : "this is not a KTX2 file");
    if (size > 0x7FFFFFFF)
        return failed(f, InvalidArgument, "the file is too large");
    std::uint32_t head[8];
    std::memcpy(head, static_cast<const unsigned char*>(data) + 16, sizeof(head)); // type size, width, height, depth, layers, faces, levels, packing
    if (head[1] == 0 || head[2] == 0 || head[1] > kLargest || head[2] > kLargest)
        return failed(f, NotSupported, "the picture's size is not between 1 and 16384 pixels");
    if (head[3] > 1 || head[5] != 1)
        return failed(f, NotSupported, "3D textures and cube maps are not supported");
    if (head[4] > 2048 || head[6] > 15)
        return failed(f, DamagedData, "the file is damaged: its header makes no sense");
    start();
    if (!k.init(data, static_cast<std::uint32_t>(size)))
        return failed(f, NotSupported, "the file is damaged, or it is a KTX2 file without Basis Universal data");
    info.width = static_cast<int>(k.get_width());
    info.height = static_cast<int>(k.get_height());
    info.levels = static_cast<int>(std::max(1u, k.get_levels()));
    info.layers = static_cast<int>(std::max(1u, k.get_layers()));
    info.source = sourceOf(k);
    info.blockWidth = static_cast<int>(k.get_block_width());
    info.blockHeight = static_cast<int>(k.get_block_height());
    info.alpha = k.get_has_alpha() != 0;
    info.srgb = k.is_srgb();
    if ((std::max(info.width, info.height) >> (info.levels - 1)) == 0)
        return failed(f, DamagedData, "the file is damaged: it has more levels than its size allows");
    return true;
}

transcoder_texture_format target(const Info& info, int format, const ktx2_transcoder& k)
{
    switch (format)
    {
    case Bc1: return transcoder_texture_format::cTFBC1_RGB;
    case Bc3: return transcoder_texture_format::cTFBC3_RGBA;
    case Bc7: return transcoder_texture_format::cTFBC7_RGBA;
    case Etc2: return info.alpha ? transcoder_texture_format::cTFETC2_RGBA : transcoder_texture_format::cTFETC1_RGB;
    case Astc:
        return info.source == Xuastc || info.source == AstcFile ? basist::basis_get_transcoder_texture_format_from_basis_tex_format(k.get_basis_tex_format())
                                                                 : transcoder_texture_format::cTFASTC_LDR_4x4_RGBA;
    default: return transcoder_texture_format::cTFRGBA32;
    }
}

void put(unsigned char*& p, std::uint32_t v)
{
    for (int i = 0; i < 4; i++)
        *p++ = static_cast<unsigned char>(v >> (i * 8));
}
void put24(unsigned char*& p, std::uint32_t v)
{
    for (int i = 0; i < 3; i++)
        *p++ = static_cast<unsigned char>(v >> (i * 8));
}

void writeHeader(unsigned char* p, int format, const Layout& l)
{
    const auto w = static_cast<std::uint32_t>(l.paddedWidth), h = static_cast<std::uint32_t>(l.paddedHeight);
    if (format == Rgba)
    {
        put(p, 0x20574152); // "RAW "
        put(p, w);
        put(p, h);
        put(p, 0);
        return;
    }
    if (format == Astc)
    {
        put(p, 0x5CA1AB13);
        *p++ = static_cast<unsigned char>(l.blockWidth);
        *p++ = static_cast<unsigned char>(l.blockHeight);
        *p++ = 1;
        put24(p, w);
        put24(p, h);
        put24(p, 1);
        return;
    }
    // GameMaker 2024.14 reads exactly two kinds of DDS: BC7 behind a DX10 header, and "DXT5". Others give rubbish or freeze it
    const bool mips = l.levels > 1;
    put(p, 0x20534444); // "DDS "
    put(p, 124);
    put(p, 0x81007u | (mips ? 0x20000u : 0u));
    put(p, h);
    put(p, w);
    put(p, (w + 3) / 4 * ((h + 3) / 4) * 16);
    put(p, 0);
    put(p, static_cast<std::uint32_t>(l.levels));
    for (int i = 0; i < 11; i++)
        put(p, 0);
    put(p, 32);
    put(p, 4);
    put(p, format == Bc7 ? 0x30315844u : 0x35545844u); // "DX10", "DXT5"
    for (int i = 0; i < 5; i++)
        put(p, 0);
    put(p, 0x1000u | (mips ? 0x400008u : 0u));
    for (int i = 0; i < 4; i++)
        put(p, 0);
    if (format == Bc7)
    {
        put(p, 98); // DXGI_FORMAT_BC7_UNORM
        put(p, 3);
        put(p, 0);
        put(p, 1);
        put(p, 0);
    }
}

} // namespace

bool inspect(const void* data, std::size_t size, Info& info, Fail& f)
{
    auto k = std::make_unique<ktx2_transcoder>();
    return open(*k, data, size, info, f);
}

bool metadata(const void* data, std::size_t size, const char* key, std::string& value)
{
    auto k = std::make_unique<ktx2_transcoder>();
    Info info;
    Fail f;
    if (!open(*k, data, size, info, f))
        return false;
    const basisu::uint8_vec* v = k->find_key(key);
    if (!v)
        return false;
    value.assign(reinterpret_cast<const char*>(v->data()), v->size());
    value.resize(std::strlen(value.c_str())); // values end with a zero byte
    return true;
}

bool layout(const Info& info, const Request& r, Layout& o, Fail& f)
{
    if (info.source == Hdr)
        return failed(f, NotSupported, "HDR pictures are not supported");
    if (r.format < 0 || r.format >= FormatCount)
        return failed(f, InvalidArgument, "no such format");
    if (r.format == Bc1 && info.alpha)
        return failed(f, InvalidArgument, "BC1 has no alpha, and this picture has");
    if (r.first < 0 || r.first >= info.levels)
        return failed(f, InvalidArgument, "the file has no such level: it has " + std::to_string(info.levels));
    if (r.layer < 0 || r.layer >= info.layers)
        return failed(f, InvalidArgument, "the file has no such layer: it has " + std::to_string(info.layers));
    if (r.count < 0 || r.count > info.levels - r.first)
        return failed(f, InvalidArgument, "the file has fewer levels than wanted");
    o = Layout();
    const bool astcFile = info.source == Xuastc || info.source == AstcFile;
    if (r.format != Rgba)
    {
        o.blockWidth = r.format == Astc && astcFile ? info.blockWidth : 4;
        o.blockHeight = r.format == Astc && astcFile ? info.blockHeight : 4;
        o.blockBytes = r.format == Bc1 || (r.format == Etc2 && !info.alpha) ? 8 : 16;
    }
    o.levels = r.count == 0 ? info.levels - r.first : r.count;
    if (r.container == GameMaker)
    {
        if (r.format == Bc1 || r.format == Etc2)
            return failed(f, NotSupported, "GameMaker can't load this format");
        if (r.format == Rgba || r.format == Astc)
            o.levels = 1; // these two containers have room for one
        o.header = r.format == Bc7 ? 148 : r.format == Bc3 ? 128 : 16;
    }
    o.width = std::max(1, info.width >> r.first);
    o.height = std::max(1, info.height >> r.first);
    // Whole blocks of 4 pixels on Windows, where the card refuses anything else. With levels the size must stay as it is
    const int unit = r.format == Rgba ? 1 : 4;
    o.paddedWidth = (o.width + unit - 1) / unit * unit;
    o.paddedHeight = (o.height + unit - 1) / unit * unit;
    if (r.format == Astc)
    {
        o.paddedWidth = o.width;
        o.paddedHeight = o.height;
    }
    std::uint64_t total = o.header;
    for (int i = 0; i < o.levels; i++)
    {
        const std::uint64_t w = static_cast<std::uint64_t>(std::max(1, o.width >> i)), h = static_cast<std::uint64_t>(std::max(1, o.height >> i));
        const auto bw = static_cast<std::uint64_t>(o.blockWidth), bh = static_cast<std::uint64_t>(o.blockHeight);
        total += (w + bw - 1) / bw * ((h + bh - 1) / bh) * static_cast<std::uint64_t>(o.blockBytes);
    }
    if (total > 0x7FFFFFFF)
        return failed(f, NotSupported, "the picture would need more than 2 GB");
    o.bytes = static_cast<std::size_t>(total);
    return true;
}

bool transcode(const void* data, std::size_t size, const Request& r, void* out, std::size_t capacity, Fail& f)
try
{
    auto k = std::make_unique<ktx2_transcoder>();
    Info info;
    Layout l;
    if (!open(*k, data, size, info, f) || !layout(info, r, l, f))
        return false;
    if (capacity < l.bytes)
        return failed(f, BufferTooSmall, "the buffer is too small: " + std::to_string(l.bytes) + " bytes are needed");
    if (!k->start_transcoding())
        return failed(f, DamagedData, "the file is damaged");
    if (k->is_video())
        return failed(f, NotSupported, "texture videos are not supported");
    const auto fmt = target(info, r.format, *k);
    if (!basist::basis_is_format_supported(fmt, k->get_basis_tex_format()))
        return failed(f, NotSupported, "this file can't become this format");
    auto* const start = static_cast<unsigned char*>(out);
    if (l.header)
        writeHeader(start, r.format, l);
    // The library writes 8 bytes at once and wants them aligned, but the header of a DDS file with BC7 has 148 bytes
    const std::size_t body = l.bytes - l.header;
    std::unique_ptr<std::uint64_t[]> aligned;
    if (reinterpret_cast<std::uintptr_t>(start + l.header) % 8 != 0)
        aligned.reset(new std::uint64_t[body / 8 + 1]);
    unsigned char* p = aligned ? reinterpret_cast<unsigned char*>(aligned.get()) : start + l.header;
    const std::uint32_t flags = r.noDeblock ? basist::cDecodeFlagsNoDeblockFiltering : 0;
    for (int i = 0; i < l.levels; i++)
    {
        const int w = std::max(1, l.width >> i), h = std::max(1, l.height >> i);
        const std::size_t units = static_cast<std::size_t>((w + l.blockWidth - 1) / l.blockWidth) * static_cast<std::size_t>((h + l.blockHeight - 1) / l.blockHeight);
        if (!k->transcode_image_level(static_cast<std::uint32_t>(r.first + i), static_cast<std::uint32_t>(r.layer), 0, p, static_cast<std::uint32_t>(units), fmt, flags))
            return failed(f, DamagedData, "the file is damaged");
        p += units * static_cast<std::size_t>(l.blockBytes);
    }
    if (aligned)
        std::memcpy(start + l.header, aligned.get(), body);
    return true;
}
catch (const std::bad_alloc&)
{
    return failed(f, OutOfMemory, "not enough memory");
}

} // namespace gmbasis
