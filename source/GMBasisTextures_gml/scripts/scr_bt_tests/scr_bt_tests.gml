// The self-test. It compares pixels of loaded textures with the project's own sprites, and feeds damaged files. A part is a
// list of steps; between two steps some frames pass, and bt_until waits for something.

#macro BT_CHECKS 200 // fewer checks than this: a part did not run

function bt_start()
{
    global.bt_state = { passed: 0, failed: 0, lines: [], part: "", index: -1, steps: [], at: 0, frames: 0, done: false, before: 0, bad: 0, time: 0, parts: [], shared: {}, wait: undefined, since: 0, seed: 1, web: os_browser != browser_not_a_browser };
    array_push(global.bt_state.parts, ["formats", bt_formats], ["information", bt_info], ["sprites", bt_sprites], ["plain pixels", bt_decode], ["quality", bt_quality]);
    array_push(global.bt_state.parts, ["vertex_submit", bt_vertices], ["smaller levels", bt_levels], ["odd sizes", bt_odd], ["other files", bt_others], ["replaced sprites", bt_replace]);
    array_push(global.bt_state.parts, ["texture flush", bt_flush], ["wrong arguments", bt_wrong], ["wrong order", bt_order], ["cut files", bt_cut], ["damaged files", bt_damaged], ["many at once", bt_many]);
}
/// Frees what a part left open when the page is closed in the middle
function bt_stop()
{
    global.bt_state.done = true;
    basis_free_all();
}
/// Call every frame until global.bt_state.done
function bt_step()
{
    var _t = global.bt_state;
    if (_t.done) return;
    _t.frames++;
    if (_t.wait != undefined)
    {
        var _w = _t.wait;
        if (!_w())
        {
            if (current_time - _t.since < 60000) return;
            bt_ok(false, "this never ended");
        }
        _t.wait = undefined;
        _t.frames = 0;
    }
    if (_t.frames < 2) return;
    _t.frames = 0;
    if (_t.at < array_length(_t.steps))
    {
        var _s = _t.steps[_t.at];
        _t.at++;
        _s();
        return;
    }
    if (_t.index >= 0)
    {
        bt_same($"{array_length(global.__basis.all)} {array_length(global.__basis.busy)}", "0 0", "textures left open");
        bt_log($"{_t.part}: {_t.passed + _t.failed - _t.before} checks, {_t.failed - _t.bad} bad, {(get_timer() - _t.time) div 1000} ms");
    }
    _t.index++;
    if (_t.index >= array_length(_t.parts))
    {
        _t.part = "";
        _t.done = true;
        return;
    }
    _t.part = _t.parts[_t.index][0];
    _t.before = _t.passed + _t.failed;
    _t.bad = _t.failed;
    _t.time = get_timer();
    _t.shared = {};
    _t.at = 0;
    _t.steps = [function() { var _f = global.bt_state.parts[global.bt_state.index][1]; _f(); }];
}
function bt_log(_line)
{
    if (!variable_global_exists("bt_state")) return;
    array_push(global.bt_state.lines, _line);
    show_debug_message("GBT: " + _line);
}
function bt_ok(_good, _what)
{
    if (_good)
    {
        global.bt_state.passed++;
        return true;
    }
    global.bt_state.failed++;
    if (global.bt_state.failed - global.bt_state.bad <= 12) bt_log($"  FAILED {global.bt_state.part}: {_what}   [{basis_last_error()}]");
    return false;
}
function bt_same(_value, _expected, _what) { return bt_ok(_value == _expected, $"{_what}: \"{_value}\", expected \"{_expected}\""); }
/// The last call failed with this BasisError, and says so in words
function bt_error(_expected, _what)
{
    var _code = basis_last_error_code();
    return bt_ok(_code == _expected && basis_last_error() != "", $"{_what}: {_code}, expected {_expected}");
}
/// Another step of this part
function bt_then(_step) { array_push(global.bt_state.steps, _step); }
/// The next step waits until this returns true
function bt_until(_test)
{
    global.bt_state.wait = _test;
    global.bt_state.since = current_time;
}
/// Waits for shared.tex to be ready or to have failed
function bt_until_loaded() { bt_until(function() { return basis_get_status(global.bt_state.shared.tex) != BasisStatus.Loading; }); }
/// Random whole numbers 0 to _n - 1, the same on every platform
function bt_random(_n)
{
    global.bt_state.seed = (global.bt_state.seed * 16807) mod 2147483647;
    return global.bt_state.seed mod _n;
}

// --------------------------------------------------------------------------------------------------------------- comparing

