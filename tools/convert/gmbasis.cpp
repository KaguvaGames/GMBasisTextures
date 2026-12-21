// gmbasis: packs PNG files, or the sprites of a GameMaker project, into .ktx2 texture pages for GMBasisTextures.
// Uses the encoder of Basis Universal (Apache-2.0, Binomial LLC). Run it without arguments for its help.
#include "basisu_comp.h"
#include "basisu_enc.h"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

namespace fs = std::filesystem;
using basisu::color_rgba;
using basisu::image;

#define GMBASIS_VERSION "1.0.0"

namespace
{

[[noreturn]] void stop(const std::string& what) { throw std::runtime_error(what); }

std::string text(const fs::path& p)
{
    const auto s = p.u8string();
    return std::string(s.begin(), s.end());
}
fs::path pathOf(const std::string& s) { return fs::u8path(s); }

std::vector<unsigned char> readFile(const fs::path& p)
{
    std::ifstream f(p, std::ios::binary);
    if (!f)
        stop("can't open " + text(p));
    return std::vector<unsigned char>((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
}

image readPng(const fs::path& p)
{
    const auto data = readFile(p);
    image out;
    if (data.empty() || !basisu::load_png(data.data(), data.size(), out) || out.get_width() == 0)
        stop("can't read this PNG: " + text(p));
    return out;
}

// ---------------------------------------------------------------------------------------------------------------------
// JSON, with the commas that GameMaker leaves at the end of lists
// ---------------------------------------------------------------------------------------------------------------------
struct Json
{
    enum Kind { Null, Bool, Number, String, List, Object } kind = Null;
    bool yes = false;
    double number = 0;
    std::string string;
    std::vector<Json> list;
    std::vector<std::pair<std::string, Json>> object;

    const Json& operator[](const char* key) const
    {
        static const Json none;
        for (const auto& [k, v] : object)
            if (k == key)
                return v;
        return none;
    }
    double num(double otherwise) const { return kind == Number ? number : otherwise; }
};

class JsonReader
{
public:
    explicit JsonReader(std::string s) : s_(std::move(s)) {}
    Json read()
    {
        if (s_.compare(0, 3, "\xEF\xBB\xBF") == 0)
            at_ = 3;
        return value(0);
    }

private:
    std::string s_;
    std::size_t at_ = 0;

    char next()
    {
        while (at_ < s_.size() && std::isspace(static_cast<unsigned char>(s_[at_])))
            at_++;
        if (at_ >= s_.size())
            stop("the JSON ends too early");
        return s_[at_];
    }
    std::string quoted()
    {
        std::string out;
        for (at_++; at_ < s_.size() && s_[at_] != '"'; at_++)
        {
            if (s_[at_] != '\\')
            {
                out += s_[at_];
                continue;
            }
            if (++at_ >= s_.size())
                break;
            const char c = s_[at_];
            if (c == 'u')
            {
                const unsigned long v = std::strtoul(s_.substr(at_ + 1, 4).c_str(), nullptr, 16);
                at_ += 4;
                if (v < 0x80)
                    out += static_cast<char>(v);
                else if (v < 0x800)
                {
                    out += static_cast<char>(0xC0 | (v >> 6));
                    out += static_cast<char>(0x80 | (v & 63));
                }
                else
                {
                    out += static_cast<char>(0xE0 | (v >> 12));
                    out += static_cast<char>(0x80 | ((v >> 6) & 63));
                    out += static_cast<char>(0x80 | (v & 63));
                }
            }
            else
                out += c == 'n' ? '\n' : c == 't' ? '\t' : c == 'r' ? '\r' : c;
        }
        at_++;
        return out;
    }
    Json value(int depth)
    {
        if (depth > 200)
            stop("the JSON is too deep");
        Json v;
        const char c = next();
        if (c == '{' || c == '[')
        {
            v.kind = c == '{' ? Json::Object : Json::List;
            for (at_++;;)
            {
                const char d = next();
                if (d == ',')
                {
                    at_++;
                    continue;
                }
                if (d == '}' || d == ']')
                {
                    at_++;
                    return v;
                }
                if (v.kind == Json::List)
                {
                    v.list.push_back(value(depth + 1));
                    continue;
                }
                if (d != '"')
                    stop("the JSON has a name without quotes");
                std::string key = quoted();
                if (next() != ':')
                    stop("the JSON has a name without a value");
                at_++;
                v.object.emplace_back(std::move(key), value(depth + 1));
            }
        }
        if (c == '"')
        {
            v.kind = Json::String;
            v.string = quoted();
            return v;
        }
        const std::size_t begin = at_;
        while (at_ < s_.size() && (std::isalnum(static_cast<unsigned char>(s_[at_])) || std::strchr("+-.", s_[at_])))
            at_++;
        const std::string word = s_.substr(begin, at_ - begin);
        if (word.empty())
            stop("the JSON is damaged");
        if (word == "true" || word == "false")
        {
            v.kind = Json::Bool;
            v.yes = word == "true";
        }
        else if (word != "null")
        {
            v.kind = Json::Number;
            v.number = std::strtod(word.c_str(), nullptr);
        }
        return v;
    }
};

std::string quote(const std::string& s)
{
    std::string out = "\"";
    for (const char c : s)
    {
        if (c == '"' || c == '\\')
            out += '\\';
        if (static_cast<unsigned char>(c) >= 32)
            out += c;
    }
    return out + "\"";
}

std::string plain(double v)
{
    char b[40];
    std::snprintf(b, sizeof(b), "%.6g", v);
    return b;
}

// ---------------------------------------------------------------------------------------------------------------------
// Sprites
// ---------------------------------------------------------------------------------------------------------------------
struct Options
{
    std::vector<std::string> inputs, groups;
    std::string out;
    basist::basis_tex_format format = basist::basis_tex_format::cETC1S;
    int quality = -1, effort = -1, maxSize = 2048, border = 2;
    double originX = 0, originY = 0, speed = 30;
    bool originCentre = false, mipmaps = false, pot = false, trim = true, png = false, linear = false, quiet = false;
};

struct Frame
{
    image pixels;                 // what is left after cutting empty edges off
    int cutX = 0, cutY = 0;       // what was cut off left and above
    int x = 0, y = 0, page = -1;  // where it went
    int same = -1;                // the frame (of the whole job) with the same pixels
};

struct Sprite
{
    std::string name;
    int width = 0, height = 0;
    double originX = 0, originY = 0, speed = 30;
    int speedType = 0; // 0 = frames per second, 1 = frames per game frame
    int box[4] = {0, 0, 0, 0}, kind = 1; // left, top, right, bottom; the numbers of bboxkind_*
    int nine[9] = {0, 0, 0, 0, 0, 0, 0, 0, 0}; // left, top, right, bottom, five tile modes
    bool nineSlice = false;
    std::vector<Frame> frames;
};

void addFrame(Sprite& s, const image& all, int x0, const Options& o)
{
    int left = s.width, top = s.height, right = -1, bottom = -1;
    if (o.trim && !s.nineSlice)
    {
        for (int y = 0; y < s.height; y++)
            for (int x = 0; x < s.width; x++)
                if (all(x0 + x, y).a != 0)
                {
                    left = std::min(left, x);
                    right = std::max(right, x);
                    top = std::min(top, y);
                    bottom = y;
                }
        if (right < 0) // nothing to see: GameMaker still needs one pixel
            left = top = right = bottom = 0;
    }
    else
    {
        left = top = 0;
        right = s.width - 1;
        bottom = s.height - 1;
    }
    Frame f;
    f.cutX = left;
    f.cutY = top;
    f.pixels.resize(right - left + 1, bottom - top + 1);
    for (int y = top; y <= bottom; y++)
        for (int x = left; x <= right; x++)
            f.pixels(x - left, y - top) = all(x0 + x, y);
    s.frames.push_back(std::move(f));
}

void boxOfAll(Sprite& s)
{
    int b[4] = {s.width, s.height, -1, -1};
    for (const Frame& f : s.frames)
        for (int y = 0; y < static_cast<int>(f.pixels.get_height()); y++)
            for (int x = 0; x < static_cast<int>(f.pixels.get_width()); x++)
                if (f.pixels(x, y).a != 0)
                {
                    b[0] = std::min(b[0], f.cutX + x);
                    b[1] = std::min(b[1], f.cutY + y);
                    b[2] = std::max(b[2], f.cutX + x);
                    b[3] = std::max(b[3], f.cutY + y);
                }
    if (b[2] < 0)
        b[0] = b[1] = b[2] = b[3] = 0;
    std::copy(b, b + 4, s.box);
}

// name.png, or name_strip8.png: 8 frames side by side, as in GameMaker
Sprite fromPng(const fs::path& p, const Options& o)
{
    Sprite s;
    s.name = text(p.stem());
    int count = 1;
    const std::size_t at = s.name.rfind("_strip");
    if (at != std::string::npos && at + 6 < s.name.size() && std::all_of(s.name.begin() + static_cast<std::ptrdiff_t>(at) + 6, s.name.end(), [](unsigned char c) { return std::isdigit(c); }))
    {
        count = std::atoi(s.name.c_str() + at + 6);
        s.name.resize(at);
    }
    const image all = readPng(p);
    if (count < 1 || all.get_width() % static_cast<unsigned>(count) != 0)
        stop(text(p) + ": its width can't be divided by the number after _strip");
    s.width = static_cast<int>(all.get_width()) / count;
    s.height = static_cast<int>(all.get_height());
    s.originX = o.originCentre ? s.width / 2 : o.originX;
    s.originY = o.originCentre ? s.height / 2 : o.originY;
    s.speed = o.speed;
    for (int i = 0; i < count; i++)
        addFrame(s, all, i * s.width, o);
    boxOfAll(s);
    return s;
}

// A sprite's folder of a GameMaker project. false = it isn't one, or it is in another texture group
bool fromProject(const fs::path& folder, const Options& o, Sprite& s)
{
    const fs::path yy = folder / (text(folder.filename()) + ".yy");
    if (!fs::exists(yy))
        return false;
    const auto bytes = readFile(yy);
    const Json j = JsonReader(std::string(bytes.begin(), bytes.end())).read();
    if (j["resourceType"].string != "GMSprite")
        return false;
    if (!o.groups.empty() && std::find(o.groups.begin(), o.groups.end(), j["textureGroupId"]["name"].string) == o.groups.end())
        return false;
    if (j["type"].num(0) != 0)
    {
        std::fprintf(stderr, "left out: %s is a vector or skeleton sprite\n", text(folder.filename()).c_str());
        return false;
    }
    s.name = j["name"].string.empty() ? text(folder.filename()) : j["name"].string;
    s.width = static_cast<int>(j["width"].num(0));
    s.height = static_cast<int>(j["height"].num(0));
    const Json& q = j["sequence"];
    s.originX = q["xorigin"].num(0);
    s.originY = q["yorigin"].num(0);
    s.speed = q["playbackSpeed"].num(30);
    s.speedType = static_cast<int>(q["playbackSpeedType"].num(0));
    s.box[0] = static_cast<int>(j["bbox_left"].num(0));
    s.box[1] = static_cast<int>(j["bbox_top"].num(0));
    s.box[2] = static_cast<int>(j["bbox_right"].num(s.width - 1));
    s.box[3] = static_cast<int>(j["bbox_bottom"].num(s.height - 1));
    s.kind = static_cast<int>(j["collisionKind"].num(1));
    const Json& n = j["nineSlice"];
    if (n["enabled"].yes)
    {
        s.nineSlice = true;
        const char* sides[] = {"left", "top", "right", "bottom"};
        for (int i = 0; i < 4; i++)
            s.nine[i] = static_cast<int>(n[sides[i]].num(0));
        for (std::size_t i = 0; i < 5 && i < n["tileMode"].list.size(); i++)
            s.nine[4 + i] = static_cast<int>(n["tileMode"].list[i].num(0));
    }
    // The order of the frames is the one of the sequence's keys. Older files only have the list
    std::vector<std::pair<double, std::string>> order;
    for (const Json& track : q["tracks"].list)
    {
        if (track["name"].string != "frames")
            continue;
        for (const Json& key : track["keyframes"]["Keyframes"].list)
            order.emplace_back(key["Key"].num(0), key["Channels"]["0"]["Id"]["name"].string);
        break;
    }
    std::stable_sort(order.begin(), order.end(), [](const auto& a, const auto& b) { return a.first < b.first; });
    if (order.empty())
        for (const Json& f : j["frames"].list)
            order.emplace_back(0, f["name"].string);
    for (const auto& [key, name] : order)
    {
        const image all = readPng(folder / (name + ".png"));
        if (static_cast<int>(all.get_width()) != s.width || static_cast<int>(all.get_height()) != s.height)
            stop(s.name + ": a frame has another size than the sprite");
        addFrame(s, all, 0, o);
    }
    return !s.frames.empty();
}

void collect(const fs::path& p, const Options& o, std::vector<Sprite>& out)
{
    if (!fs::exists(p))
        stop("not found: " + text(p));
    if (!fs::is_directory(p))
    {
        if (p.extension() == ".yyp")
            collect(p.parent_path() / "sprites", o, out);
        else
            out.push_back(fromPng(p, o));
        return;
    }
    Sprite one;
    if (fs::exists(p / (text(p.filename()) + ".yy")))
    {
        if (fromProject(p, o, one))
            out.push_back(std::move(one));
        return;
    }
    if (fs::exists(p / "sprites"))
    {
        collect(p / "sprites", o, out);
        return;
    }
    std::vector<fs::path> all;
    for (const auto& e : fs::directory_iterator(p))
        all.push_back(e.path());
    std::sort(all.begin(), all.end());
    for (const fs::path& e : all)
    {
        std::string end = text(e.extension());
        std::transform(end.begin(), end.end(), end.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
        if (fs::is_directory(e))
            collect(e, o, out);
        else if (end == ".png")
            out.push_back(fromPng(e, o));
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Packing: free rectangles, the best short side first
// ---------------------------------------------------------------------------------------------------------------------
struct Rect
{
    int x, y, w, h;
};

bool place(std::vector<Rect>& room, int w, int h, Rect& at)
{
    long best = -1;
    for (const Rect& r : room)
    {
        if (r.w < w || r.h < h)
            continue;
        const long score = static_cast<long>(std::min(r.w - w, r.h - h)) * 100000 + std::max(r.w - w, r.h - h);
        if (best < 0 || score < best)
        {
            best = score;
            at = {r.x, r.y, w, h};
        }
    }
    if (best < 0)
        return false;
    std::vector<Rect> left;
    for (const Rect& r : room)
    {
        if (at.x >= r.x + r.w || at.x + w <= r.x || at.y >= r.y + r.h || at.y + h <= r.y)
        {
            left.push_back(r);
            continue;
        }
        if (at.x > r.x)
            left.push_back({r.x, r.y, at.x - r.x, r.h});
        if (at.x + w < r.x + r.w)
            left.push_back({at.x + w, r.y, r.x + r.w - at.x - w, r.h});
        if (at.y > r.y)
            left.push_back({r.x, r.y, r.w, at.y - r.y});
        if (at.y + h < r.y + r.h)
            left.push_back({r.x, at.y + h, r.w, r.y + r.h - at.y - h});
    }
    room.clear();
    for (std::size_t i = 0; i < left.size(); i++)
    {
        bool inside = false;
        for (std::size_t j = 0; j < left.size() && !inside; j++)
        {
            const Rect &a = left[i], &b = left[j];
            inside = i != j && a.x >= b.x && a.y >= b.y && a.x + a.w <= b.x + b.w && a.y + a.h <= b.y + b.h && !(j > i && a.x == b.x && a.y == b.y && a.w == b.w && a.h == b.h);
        }
        if (!inside)
            room.push_back(left[i]);
    }
    return true;
}

int up(int v, int unit) { return (v + unit - 1) / unit * unit; }

struct Page
{
    int width = 0, height = 0;
    std::vector<std::size_t> frames;
};

// Places as many of `todo` (largest first) as fit on one page of w x h
std::vector<std::size_t> fill(const std::vector<Frame*>& all, const std::vector<std::size_t>& todo, int w, int h, int border, std::vector<Rect>& where)
{
    std::vector<Rect> room = {{0, 0, w, h}};
    std::vector<std::size_t> done;
    where.clear();
    for (const std::size_t i : todo)
    {
        Rect at{};
        // whole blocks of 4 pixels: no two pictures share one, so their colours don't mix
        if (place(room, up(static_cast<int>(all[i]->pixels.get_width()) + 2 * border, 4), up(static_cast<int>(all[i]->pixels.get_height()) + 2 * border, 4), at))
        {
            done.push_back(i);
            where.push_back(at);
        }
    }
    return done;
}

std::vector<Page> pack(const std::vector<Frame*>& all, const Options& o)
{
    std::vector<std::size_t> todo;
    for (std::size_t i = 0; i < all.size(); i++)
        if (all[i]->same < 0)
            todo.push_back(i);
    // One picture alone fills its page to the edge: that is what repeating textures and backgrounds need
    int border = o.border;
    if (todo.size() == 1)
        border = 0;
    const auto cost = [&](std::size_t i) { return std::max(all[i]->pixels.get_width(), all[i]->pixels.get_height()); };
    std::stable_sort(todo.begin(), todo.end(), [&](std::size_t a, std::size_t b) { return cost(a) > cost(b); });
    std::vector<Page> pages;
    while (!todo.empty())
    {
        double area = 0;
        int widest = 0, highest = 0;
        for (const std::size_t i : todo)
        {
            const int w = up(static_cast<int>(all[i]->pixels.get_width()) + 2 * border, 4), h = up(static_cast<int>(all[i]->pixels.get_height()) + 2 * border, 4);
            area += static_cast<double>(w) * h;
            widest = std::max(widest, w);
            highest = std::max(highest, h);
        }
        if (widest > o.maxSize || highest > o.maxSize)
            stop("a picture of " + std::to_string(widest) + " x " + std::to_string(highest) + " is larger than a page (--max-size)");
        std::vector<int> sizes;
        const bool pot = o.pot || o.mipmaps;
        if (todo.size() == 1 && !pot)
            sizes = {widest, highest};
        else if (pot)
            for (int s = 4; s <= o.maxSize; s *= 2)
                sizes.push_back(s);
        else
            for (int s = 64; s <= o.maxSize; s += s < 512 ? 32 : s < 1024 ? 64 : 128)
                sizes.push_back(s);
        std::vector<std::pair<double, Rect>> tries;
        for (const int w : sizes)
            for (const int h : sizes)
                if (w >= widest && h >= highest && static_cast<double>(w) * h >= area)
                    tries.push_back({static_cast<double>(w) * h * (1 + 0.02 * std::abs(w - h) / std::max(w, h)), {0, 0, w, h}});
        std::sort(tries.begin(), tries.end(), [](const auto& a, const auto& b) { return a.first < b.first; });
        Page page;
        std::vector<Rect> where;
        std::vector<std::size_t> done;
        for (const auto& [score, size] : tries)
        {
            done = fill(all, todo, size.w, size.h, border, where);
            page.width = size.w;
            page.height = size.h;
            if (done.size() == todo.size())
                break;
        }
        if (done.size() != todo.size()) // more than one page: this one as full as it gets
        {
            page.width = page.height = pot ? sizes.back() : up(o.maxSize - 3, 4);
            done = fill(all, todo, page.width, page.height, border, where);
        }
        if (done.empty())
            stop("a picture does not fit on a page (--max-size)");
        for (std::size_t i = 0; i < done.size(); i++)
        {
            Frame& f = *all[done[i]];
            f.x = where[i].x + border;
            f.y = where[i].y + border;
            f.page = static_cast<int>(pages.size());
        }
        page.frames = done;
        todo.erase(std::remove_if(todo.begin(), todo.end(), [&](std::size_t i) { return all[i]->page >= 0; }), todo.end());
        pages.push_back(std::move(page));
    }
    for (Frame* f : all)
        if (f->same >= 0)
        {
            const Frame& g = *all[static_cast<std::size_t>(f->same)];
            f->x = g.x;
            f->y = g.y;
            f->page = g.page;
        }
    return pages;
}

// Gives invisible pixels the colours of what is near: no dark edges when a card filters, and smaller files
void fillInvisible(image& img)
{
    struct Level
    {
        int w, h;
        std::vector<float> v; // r g b weight
    };
    std::vector<Level> levels;
    Level l{static_cast<int>(img.get_width()), static_cast<int>(img.get_height()), {}};
    l.v.resize(static_cast<std::size_t>(l.w) * static_cast<std::size_t>(l.h) * 4);
    for (int y = 0; y < l.h; y++)
        for (int x = 0; x < l.w; x++)
        {
            const color_rgba& c = img(x, y);
            float* p = &l.v[(static_cast<std::size_t>(y) * static_cast<std::size_t>(l.w) + static_cast<std::size_t>(x)) * 4];
            const float a = c.a / 255.0f;
            p[0] = c.r * a;
            p[1] = c.g * a;
            p[2] = c.b * a;
            p[3] = a;
        }
    levels.push_back(std::move(l));
    while (levels.back().w > 1 || levels.back().h > 1)
    {
        const Level& a = levels.back();
        Level b{std::max(1, (a.w + 1) / 2), std::max(1, (a.h + 1) / 2), {}};
        b.v.assign(static_cast<std::size_t>(b.w) * static_cast<std::size_t>(b.h) * 4, 0.0f);
        for (int y = 0; y < a.h; y++)
            for (int x = 0; x < a.w; x++)
                for (std::size_t k = 0; k < 4; k++)
                    b.v[(static_cast<std::size_t>(y / 2) * static_cast<std::size_t>(b.w) + static_cast<std::size_t>(x / 2)) * 4 + k] += a.v[(static_cast<std::size_t>(y) * static_cast<std::size_t>(a.w) + static_cast<std::size_t>(x)) * 4 + k];
        levels.push_back(std::move(b));
    }
    for (std::size_t i = levels.size() - 1; i-- > 0;)
    {
        Level& a = levels[i];
        const Level& b = levels[i + 1];
        for (int y = 0; y < a.h; y++)
            for (int x = 0; x < a.w; x++)
            {
                float* p = &a.v[(static_cast<std::size_t>(y) * static_cast<std::size_t>(a.w) + static_cast<std::size_t>(x)) * 4];
                if (p[3] <= 0)
                    std::copy_n(&b.v[(static_cast<std::size_t>(y / 2) * static_cast<std::size_t>(b.w) + static_cast<std::size_t>(x / 2)) * 4], 4, p);
            }
    }
    const Level& a = levels[0];
    for (int y = 0; y < a.h; y++)
        for (int x = 0; x < a.w; x++)
        {
            color_rgba& c = img(x, y);
            const float* p = &a.v[(static_cast<std::size_t>(y) * static_cast<std::size_t>(a.w) + static_cast<std::size_t>(x)) * 4];
            if (c.a == 0 && p[3] > 0)
                c.set(basisu::clamp(static_cast<int>(p[0] / p[3] + 0.5f), 0, 255), basisu::clamp(static_cast<int>(p[1] / p[3] + 0.5f), 0, 255), basisu::clamp(static_cast<int>(p[2] / p[3] + 0.5f), 0, 255), 0);
        }
}

image draw(const Page& page, const std::vector<Frame*>& all, int border)
{
    image out(static_cast<unsigned>(page.width), static_cast<unsigned>(page.height));
    out.set_all(color_rgba(0, 0, 0, 0));
    if (page.frames.size() == 1)
        border = 4; // fills up to a whole block
    for (const std::size_t i : page.frames)
    {
        const Frame& f = *all[i];
        const int w = static_cast<int>(f.pixels.get_width()), h = static_cast<int>(f.pixels.get_height());
        // the border repeats the edge
        for (int y = -border; y < h + border; y++)
            for (int x = -border; x < w + border; x++)
                if (f.x + x >= 0 && f.y + y >= 0 && f.x + x < page.width && f.y + y < page.height)
                    out(f.x + x, f.y + y) = f.pixels(std::clamp(x, 0, w - 1), std::clamp(y, 0, h - 1));
    }
    fillInvisible(out);
    return out;
}

std::string layoutOf(const std::vector<Sprite>& sprites, int page, int pages)
{
    std::string out = "{\"v\":1,\"page\":" + std::to_string(page) + ",\"pages\":" + std::to_string(pages) + ",\"sprites\":[";
    bool first = true;
    for (const Sprite& s : sprites)
    {
        if (s.frames[0].page != page)
            continue;
        out += first ? "" : ",";
        first = false;
        out += "[" + quote(s.name) + "," + std::to_string(s.width) + "," + std::to_string(s.height) + "," + plain(s.originX) + "," + plain(s.originY) + "," + plain(s.speed) + "," + std::to_string(s.speedType) + ",[";
        for (int i = 0; i < 4; i++)
            out += (i ? "," : "") + std::to_string(s.box[i]);
        out += "]," + std::to_string(s.kind) + ",[";
        for (int i = 0; s.nineSlice && i < 9; i++)
            out += (i ? "," : "") + std::to_string(s.nine[i]);
        out += "],[";
        for (std::size_t i = 0; i < s.frames.size(); i++)
        {
            const Frame& f = s.frames[i];
            out += (i ? "," : "") + std::to_string(f.x) + "," + std::to_string(f.y) + "," + std::to_string(f.pixels.get_width()) + "," + std::to_string(f.pixels.get_height()) + "," + std::to_string(f.cutX) + "," + std::to_string(f.cutY);
        }
        out += "]]";
    }
    return out + "]}";
}

// A sprite's frames must be on one page: GameMaker allows it, but one file is one texture here
void keepTogether(std::vector<Sprite>& sprites, std::vector<Page>& pages)
{
    if (pages.size() < 2)
        return;
    for (const Sprite& s : sprites)
        for (const Frame& f : s.frames)
            if (f.page != s.frames[0].page)
                stop("the frames of " + s.name + " don't fit on one page together: use a larger --max-size, or fewer sprites per file");
}

void encode(const image& picture, const std::string& layout, const fs::path& out, const Options& o, basisu::job_pool& pool)
{
    auto params = std::make_unique<basisu::basis_compressor_params>();
    params->set_format_mode_and_quality_effort(o.format, o.quality, o.effort, true);
    params->m_source_images.push_back(picture);
    params->m_status_output = false;
    params->m_create_ktx2_file = true;
    params->m_ktx2_uastc_supercompression = basist::KTX2_SS_ZSTANDARD;
    params->m_ktx2_zstd_supercompression_level = 19;
    params->set_srgb_options(!o.linear);
    params->m_mip_gen = o.mipmaps;
    params->m_pJob_pool = &pool;
    params->m_multithreading = true;
    basist::add_key_value(params->m_key_values, "GMBasisTextures", layout);
    auto comp = std::make_unique<basisu::basis_compressor>();
    if (!comp->init(*params))
        stop("the encoder did not start");
    const auto result = comp->process();
    if (result != basisu::basis_compressor::cECSuccess)
        stop("the encoder failed (" + std::to_string(static_cast<int>(result)) + ")");
    const auto& data = comp->get_output_ktx2_file();
    std::ofstream f(out, std::ios::binary);
    f.write(reinterpret_cast<const char*>(data.data()), static_cast<std::streamsize>(data.size()));
    if (!f.good())
        stop("can't write " + text(out));
    if (!o.quiet)
        std::printf("%s: %u x %u, %.1f KB\n", text(out).c_str(), picture.get_width(), picture.get_height(), static_cast<double>(data.size()) / 1024);
}

// ---------------------------------------------------------------------------------------------------------------------
// The commands
// ---------------------------------------------------------------------------------------------------------------------
int convert(const Options& o)
{
    std::vector<Sprite> sprites;
    for (const std::string& in : o.inputs)
        collect(pathOf(in), o, sprites);
    if (sprites.empty())
        stop("no pictures found");
    std::map<std::string, int> names;
    for (const Sprite& s : sprites)
        if (++names[s.name] == 2)
            stop("two sprites have the name " + s.name);
    std::vector<Frame*> all;
    for (Sprite& s : sprites)
        for (Frame& f : s.frames)
            all.push_back(&f);
    // The same picture twice is stored once
    std::map<std::string, int> seen;
    for (std::size_t i = 0; i < all.size(); i++)
    {
        const image& p = all[i]->pixels;
        std::string key = std::to_string(p.get_width()) + "x" + std::to_string(p.get_height()) + ":";
        key.append(reinterpret_cast<const char*>(p.get_ptr()), static_cast<std::size_t>(p.get_total_pixels()) * 4);
        const auto [it, fresh] = seen.emplace(std::move(key), static_cast<int>(i));
        if (!fresh)
            all[i]->same = it->second;
    }
    std::vector<Page> pages = pack(all, o);
    keepTogether(sprites, pages);
    fs::path out = o.out.empty() ? pathOf(o.inputs[0]).replace_extension(".ktx2") : pathOf(o.out);
    if (out.filename() == ".ktx2" || out.filename().empty())
        stop("give a file name with -o");
    basisu::basisu_encoder_init();
    basisu::job_pool pool(std::max(1u, std::thread::hardware_concurrency()));
    for (std::size_t i = 0; i < pages.size(); i++)
    {
        const image picture = draw(pages[i], all, o.border);
        fs::path file = out;
        if (pages.size() > 1)
            file.replace_filename(pathOf(text(out.stem()) + "_" + std::to_string(i) + text(out.extension())));
        if (o.png)
        {
            fs::path png = file;
            png.replace_extension(".page.png");
            if (!basisu::save_png(text(png), picture))
                stop("can't write " + text(png));
        }
        encode(picture, layoutOf(sprites, static_cast<int>(i), static_cast<int>(pages.size())), file, o, pool);
    }
    if (!o.quiet)
        std::printf("%zu sprites, %zu frames, %zu page%s\n", sprites.size(), all.size(), pages.size(), pages.size() == 1 ? "" : "s");
    return 0;
}

int unpack(const std::string& in, const std::string& out)
{
    const auto data = readFile(pathOf(in));
    basisu::basisu_encoder_init();
    basist::ktx2_transcoder k;
    if (!k.init(data.data(), static_cast<unsigned>(data.size())) || !k.start_transcoding())
        stop("this is not a KTX2 file with Basis Universal data: " + in);
    const basisu::uint8_vec* layout = k.find_key("GMBasisTextures");
    std::printf("%s: %u x %u, %u level%s, %s%s\n", in.c_str(), k.get_width(), k.get_height(), k.get_levels(), k.get_levels() == 1 ? "" : "s", basist::basis_get_tex_format_name(k.get_basis_tex_format()), k.get_has_alpha() ? ", with alpha" : "");
    if (layout && layout->size() > 1)
        std::printf("%s\n", reinterpret_cast<const char*>(layout->data()));
    if (out.empty())
        return 0;
    image picture(k.get_width(), k.get_height());
    if (!k.transcode_image_level(0, 0, 0, picture.get_ptr(), picture.get_total_pixels(), basist::transcoder_texture_format::cTFRGBA32, 0))
        stop("the file is damaged");
    if (!basisu::save_png(out, picture))
        stop("can't write " + out);
    return 0;
}

const char* kHelp =
    "gmbasis " GMBASIS_VERSION ": pictures for GMBasisTextures, a GameMaker extension by Kaguva Games\n"
    "\n"
    "  gmbasis [options] <pictures> -o page.ktx2     packs pictures into one texture page\n"
    "  gmbasis info page.ktx2                        shows what is inside\n"
    "  gmbasis unpack page.ktx2 page.png             makes a PNG again, to look at the quality\n"
    "\n"
    "<pictures>: PNG files (name_strip8.png has 8 frames), folders with PNG files, a GameMaker project (.yyp) or single\n"
    "sprite folders of one. From a project come the origin, speed, collision box and nine slice too.\n"
    "If they don't fit on one page, the files are named page_0.ktx2, page_1.ktx2 ...\n"
    "\n"
    "  --group NAME       of a project: only the sprites of this texture group (more than once: several)\n"
    "  --format F         etc1s (default: small), uastc (good quality, larger),\n"
    "                     xuastc4 ... xuastc12, xubc7, astc4 ... astc12 (not for HTML5)\n"
    "  --quality 1-100    default 75. Higher looks better and is larger\n"
    "  --effort 0-10      default 4. Higher takes longer\n"
    "  --mipmaps          for textures in 3D and pictures drawn much smaller. Makes the page's sides powers of two\n"
    "  --linear           the pictures are not colours but data, such as normal maps\n"
    "  --max-size N       largest side of a page, default 2048\n"
    "  --pot              sides that are powers of two (for repeating textures on HTML5)\n"
    "  --border N         pixels around each picture, default 2\n"
    "  --no-trim          keep empty edges\n"
    "  --origin X,Y       of PNG files, or --origin centre. Default 0,0\n"
    "  --speed N          of PNG files: frames per second, default 30\n"
    "  --png              writes the page as a PNG too, before it is compressed\n"
    "  --quiet\n";

basist::basis_tex_format formatOf(const std::string& s)
{
    using F = basist::basis_tex_format;
    static const std::map<std::string, F> all = {
        {"etc1s", F::cETC1S}, {"uastc", F::cUASTC_LDR_4x4}, {"xubc7", F::cXUBC7},
        {"xuastc4", F::cXUASTC_LDR_4x4}, {"xuastc5", F::cXUASTC_LDR_5x5}, {"xuastc6", F::cXUASTC_LDR_6x6}, {"xuastc8", F::cXUASTC_LDR_8x8}, {"xuastc10", F::cXUASTC_LDR_10x10}, {"xuastc12", F::cXUASTC_LDR_12x12},
        {"astc4", F::cASTC_LDR_4x4}, {"astc5", F::cASTC_LDR_5x5}, {"astc6", F::cASTC_LDR_6x6}, {"astc8", F::cASTC_LDR_8x8}, {"astc10", F::cASTC_LDR_10x10}, {"astc12", F::cASTC_LDR_12x12}};
    const auto it = all.find(s);
    if (it == all.end())
        stop("no such format: " + s);
    return it->second;
}

int numberOf(const std::string& name, const std::string& s, int least, int most)
{
    char* end = nullptr;
    const long v = std::strtol(s.c_str(), &end, 10);
    if (s.empty() || *end != 0 || v < least || v > most)
        stop(name + " must be a number from " + std::to_string(least) + " to " + std::to_string(most));
    return static_cast<int>(v);
}

int run(std::vector<std::string> args)
{
    if (args.empty() || args[0] == "--help" || args[0] == "-h")
    {
        std::fputs(kHelp, stdout);
        return args.empty() ? 1 : 0;
    }
    if ((args[0] == "info" && args.size() == 2) || (args[0] == "unpack" && args.size() == 3))
        return unpack(args[1], args.size() == 3 ? args[2] : "");
    Options o;
    o.quality = 75;
    o.effort = 4;
    for (std::size_t i = 0; i < args.size(); i++)
    {
        const std::string a = args[i];
        const auto value = [&]() -> const std::string& {
            if (++i >= args.size())
                stop(a + " needs a value");
            return args[i];
        };
        if (a == "-o") o.out = value();
        else if (a == "--group") o.groups.push_back(value());
        else if (a == "--format") o.format = formatOf(value());
        else if (a == "--quality") o.quality = numberOf(a, value(), 1, 100);
        else if (a == "--effort") o.effort = numberOf(a, value(), 0, 10);
        else if (a == "--max-size") o.maxSize = numberOf(a, value(), 64, 16384);
        else if (a == "--border") o.border = numberOf(a, value(), 0, 32);
        else if (a == "--speed") o.speed = numberOf(a, value(), 0, 1000);
        else if (a == "--mipmaps") o.mipmaps = true;
        else if (a == "--linear") o.linear = true;
        else if (a == "--pot") o.pot = true;
        else if (a == "--no-trim") o.trim = false;
        else if (a == "--png") o.png = true;
        else if (a == "--quiet") o.quiet = true;
        else if (a == "--origin")
        {
            const std::string v = value();
            if (v == "centre" || v == "center")
                o.originCentre = true;
            else if (std::sscanf(v.c_str(), "%lf,%lf", &o.originX, &o.originY) != 2)
                stop("--origin needs X,Y or centre");
        }
        else if (a.size() > 1 && a[0] == '-') stop("no such option: " + a);
        else o.inputs.push_back(a);
    }
    if (o.inputs.empty())
        stop("no pictures given");
    return convert(o);
}

} // namespace

int main(int argc, char** argv)
{
    try
    {
        return run(std::vector<std::string>(argv + 1, argv + argc));
    }
    catch (const std::exception& e)
    {
        std::fprintf(stderr, "gmbasis: %s\n", e.what());
        return 1;
    }
}
