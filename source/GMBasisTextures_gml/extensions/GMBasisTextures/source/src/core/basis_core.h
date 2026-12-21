// Reads KTX2 files with Basis Universal data and turns them into what graphics cards read, in a container that GameMaker's
// texturegroup_add takes (DDS, ASTC, or GameMaker's own raw format). No GameMaker in here.
#pragma once

#include <cstddef>
#include <cstdint>
#include <string>

namespace gmbasis
{

enum Error
{
    Ok = 0,
    InvalidHandle = -1,
    InvalidArgument = -2,
    OutOfMemory = -3,
    NotFinished = -4,
    NotSupported = -5,
    FileNotFound = -6,
    DamagedData = -7,
    BufferTooSmall = -8,
    Cancelled = -9,
    LoadFailed = -10
};

// What comes out. The same numbers as BasisFormat in spec.gmidl
enum Format
{
    Rgba = 0, // 32 bits per pixel, everywhere
    Bc1 = 1,  // 4 bits, no alpha
    Bc3 = 2,  // 8 bits
    Bc7 = 3,  // 8 bits
    Etc2 = 4, // 4 bits, with alpha 8
    Astc = 5, // 8 bits (4x4) down to 0.9 bits (12x12): the block size of an ASTC file stays
    FormatCount = 6
};

// What went in. The same numbers as BasisSource
enum Source
{
    Etc1s = 0,
    Uastc = 1,
    Xuastc = 2, // ASTC blocks, packed again
    AstcFile = 3,
    Xubc7 = 4,
    Hdr = 5 // not supported: GameMaker has no such sprites
};

enum Container
{
    Bare = 0,     // only the blocks or pixels, all levels one after the other
    GameMaker = 1 // a file for texturegroup_add
};

struct Fail
{
    int code = Ok;
    std::string message;
};

struct Info
{
    int width = 0, height = 0, levels = 0, layers = 1, source = 0, blockWidth = 4, blockHeight = 4;
    bool alpha = false, srgb = false;
};

// Everything here is checked: broken files give false and a reason, never a crash
bool inspect(const void* data, std::size_t size, Info& info, Fail& fail);

// A text that is stored beside the picture. false = there is none
bool metadata(const void* data, std::size_t size, const char* key, std::string& value);

struct Request
{
    int format = Rgba;
    int container = GameMaker;
    int first = 0;      // the largest level that is wanted: 0 = the full size, 1 = half ...
    int count = 1;      // levels; 0 = all that follow
    int layer = 0;
    bool noDeblock = false;
};

struct Layout
{
    int width = 0, height = 0;             // of the picture
    int paddedWidth = 0, paddedHeight = 0; // of the texture: whole blocks
    int levels = 1, blockWidth = 1, blockHeight = 1, blockBytes = 4;
    std::size_t header = 0, bytes = 0;     // of everything, with the header
};

bool layout(const Info& info, const Request& request, Layout& out, Fail& fail);

// `capacity` must be at least Layout::bytes
bool transcode(const void* data, std::size_t size, const Request& request, void* out, std::size_t capacity, Fail& fail);

} // namespace gmbasis