/// The pixels of a sprite's frame, drawn at its origin with a margin around
function bt_pixels(_sprite, _frame, _w, _h, _ox, _oy, _scale = 1)
{
    var _surface = surface_create(_w, _h);
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 0);
    gpu_set_blendenable(false);
    draw_sprite_ext(_sprite, _frame, _ox, _oy, _scale, _scale, 0, c_white, 1);
    gpu_set_blendenable(true);
    surface_reset_target();
    var _b = buffer_create(_w * _h * 4, buffer_fixed, 1);
    buffer_get_surface(_b, _surface, 0);
    surface_free(_surface);
    return _b;
}
/// How alike two pictures are, in decibels: 20 = clearly different, 30 = hard to see, 99 = the same. Deletes both
function bt_psnr(_a, _b, _w, _h, _step = 1)
{
    var _sum = 0, _n = 0, _size = _w * _h * 4;
    for (var _i = 0; _i < _size; _i += 4 * _step)
    {
        // colours count as much as they can be seen
        var _aa = buffer_peek(_a, _i + 3, buffer_u8), _ab = buffer_peek(_b, _i + 3, buffer_u8), _d = _aa - _ab;
        _sum += _d * _d;
        for (var _k = 0; _k < 3; _k++)
        {
            _d = (buffer_peek(_a, _i + _k, buffer_u8) * _aa - buffer_peek(_b, _i + _k, buffer_u8) * _ab) / 255;
            _sum += _d * _d;
        }
        _n += 4;
    }
    buffer_delete(_a);
    buffer_delete(_b);
    return _sum == 0 ? 99 : min(99, 10 * log10(65025 * _n / _sum));
}
function bt_psnr_sprite(_sprite, _own, _frame)
{
    var _w = sprite_get_width(_own) + 8, _h = sprite_get_height(_own) + 8, _ox = sprite_get_xoffset(_own) + 4, _oy = sprite_get_yoffset(_own) + 4;
    return bt_psnr(bt_pixels(_sprite, _frame, _w, _h, _ox, _oy), bt_pixels(_own, _frame, _w, _h, _ox, _oy), _w, _h, _w > 400 ? 7 : 2);
}
/// All sprites of the demo's file against the project's own: the worst one
function bt_game_worst(_tex)
{
    var _worst = 99, _names = ["spr_robot", "spr_coin", "spr_tree", "spr_cloud", "spr_glow", "spr_button"];
    for (var _i = 0; _i < 6; _i++)
    {
        var _own = asset_get_index(_names[_i]), _sprite = basis_get_sprite(_tex, _names[_i]);
        if (!bt_ok(sprite_exists(_sprite), _names[_i])) return 0;
        for (var _j = 0; _j < sprite_get_number(_own); _j += 3) _worst = min(_worst, bt_psnr_sprite(_sprite, _own, _j));
    }
    return _worst;
}

// -------------------------------------------------------------------------------------------------------------------- parts

function bt_formats()
{
    bt_same(basis_get_version(), "1.0.0", "version");
    bt_same($"{basis_format_name(BasisFormat.Rgba)} {basis_format_name(BasisFormat.Bc1)} {basis_format_name(BasisFormat.Bc3)} {basis_format_name(BasisFormat.Bc7)} {basis_format_name(BasisFormat.Etc2)} {basis_format_name(BasisFormat.Astc)} {basis_format_name(9)} {basis_format_name("x")}",
        "RGBA BC1 BC3 BC7 ETC2 ASTC ? ?", "names");
    bt_until(function() { return global.__basis.formats != undefined || global.bt_state.web; });
    bt_then(function()
    {
        var _list = "";
        for (var _f = 0; _f <= BasisFormat.Astc; _f++) if (basis_format_is_supported(_f)) _list += basis_format_name(_f) + " ";
        bt_ok(basis_format_is_supported(BasisFormat.Rgba), "plain pixels always work");
        bt_ok(basis_format_is_supported(basis_best_format()), "the best format works");
        if (os_type == os_windows && !global.bt_state.web)
        {
            var _os = os_get_info();
            bt_log($"graphics card: {_os[? "video_adapter_description"]}");
            ds_map_destroy(_os);
        }
        bt_log($"this device takes {_list}and gets {basis_format_name(basis_best_format())}");
        if (os_type == os_windows && !global.bt_state.web) bt_same(basis_best_format(), BasisFormat.Bc7, "the best format on Windows");
        if (os_type == os_macosx && !global.bt_state.web) bt_same(basis_best_format(), BasisFormat.Bc3, "the best format on a Mac");
    });
}

function bt_info()
{
    bt_fetch(["basis_demo/game.ktx2", "basis_demo/game_uastc.ktx2", "basis_demo/hills.ktx2", "basis_demo/bricks.ktx2", "basis_test/odd.ktx2"], function(_b)
    {
        var _i = basis_get_info(_b[0]);
        if (!bt_ok(_i != undefined, "game.ktx2")) return;
        bt_same($"{_i.levels} {_i.pictures} {_i.source} {_i.block_width} {_i.block_height} {_i.alpha}", $"1 1 {BasisSource.Etc1s} 4 4 {true}", "game.ktx2");
        bt_same(array_length(_i.sprites), 6, "sprites in it");
        bt_ok(array_contains(_i.sprites, "spr_robot"), "the robot is one");
        _i = basis_get_info(_b[1]);
        bt_same($"{_i.source} {_i.alpha}", $"{BasisSource.Uastc} {true}", "game_uastc.ktx2");
        _i = basis_get_info(_b[2]);
        bt_same($"{_i.width} {_i.height} {_i.alpha} {_i.srgb}", $"1280 720 {false} {true}", "hills.ktx2");
        _i = basis_get_info(_b[3]);
        bt_same($"{_i.width} {_i.height} {_i.levels}", "256 256 9", "bricks.ktx2");
        _i = basis_get_info(_b[4]);
        bt_same($"{_i.width} {_i.height}", "30 18", "odd.ktx2");
    });
    if (!global.bt_state.web) bt_then(function()
    {
        bt_same(basis_get_info("basis_demo/hills.ktx2").width, 1280, "from a file name");
        bt_same(basis_get_info("nothing.ktx2"), undefined, "a missing file");
        bt_error(BasisError.FileNotFound, "a missing file");
    });
}
/// Gets files into buffers on every platform, calls _then(buffers), and deletes them
function bt_fetch(_names, _then)
{
    var _s = global.bt_state.shared;
    _s.names = _names;
    _s.buffers = [];
    _s.after = _then;
    _s.left = 0;
    if (global.bt_state.web)
    {
        // buffer_load would stop the browser's page while it waits
        _s.asked = [];
        for (var _i = 0; _i < array_length(_names); _i++) array_push(_s.asked, __basis_web_fetch(_names[_i]));
        bt_until(function()
        {
            var _a = global.bt_state.shared.asked;
            for (var _i = 0; _i < array_length(_a); _i++) if (__basis_web_state(_a[_i]) == 1) return false;
            return true;
        });
    }
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        for (var _i = 0; _i < array_length(_s.names); _i++)
        {
            if (!global.bt_state.web) { array_push(_s.buffers, buffer_load(_s.names[_i])); continue; }
            var _b = buffer_create(max(1, __basis_web_value(_s.asked[_i], "bytes")), buffer_fixed, 1);
            bt_same(__basis_web_copy(_s.asked[_i], buffer_get_address(_b)), 1, _s.names[_i]);
            __basis_web_drop(_s.asked[_i]);
            array_push(_s.buffers, _b);
        }
        var _f = _s.after;
        _f(_s.buffers);
        if (_s.left == 0) for (var _i = 0; _i < array_length(_s.buffers); _i++) buffer_delete(_s.buffers[_i]);
    });
}

