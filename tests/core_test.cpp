// The C++ core with good, cut and damaged files: every result goes into memory of exactly the promised size, so that the
// address sanitizer sees a single byte too much.   core_test <seed> <files...>
#include "basis_core.h"

#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <memory>
#include <random>
#include <vector>

using namespace gmbasis;
static long checks = 0, bad = 0, refused = 0, accepted = 0;
static void ok(bool good, const std::string& what)
{
    checks++;
    if (!good && bad++ < 20) std::printf("FAILED %s\n", what.c_str());
}

// Everything that can be asked of one file. true = at least one format worked
static bool feed(const std::vector<unsigned char>& file, const std::string& name, bool whole)
{
    std::unique_ptr<unsigned char[]> copy(new unsigned char[file.size() + 1]); // its own block: reading past the end shows
    std::copy(file.begin(), file.end(), copy.get());
    std::unique_ptr<unsigned char[]> exact(new unsigned char[file.size() ? file.size() : 1]);
    std::copy(file.begin(), file.end(), exact.get());
    Info info;
    Fail fail;
    std::string text;
    metadata(exact.get(), file.size(), "GMBasisTextures", text);
    if (!inspect(exact.get(), file.size(), info, fail)) { ok(fail.code < 0 && !fail.message.empty(), name + ": no reason given"); return false; }
    bool some = false;
    for (int format = 0; format < FormatCount; format++) for (int container = 0; container < 2; container++) for (int levels = 0; levels < 2; levels++)
    {
        Request r;
        r.format = format; r.container = container; r.count = levels; r.first = levels ? info.levels - 1 : 0; r.layer = info.layers - 1;
        Layout l;
        Fail f;
        if (!layout(info, r, l, f)) { ok(f.code < 0 && !f.message.empty(), name + ": no reason given"); continue; }
        if (l.bytes > 200000000) continue;
        std::unique_ptr<unsigned char[]> out(new unsigned char[l.bytes]);
        const bool good = transcode(exact.get(), file.size(), r, out.get(), l.bytes, f);
        ok(good || (f.code < 0 && !f.message.empty()), name + ": no reason given");
        if (whole) ok(good, name + " format " + std::to_string(format) + ": " + f.message);
        if (good) ok(!transcode(exact.get(), file.size(), r, out.get(), l.bytes - 1, f) && f.code == BufferTooSmall, name + ": too little room");
        some = some || good;
    }
    return some;
}

int main(int argc, char** argv)
{
    std::mt19937 random(static_cast<unsigned>(std::atoi(argv[1])));
    const int rounds = std::getenv("ROUNDS") ? std::atoi(std::getenv("ROUNDS")) : 300;
    for (int a = 2; a < argc; a++)
    {
        std::ifstream in(argv[a], std::ios::binary);
        std::vector<unsigned char> file((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
        const std::string name = argv[a];
        const bool readable = name.find("hdr") == std::string::npos && name.find("cube") == std::string::npos && name.find("old") == std::string::npos;
        ok(feed(file, name, readable) == readable, name + (readable ? " is not read" : " is accepted"));
        for (int i = 0; i < rounds; i++)
        {
            std::vector<unsigned char> b = file;
            if (i % 3 == 0) b.resize(i < 240 ? static_cast<std::size_t>(i) * 2 % file.size() : random() % file.size());
            else
            {
                const std::size_t reach = i % 3 == 1 ? std::min<std::size_t>(file.size(), 420) : file.size();
                for (unsigned k = 0; k <= random() % 4; k++)
                {
                    const std::size_t at = random() % reach;
                    static const unsigned char nasty[] = {0, 1, 0x7F, 0x80, 0xFF};
                    b[at] = random() % 2 ? nasty[random() % 5] : static_cast<unsigned char>(random());
                }
            }
            (feed(b, name + " #" + std::to_string(i), false) ? accepted : refused)++;
        }
    }
    std::printf("%ld checks, %ld bad; damaged files: %ld refused, %ld read\n", checks, bad, refused, accepted);
    return bad ? 1 : 0;
}