function bt_sprites()
{
    var _s = global.bt_state.shared;
    _s.calls = 0;
    _s.good = false;
    _s.tex = basis_load("basis_demo/game.ktx2", function(_tex, _ok) { global.bt_state.shared.calls++; global.bt_state.shared.good = _ok; global.bt_state.shared.same = _tex; });
    bt_same(basis_get_status(_s.tex), BasisStatus.Loading, "loading");
    bt_same(basis_get_sprite(_s.tex), -1, "a sprite too early");
    bt_error(BasisError.NotFinished, "a sprite too early");
    bt_until_loaded();
    bt_then(function()
    {
        var _s = global.bt_state.shared, _tex = _s.tex;
        bt_ok(_s.calls == 1 && _s.good && _s.same == _tex, "the callback");
        if (!bt_ok(basis_is_ready(_tex), $"ready: {basis_get_error(_tex)}")) return;
        bt_same(basis_get_format(_tex), basis_best_format(), "format");
        bt_same(array_length(basis_get_sprites(_tex)), 6, "sprites");
        var _names = ["spr_robot", "spr_coin", "spr_tree", "spr_cloud", "spr_glow", "spr_button"];
        for (var _i = 0; _i < 6; _i++)
        {
            var _a = basis_get_sprite(_tex, _names[_i]), _b = asset_get_index(_names[_i]);
            bt_same($"{sprite_get_width(_a)} {sprite_get_height(_a)} {sprite_get_number(_a)} {sprite_get_xoffset(_a)} {sprite_get_yoffset(_a)} {sprite_get_speed(_a)} {sprite_get_speed_type(_a)}",
                $"{sprite_get_width(_b)} {sprite_get_height(_b)} {sprite_get_number(_b)} {sprite_get_xoffset(_b)} {sprite_get_yoffset(_b)} {sprite_get_speed(_b)} {sprite_get_speed_type(_b)}", _names[_i]);
            bt_same($"{sprite_get_bbox_left(_a)} {sprite_get_bbox_top(_a)} {sprite_get_bbox_right(_a)} {sprite_get_bbox_bottom(_a)}", $"{sprite_get_bbox_left(_b)} {sprite_get_bbox_top(_b)} {sprite_get_bbox_right(_b)} {sprite_get_bbox_bottom(_b)}", $"{_names[_i]}: collision box");
            var _worst = 99;
            for (var _j = 0; _j < sprite_get_number(_b); _j++) _worst = min(_worst, bt_psnr_sprite(_a, _b, _j));
            bt_ok(_worst > 21, $"{_names[_i]}: {_worst} dB");
        }
        // stretched with its nine slice
        var _pictures = [], _two = [basis_get_sprite(_tex, "spr_button"), spr_button];
        for (var _i = 0; _i < 2; _i++)
        {
            var _surface = surface_create(300, 200), _p = buffer_create(240000, buffer_fixed, 1);
            surface_set_target(_surface);
            draw_clear_alpha(c_black, 0);
            draw_sprite_stretched(_two[_i], 0, 10, 10, 280, 180);
            surface_reset_target();
            buffer_get_surface(_p, _surface, 0);
            surface_free(_surface);
            _pictures[_i] = _p;
        }
        var _db = bt_psnr(_pictures[0], _pictures[1], 300, 200, 3);
        bt_ok(_db > 24, $"nine slice: {_db} dB");
        bt_same(basis_get_sprite(_tex, "spr_nothing"), -1, "a name that isn't there");
        bt_error(BasisError.InvalidArgument, "a name that isn't there");
        // an instance's collisions
        var _w = basis_get_width(_tex), _h = basis_get_height(_tex), _page = basis_get_sprite(_tex);
        bt_same($"{sprite_get_width(_page)} {sprite_get_height(_page)}", $"{_w} {_h}", "the page");
        var _want = basis_get_format(_tex) == BasisFormat.Rgba ? _w * _h * 4 : _w * _h;
        bt_same(basis_get_memory(_tex), _want, "memory");
        bt_ok(basis_get_load_time(_tex).total > 0, "load time");
        bt_same(basis_free(_tex), BasisError.Ok, "free");
        bt_ok(!sprite_exists(_page), "its sprites are gone");
    });
}

/// The same pixels on every platform
function bt_decode()
{
    var _s = global.bt_state.shared;
    _s.got = [];
    _s.files = [["basis_demo/hills.ktx2", 0], ["basis_demo/hills.ktx2", 0], ["basis_demo/game_uastc.ktx2", 0], ["basis_demo/bricks.ktx2", 0], ["basis_demo/bricks.ktx2", 3], ["basis_test/odd.ktx2", 0]];
    _s.sums = ["1280 720 68a4bf53af6ffa62dd37fcf1ea014f21", "1280 720 68a4bf53af6ffa62dd37fcf1ea014f21", "480 512 ca1682c165ac223da177be6650ae0bd0", "256 256 fea8ddd797ea0d369784965b61749455", "32 32 8385cf832532b59251818eb4a66f075e", "30 18 3ca640f439ad1a5a9e5ffe0185a9d5e9"];
    for (var _i = 0; _i < 6; _i++) bt_same(basis_decode(_s.files[_i][0], method({ i: _i }, function(_b, _w, _h, _message)
    {
        global.bt_state.shared.got[i] = _b < 0 ? _message : $"{_w} {_h} {buffer_md5(_b, 0, _w * _h * 4)}";
        array_push(global.bt_state.shared.buffers, _b);
    }), { level: _s.files[_i][1] }), BasisError.Ok, "asked");
    _s.buffers = [];
    bt_until(function() { return array_length(global.bt_state.shared.buffers) == 6; });
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        for (var _i = 0; _i < 6; _i++)
        {
            bt_same(_s.got[_i], _s.sums[_i], $"pixels of {_s.files[_i][0]} level {_s.files[_i][1]}");
            if (_s.buffers[_i] >= 0) buffer_delete(_s.buffers[_i]);
        }
    });
}

/// Each format that works here, with both kinds of file
function bt_quality()
{
    for (var _f = BasisFormat.Astc; _f >= 0; _f--) if (basis_format_is_supported(_f)) for (var _k = 0; _k < 3; _k++)
    {
        if (_k < 2 && _f == BasisFormat.Bc1) continue; // it has no alpha
        bt_then(method({ f: _f, k: _k }, function()
        {
            global.bt_state.shared.tex = basis_load(["basis_demo/game.ktx2", "basis_demo/game_uastc.ktx2", "basis_demo/hills.ktx2"][k], undefined, { format: f });
            bt_until_loaded();
        }));
        bt_then(method({ f: _f, k: _k }, function()
        {
            var _tex = global.bt_state.shared.tex, _name = basis_format_name(f);
            if (!bt_ok(basis_is_ready(_tex), $"{_name}: {basis_get_error(_tex)}")) { basis_free(_tex); return; }
            bt_same(basis_get_format(_tex), f, "format");
            if (k == 2)
            {
                var _db2 = bt_psnr_sprite(basis_get_sprite(_tex), bg_hills, 0);
                bt_ok(_db2 > 28, $"{_name}, the background: {_db2} dB");
                bt_same(basis_get_memory(_tex), f == BasisFormat.Rgba ? 1280 * 720 * 4 : (f == BasisFormat.Bc1 || f == BasisFormat.Etc2 ? 1280 * 720 / 2 : 1280 * 720), $"{_name}: memory");
                bt_log($"  {_name}: background {string_format(_db2, 1, 1)} dB, {basis_get_memory(_tex)} bytes");
            }
            else
            {
                var _db = bt_game_worst(_tex);
                bt_ok(_db > (k == 0 ? 21 : 27), $"{_name}, sprites: {_db} dB");
                bt_log($"  {_name}: sprites from {k == 0 ? "ETC1S" : "UASTC"}, the worst {string_format(_db, 1, 1)} dB");
            }
            basis_free(_tex);
        }));
    }
    bt_then(function()
    {
        // and what doesn't work says so
        for (var _f = 0; _f <= BasisFormat.Astc; _f++) if (!basis_format_is_supported(_f)) { global.bt_state.shared.tex = basis_load("basis_demo/hills.ktx2", undefined, { format: _f }); break; }
        if (global.bt_state.shared.tex.status == BasisStatus.None) return;
        bt_until_loaded();
        bt_then(function()
        {
            bt_same(basis_get_status(global.bt_state.shared.tex), BasisStatus.Failed, "a format that doesn't work here");
            bt_error(BasisError.NotSupported, "a format that doesn't work here");
            basis_free(global.bt_state.shared.tex);
        });
    });
}

/// A square of the page, with the texture coordinates of the picture
function bt_square(_texture, _u, _v, _size, _repeat = false)
{
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_color();
    vertex_format_add_texcoord();
    var _format = vertex_format_end(), _model = vertex_create_buffer(), _c = [0, 0, 1, 0, 0, 1, 0, 1, 1, 0, 1, 1];
    vertex_begin(_model, _format);
    for (var _i = 0; _i < 12; _i += 2)
    {
        vertex_position_3d(_model, _c[_i] * _size, _c[_i + 1] * _size, 0);
        vertex_color(_model, c_white, 1);
        vertex_texcoord(_model, _c[_i] * _u, _c[_i + 1] * _v);
    }
    vertex_end(_model);
    var _surface = surface_create(_size, _size), _b = buffer_create(_size * _size * 4, buffer_fixed, 1);
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 0);
    gpu_push_state();
    gpu_set_cullmode(cull_noculling);
    gpu_set_texrepeat(_repeat);
    vertex_submit(_model, pr_trianglelist, _texture);
    gpu_pop_state();
    surface_reset_target();
    buffer_get_surface(_b, _surface, 0);
    surface_free(_surface);
    vertex_delete_buffer(_model);
    vertex_format_delete(_format);
    return _b;
}
function bt_vertices()
{
    global.bt_state.shared.tex = basis_load("basis_demo/bricks.ktx2");
    bt_until_loaded();
    bt_then(function()
    {
        var _tex = global.bt_state.shared.tex;
        if (!bt_ok(basis_is_ready(_tex), basis_get_error(_tex))) return;
        var _uv = basis_get_uvs(_tex);
        bt_same($"{_uv[0]} {_uv[1]} {_uv[2]} {_uv[3]}", "0 0 1 1", "texture coordinates");
        // the reference is drawn as a sprite: whatever page the project's one is on
        var _db = bt_psnr(bt_square(basis_get_texture(_tex), 1, 1, 256), bt_pixels(tex_bricks, 0, 256, 256, 0, 0), 256, 256, 3);
        bt_ok(_db > 24, $"one tile: {_db} dB");
        // GameMaker's Mac runner uses a new gpu_set_texrepeat one draw late when the texture stays the same
        buffer_delete(bt_square(basis_get_texture(_tex), 2, 2, 512, true));
        var _four = bt_square(basis_get_texture(_tex), 2, 2, 512, true), _far = 0, _some = 0;
        // four times the same picture
        for (var _i = 0; _i < 500; _i++)
        {
            var _x = bt_random(256), _y = bt_random(256), _a = buffer_peek(_four, (_y * 512 + _x) * 4, buffer_u32);
            var _b = buffer_peek(_four, ((_y + 256) * 512 + _x + 256) * 4, buffer_u32);
            if (abs((_a & 255) - (_b & 255)) > 3) _far++;
            _some = max(_some, _a & 255);
        }
        buffer_delete(_four);
        bt_ok(_far < 25 && _some > 60, $"repeated: {_far} of 500 pixels differ, brightest {_some}");
        basis_free(_tex);
    });
}

function bt_levels()
{
    global.bt_state.shared.tex = basis_load("basis_demo/bricks.ktx2");
    global.bt_state.shared.flat = basis_load("basis_demo/bricks.ktx2", undefined, { mipmaps: false });
    global.bt_state.shared.small = -1;
    basis_decode("basis_demo/bricks.ktx2", function(_b, _w, _h) { bt_same($"{_w} {_h}", "32 32", "an eighth of the size"); global.bt_state.shared.small = _b; }, { level: 3 });
    bt_until(function() { return global.bt_state.shared.small >= 0 && basis_is_ready(global.bt_state.shared.tex) && basis_is_ready(global.bt_state.shared.flat); });
    bt_then(function()
    {
        var _tex = global.bt_state.shared.tex, _flat = global.bt_state.shared.flat, _size = basis_get_format(_tex) == BasisFormat.Rgba ? 262144 : 65536;
        bt_same(basis_get_memory(_flat), _size, "memory of one level");
        var _more = basis_get_memory(_tex) / _size, _used = global.bt_state.web || (os_type == os_windows && basis_get_format(_tex) != BasisFormat.Rgba);
        bt_ok(_used ? _more > 1.33 && _more < 1.35 : _more == 1, $"memory with all levels: {basis_get_memory(_tex)}");
        // an eighth of the size: with levels the average of 64 pixels, without them single ones
        gpu_set_texfilter(true);
        if (global.bt_state.web)
        {
            // drawn for the first time without gpu_set_tex_mip_enable
            var _first = bt_pixels(basis_get_sprite(_tex), 0, 32, 32, 0, 0, 1 / 8), _want = buffer_create(4096, buffer_fixed, 1);
            buffer_copy(global.bt_state.shared.small, 0, 4096, _want, 0);
            bt_ok(bt_psnr(_first, _want, 32, 32) > 36, "smaller levels without gpu_set_tex_mip_enable");
        }
        gpu_set_tex_mip_enable(mip_on);
        gpu_set_tex_mip_filter(tf_linear);
        var _a = bt_pixels(basis_get_sprite(_tex), 0, 32, 32, 0, 0, 1 / 8), _b = bt_pixels(basis_get_sprite(_flat), 0, 32, 32, 0, 0, 1 / 8);
        gpu_set_texfilter(false);
        gpu_set_tex_mip_enable(mip_off);
        // the file's own level of this size
        var _small = global.bt_state.shared.small, _copy = buffer_create(4096, buffer_fixed, 1);
        buffer_copy(_small, 0, 4096, _copy, 0);
        var _with = bt_psnr(_a, _small, 32, 32), _without = bt_psnr(_b, _copy, 32, 32), _works = _with > _without + 6;
        bt_ok(_without > 5, "without levels it is drawn");
        bt_log($"  smaller levels {_works ? "are" : "are not"} used by this runner: {string_format(_with, 1, 1)} dB, without them {string_format(_without, 1, 1)} dB");
        if (_used) bt_ok(_works, "smaller levels are used");
        basis_free(_tex);
        basis_free(_flat);
    });
}

function bt_odd()
{
    for (var _f = BasisFormat.Astc; _f >= 0; _f--) if (basis_format_is_supported(_f))
    {
        bt_then(method({ f: _f }, function() { global.bt_state.shared.tex = basis_load("basis_test/odd.ktx2", undefined, { format: f }); bt_until_loaded(); }));
        bt_then(method({ f: _f }, function()
        {
            var _tex = global.bt_state.shared.tex, _name = basis_format_name(f);
            if (!bt_ok(basis_is_ready(_tex), $"{_name}: {basis_get_error(_tex)}")) { basis_free(_tex); return; }
            bt_same($"{basis_get_width(_tex)} {basis_get_height(_tex)}", "30 18", $"{_name}: size");
            var _uv = basis_get_uvs(_tex), _sprite = basis_get_sprite(_tex), _p = bt_pixels(_sprite, 0, 34, 22, 2, 2);
            // the four corners of the file: red, green, blue, yellow. Outside of the picture: nothing
            var _at = [[3, 3, 0], [30, 3, 1], [3, 18, 2], [30, 18, 3], [0, 0, 4], [33, 10, 4], [10, 21, 4]], _want = [[230, 40, 40, 255], [40, 200, 60, 255], [40, 80, 230, 255], [240, 220, 40, 255], [0, 0, 0, 0]];
            for (var _i = 0; _i < 7; _i++)
            {
                var _o = (_at[_i][1] * 34 + _at[_i][0]) * 4, _w = _want[_at[_i][2]], _good = true;
                for (var _k = 0; _k < 4; _k++) if (abs(buffer_peek(_p, _o + _k, buffer_u8) - _w[_k]) > 14) _good = false;
                bt_ok(_good, $"{_name}: pixel {_at[_i][0]} {_at[_i][1]} is {buffer_peek(_p, _o, buffer_u8)} {buffer_peek(_p, _o + 1, buffer_u8)} {buffer_peek(_p, _o + 2, buffer_u8)} {buffer_peek(_p, _o + 3, buffer_u8)}");
            }
            buffer_delete(_p);
            // as a texture: the same corners
            var _q = bt_square(basis_get_texture(_tex), _uv[2], _uv[3], 64), _corner = (62 * 64 + 62) * 4;
            bt_ok(abs(buffer_peek(_q, _corner, buffer_u8) - 240) < 15 && abs(buffer_peek(_q, _corner + 1, buffer_u8) - 220) < 15 && buffer_peek(_q, _corner + 2, buffer_u8) < 60, $"{_name}: the last corner as a texture");
            buffer_delete(_q);
            basis_free(_tex);
        }));
    }
}

/// Files of the program basisu: other kinds of content
function bt_others()
{
    // file, works in the native extension, works on HTML5
    var _files = [["xuastc", true, false], ["xubc7", true, false], ["astc", true, false], ["array", true, true], ["hdr", false, false], ["cube", false, false], ["old", false, false]];
    for (var _i = 0; _i < array_length(_files); _i++)
    {
        bt_then(method({ f: _files[_i] }, function() { global.bt_state.shared.tex = basis_load($"basis_test/{f[0]}.{f[0] == "old" ? "basis" : "ktx2"}", undefined, f[0] == "array" ? { picture: 1 } : {}); bt_until_loaded(); }));
        bt_then(method({ f: _files[_i] }, function()
        {
            var _tex = global.bt_state.shared.tex, _works = global.bt_state.web ? f[2] : f[1];
            if (_works && bt_ok(basis_is_ready(_tex), $"{f[0]}: {basis_get_error(_tex)}"))
            {
                bt_same(array_length(basis_get_sprites(_tex)), 0, $"{f[0]}: no sprites inside");
                var _p = bt_pixels(basis_get_sprite(_tex), 0, 64, 64, 0, 0), _o = (40 * 64 + 50) * 4;
                var _want = f[0] == "array" ? [40, 80, 230] : [240, 220, 40];
                bt_ok(abs(buffer_peek(_p, _o, buffer_u8) - _want[0]) < 16 && abs(buffer_peek(_p, _o + 1, buffer_u8) - _want[1]) < 16 && abs(buffer_peek(_p, _o + 2, buffer_u8) - _want[2]) < 16, $"{f[0]}: {buffer_peek(_p, _o, buffer_u8)} {buffer_peek(_p, _o + 1, buffer_u8)} {buffer_peek(_p, _o + 2, buffer_u8)}");
                buffer_delete(_p);
            }
            if (!_works)
            {
                bt_same(basis_get_status(_tex), BasisStatus.Failed, $"{f[0]} is refused");
                bt_ok(string_length(basis_get_error(_tex)) > 15, $"{f[0]}: {basis_get_error(_tex)}");
            }
            basis_free(_tex);
        }));
    }
}

function bt_replace()
{
    var _s = global.bt_state.shared;
    _s.tex = basis_load("basis_demo/game.ktx2");
    bt_until_loaded();
    bt_then(function()
    {
        var _s = global.bt_state.shared, _tex = _s.tex;
        _s.hash = [];
        _s.names = [spr_robot, spr_coin, spr_tree, spr_button];
        for (var _i = 0; _i < 4; _i++) array_push(_s.hash, bt_hash(_s.names[_i]));
        bt_same(basis_replace_sprites(_tex), 6, "replaced");
        bt_same(basis_replace_sprites(_tex), BasisError.InvalidArgument, "twice");
        for (var _i = 0; _i < 4; _i++)
        {
            bt_ok(bt_hash(_s.names[_i]) != _s.hash[_i], $"{sprite_get_name(_s.names[_i])} has another picture");
            bt_same(bt_hash(_s.names[_i]), bt_hash(basis_get_sprite(_tex, sprite_get_name(_s.names[_i]))), $"{sprite_get_name(_s.names[_i])} has the file's picture");
        }
        bt_same($"{sprite_get_xoffset(spr_robot)} {sprite_get_yoffset(spr_robot)} {sprite_get_number(spr_robot)} {sprite_get_speed(spr_robot)}", "64 120 8 12", "the robot's origin");
        basis_free(_tex);
        for (var _i = 0; _i < 4; _i++) bt_same(bt_hash(_s.names[_i]), _s.hash[_i], $"{sprite_get_name(_s.names[_i])} is as before");
        bt_same($"{sprite_get_xoffset(spr_robot)} {sprite_get_yoffset(spr_robot)} {sprite_get_number(spr_robot)} {sprite_get_speed(spr_robot)}", "64 120 8 12", "the robot's origin, afterwards");
    });
}
function bt_hash(_sprite, _frame = 0)
{
    var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite), _b = bt_pixels(_sprite, _frame, _w, _h, sprite_get_xoffset(_sprite), sprite_get_yoffset(_sprite)), _x = buffer_md5(_b, 0, _w * _h * 4);
    buffer_delete(_b);
    return _x;
}

function bt_flush()
{
    global.bt_state.shared.tex = basis_load("basis_demo/game.ktx2");
    bt_until_loaded();
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        _s.hash = bt_hash(basis_get_sprite(_s.tex, "spr_robot"), 3);
        draw_texture_flush();
    });
    bt_then(function() { bt_hash(basis_get_sprite(global.bt_state.shared.tex, "spr_robot"), 3); }); // brings it back
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        bt_same(bt_hash(basis_get_sprite(_s.tex, "spr_robot"), 3), _s.hash, "the same picture after draw_texture_flush");
        basis_free(_s.tex);
    });
}

function bt_wrong()
{
    bt_same(basis_load("a.ktx2", 5000000), undefined, "no callback");
    bt_error(BasisError.InvalidArgument, "no callback");
    bt_same(basis_load("a.ktx2", undefined, 7), undefined, "options are a number");
    bt_same(basis_load("a.ktx2", undefined, { format: 77 }), undefined, "no such format");
    bt_same(basis_load("a.ktx2", undefined, { format: "BC7" }), undefined, "a format's name");
    bt_same(basis_load(undefined), undefined, "no source");
    bt_same(basis_load([1, 2]), undefined, "an array");
    bt_same(basis_load({}), undefined, "a struct");
    bt_same(basis_load(987654), undefined, "a buffer that isn't there");
    bt_error(BasisError.InvalidArgument, "a buffer that isn't there");
    bt_same(basis_decode("a.ktx2", 5000000), BasisError.InvalidArgument, "decode without a callback");
    bt_same(basis_decode(undefined, function() {}), BasisError.InvalidArgument, "decode without a source");
    var _bad = [undefined, 5, "x", {}, [], { status: 2 }];
    for (var _i = 0; _i < 6; _i++)
    {
        bt_same(basis_free(_bad[_i]), BasisError.InvalidHandle, "free");
        bt_same(basis_get_sprite(_bad[_i]), -1, "sprite");
        bt_same(array_length(basis_get_sprites(_bad[_i])), 0, "sprites");
        bt_same(basis_get_uvs(_bad[_i]), undefined, "texture coordinates");
        bt_same(basis_get_memory(_bad[_i]), 0, "memory");
        bt_same(basis_replace_sprites(_bad[_i]), BasisError.InvalidHandle, "replace");
        bt_ok(!basis_is_ready(_bad[_i]) || is_struct(_bad[_i]), "ready");
    }
    var _s = global.bt_state.shared;
    _s.calls = "";
    _s.tex = basis_load("basis_demo/not_there.ktx2", function(_tex, _ok) { global.bt_state.shared.calls += _ok ? "good " : "bad "; });
    bt_until_loaded();
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        bt_same(_s.calls, "bad ", "a missing file");
        bt_error(BasisError.FileNotFound, "a missing file");
        bt_ok(string_pos("not_there", basis_get_error(_s.tex)) > 0, "the message has its name");
        basis_free(_s.tex);
        _s.tex = basis_load("basis_demo/hills.ktx2", undefined, { picture: 3 });
        bt_until_loaded();
    });
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        bt_same(basis_get_status(_s.tex), BasisStatus.Failed, "a picture that isn't in the file");
        basis_free(_s.tex);
        _s.calls = "";
        basis_decode("basis_demo/hills.ktx2", function(_b, _w, _h, _m) { global.bt_state.shared.calls = $"{_b} {_m != ""}"; }, { level: 5 });
        bt_until(function() { return global.bt_state.shared.calls != ""; });
    });
    bt_then(function() { bt_same(global.bt_state.shared.calls, $"-1 {true}", "a level that isn't in the file"); });
}

function bt_order()
{
    var _s = global.bt_state.shared;
    _s.calls = 0;
    // freed at every moment of loading: the callback never comes
    for (var _i = 0; _i < 8; _i++) bt_then(method({ i: _i }, function()
    {
        var _s = global.bt_state.shared;
        _s.tex = basis_load("basis_demo/game.ktx2", function() { global.bt_state.shared.calls++; });
        _s.count = i;
        bt_until(function()
        {
            var _s = global.bt_state.shared;
            if (_s.count-- > 0 && !basis_is_ready(_s.tex)) return false;
            if (basis_is_ready(_s.tex)) _s.calls = 0;
            bt_same(basis_free(_s.tex), BasisError.Ok, "freed while loading");
            bt_same(basis_free(_s.tex), BasisError.InvalidHandle, "freed twice");
            return true;
        });
    }));
    bt_then(function() { global.bt_state.shared.count = 20; bt_until(function() { return global.bt_state.shared.count-- <= 0; }); });
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        bt_same(_s.calls, 0, "no callback afterwards");
        // freed in its own callback, and another one started there
        _s.tex = basis_load("basis_demo/game.ktx2", function(_tex, _ok)
        {
            bt_same(basis_free(_tex), BasisError.Ok, "freed in the callback");
            global.bt_state.shared.tex = basis_load("basis_test/odd.ktx2", function() { global.bt_state.shared.calls++; });
        });
        bt_until(function() { return global.bt_state.shared.calls > 0; });
    });
    bt_then(function()
    {
        bt_ok(basis_is_ready(global.bt_state.shared.tex), "started in a callback");
        basis_free(global.bt_state.shared.tex);
    });
    bt_fetch(["basis_test/odd.ktx2"], function(_b)
    {
        // a buffer deleted too early
        global.bt_state.shared.tex = basis_load(_b[0]);
    });
    bt_then(function() { bt_until_loaded(); });
    bt_then(function()
    {
        bt_ok(basis_get_status(global.bt_state.shared.tex) != BasisStatus.Loading, "a deleted buffer");
        basis_free(global.bt_state.shared.tex);
    });
}

/// Loads many damaged copies as plain pixels: nothing may crash, and each one gets an answer
function bt_break(_change, _count)
{
    var _s = global.bt_state.shared;
    _s.change = _change;
    _s.count = _count;
    _s.begun = 0;
    _s.ended = 0;
    _s.good = 0;
    bt_fetch(["basis_demo/bricks.ktx2", "basis_test/odd.ktx2", "basis_demo/game.ktx2"], function(_b) { global.bt_state.shared.left = 1; });
    bt_then(function()
    {
        bt_until(function()
        {
            var _s = global.bt_state.shared;
            repeat (12)
            {
                if (_s.begun >= _s.count) break;
                if (_s.begun - _s.ended > 24) break;
                var _change = _s.change, _bad = _change(_s.buffers[_s.begun mod 3], _s.begun);
                _s.begun++;
                if (basis_decode(_bad, method({ b: _bad }, function(_p, _w, _h, _message)
                {
                    global.bt_state.shared.ended++;
                    if (_p >= 0) { global.bt_state.shared.good++; buffer_delete(_p); }
                    else if (_message == "") bt_ok(false, "failed without a message");
                    buffer_delete(b);
                })) != BasisError.Ok) bt_ok(false, "not accepted");
            }
            return _s.ended >= _s.count;
        });
    });
    bt_then(function()
    {
        var _s = global.bt_state.shared;
        for (var _i = 0; _i < 3; _i++) buffer_delete(_s.buffers[_i]);
        bt_same(_s.ended, _s.count, "each one was answered");
        bt_log($"  {_s.count} files, {_s.count - _s.good} refused");
    });
}
function bt_cut()
{
    bt_break(function(_b, _i)
    {
        var _n = _i < 90 ? max(1, _i * 3) : bt_random(buffer_get_size(_b) - 1) + 1, _c = buffer_create(_n, buffer_fixed, 1);
        buffer_copy(_b, 0, min(_n, buffer_get_size(_b)), _c, 0);
        return _c;
    }, 150);
    bt_then(function() { bt_same(global.bt_state.shared.good, 0, "cut files that were accepted"); });
}
function bt_damaged()
{
    bt_break(function(_b, _i)
    {
        var _n = buffer_get_size(_b), _c = buffer_create(_n, buffer_fixed, 1);
        buffer_copy(_b, 0, _n, _c, 0);
        repeat (1 + _i mod 4) buffer_poke(_c, _i mod 2 == 0 ? bt_random(min(_n, 400)) : bt_random(_n), buffer_u8, bt_random(256));
        return _c;
    }, 400);
    bt_then(function() { bt_ok(global.bt_state.shared.good < 400, "damage is noticed"); });
}

function bt_many()
{
    var _s = global.bt_state.shared;
    _s.list = [];
    _s.answers = 0;
    for (var _i = 0; _i < 24; _i++) array_push(_s.list, basis_load(["basis_demo/game.ktx2", "basis_demo/bricks.ktx2", "basis_test/odd.ktx2"][_i mod 3], function(_tex, _ok) { global.bt_state.shared.answers += _ok; }));
    bt_until(function() { return global.bt_state.shared.answers >= 24; });
    bt_then(function()
    {
        var _s = global.bt_state.shared, _db = bt_psnr_sprite(basis_get_sprite(_s.list[21], "spr_tree"), spr_tree, 0);
        bt_same(_s.answers, 24, "loaded");
        bt_ok(_db > 21, $"one of them: {_db} dB");
        basis_free(_s.list[0]);
        _db = bt_psnr_sprite(basis_get_sprite(_s.list[21], "spr_tree"), spr_tree, 0);
        bt_ok(_db > 21, $"after another one was freed: {_db} dB");
        basis_free_all();
        bt_ok(!basis_is_ready(_s.list[21]), "all freed");
    });
}
