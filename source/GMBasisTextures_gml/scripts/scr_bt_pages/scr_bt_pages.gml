// The demo's pages. Each has title, step(seconds), draw(), ready() and clean()

/// GameMaker's own sprites beside the ones of a .ktx2 file
function DemoSpritesPage() constructor
{
    title = "Sprites";
    time = 0;
    good = false;
    game = undefined;
    hills = undefined;
    static open = function()
    {
        clean();
        game = basis_load(good ? "basis_demo/game_uastc.ktx2" : "basis_demo/game.ktx2");
        hills = basis_load("basis_demo/hills.ktx2");
    };
    static clean = function()
    {
        if (game != undefined) { basis_free(game); basis_free(hills); }
        game = undefined;
    };
    static ready = function() { return basis_is_ready(game) && basis_is_ready(hills); };
    static step = function(_dt) { time += _dt; };
    /// _get: name -> sprite
    static scene = function(_x, _y, _get)
    {
        static _coins = 5;
        draw_sprite_part_ext(_get("bg_hills"), 0, 260, 120, 600, 460, _x, _y, 1, 1, c_white, 1);
        draw_sprite(_get("spr_glow"), 0, _x + 500, _y + 70);
        draw_sprite(_get("spr_cloud"), 0, _x + 150 + sin(time * 0.6) * 20, _y + 90);
        draw_sprite(_get("spr_tree"), 0, _x + 120, _y + 440);
        draw_sprite_ext(_get("spr_tree"), 0, _x + 500, _y + 420, -0.8, 0.8, 0, c_white, 1);
        draw_sprite(_get("spr_robot"), time * 12, _x + 300, _y + 440);
        for (var _i = 0; _i < _coins; _i++) draw_sprite(_get("spr_coin"), time * 12 + _i, _x + 190 + _i * 56, _y + 250 + sin(time * 3 + _i) * 8);
        draw_sprite_stretched(_get("spr_button"), 0, _x + 370, _y + 330, 210, 84);
        demo_text(_x + 475, _y + 346, "Nine slice", c_white, 30, fa_center);
        // closer
        demo_box(_x, _y + 466, 600, 150, DEMO_PANEL);
        gpu_set_texfilter(false);
        draw_sprite_part_ext(_get("spr_robot"), 0, 30, 20, 74, 37, _x + 4, _y + 468, 4, 4, c_white, 1);
        draw_sprite_part_ext(_get("spr_coin"), 0, 0, 14, 72, 37, _x + 308, _y + 468, 4, 4, c_white, 1);
        gpu_set_texfilter(true);
    };
    static draw = function()
    {
        gpu_set_texfilter(true);
        scene(20, 68, function(_name) { return asset_get_index(_name); });
        if (ready()) scene(660, 68, function(_name) { return _name == "bg_hills" ? basis_get_sprite(hills) : basis_get_sprite(game, _name); });
        else demo_text(960, 300, basis_get_error(game) + basis_get_error(hills), DEMO_BAD, 24, fa_center);
        gpu_set_texfilter(false);
        var _w = basis_get_width(game), _h = basis_get_height(game);
        demo_text(20, 690, $"GameMaker's own: {demo_bytes((_w * _h + 1280 * 720) * 4)} on the graphics card", DEMO_SOFT, 22);
        if (ready()) demo_text(660, 690, $"{basis_format_name(basis_get_format(game))}: {demo_bytes(basis_get_memory(game) + basis_get_memory(hills))}", DEMO_GOOD, 22);
        if (demo_button(960, 8, 300, 50, good ? "Quality: UASTC" : "Quality: ETC1S, small")) { good = !good; open(); }
    };
    open();
}

/// A floor of bricks: vertex_submit, repeated, with and without smaller levels
function DemoFloorPage() constructor
{
    title = "A floor in 3D";
    time = 0;
    levels = true;
    texture = undefined;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_color();
    vertex_format_add_texcoord();
    format = vertex_format_end();
    model = vertex_create_buffer();
    vertex_begin(model, format);
    var _corners = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
    for (var _i = 0; _i < 6; _i++)
    {
        vertex_position_3d(model, _corners[_i][0] * 2000, _corners[_i][1] * 2000, 0);
        vertex_color(model, c_white, 1);
        vertex_texcoord(model, _corners[_i][0] * 20, _corners[_i][1] * 20);
    }
    vertex_end(model);
    surface = -1;
    static open = function()
    {
        if (texture != undefined) basis_free(texture);
        texture = basis_load("basis_demo/bricks.ktx2", undefined, { mipmaps: levels });
    };
    static clean = function()
    {
        basis_free(texture);
        vertex_delete_buffer(model);
        vertex_format_delete(format);
        if (surface_exists(surface)) surface_free(surface);
    };
    static ready = function() { return basis_is_ready(texture); };
    static step = function(_dt) { time += _dt; };
    static draw = function()
    {
        if (!surface_exists(surface)) surface = surface_create(1240, 610);
        if (ready())
        {
            surface_set_target(surface);
            draw_clear(#8fc7e8);
            gpu_push_state();
            gpu_set_cullmode(cull_noculling);
            gpu_set_texrepeat(true);
            gpu_set_texfilter(true);
            gpu_set_tex_mip_enable(levels ? mip_on : mip_off);
            gpu_set_tex_mip_filter(tf_linear);
            var _camera = camera_get_active(), _view = camera_get_view_mat(_camera), _proj = camera_get_proj_mat(_camera), _a = time * 0.1;
            camera_set_view_mat(_camera, matrix_build_lookat(cos(_a) * 500, sin(_a) * 500, -140, cos(_a + 1.6) * 200, sin(_a + 1.6) * 200, 0, 0, 0, 1));
            camera_set_proj_mat(_camera, matrix_build_projection_perspective_fov(60, 1240 / 610, 1, 5000));
            camera_apply(_camera);
            vertex_submit(model, pr_trianglelist, basis_get_texture(texture));
            camera_set_view_mat(_camera, _view);
            camera_set_proj_mat(_camera, _proj);
            camera_apply(_camera);
            gpu_pop_state();
            surface_reset_target();
            draw_surface(surface, 20, 68);
            demo_text(20, 688, $"{basis_format_name(basis_get_format(texture))}, {demo_bytes(basis_get_memory(texture))} on the graphics card" + (levels && !__basis_levels(basis_get_format(texture)) ? ". GameMaker doesn't use smaller levels on this platform" : ""), DEMO_SOFT, 22);
        }
        if (demo_button(960, 8, 300, 50, levels ? "Smaller levels: on" : "Smaller levels: off")) { levels = !levels; open(); }
    };
    open();
}

/// Loads PNG files with sprite_add and .ktx2 files with basis_load, one at a time
function DemoMeasurePage() constructor
{
    title = "Size and time";
    files = [["basis_demo/hills.png", 1280, 720], ["basis_demo/hills.ktx2", 1280, 720], ["basis_demo/big.png", 2048, 2048], ["basis_demo/big.ktx2", 2048, 2048], ["basis_demo/big_uastc.ktx2", 2048, 2048]];
    rows = [];
    at = 0;
    tries = 0;
    rest = 20;
    current = undefined;
    sprite = -1;
    began = 0;
    call = 0;
    drawn = 0;
    best = undefined;
    canvas = -1;
    web = os_browser != browser_not_a_browser;
    sizes = []; // in a browser only a download tells how large a file is
    if (web) for (var _i = 0; _i < array_length(files); _i++) array_push(sizes, __basis_web_fetch(files[_i][0]));
    static ready = function() { return at >= array_length(files); };
    static clean = function()
    {
        if (surface_exists(canvas)) surface_free(canvas);
        if (current != undefined) basis_free(current);
        if (sprite >= 0) sprite_delete(sprite);
        current = undefined;
        sprite = -1;
    };
    static step = function(_dt)
    {
        if (ready() || --rest > 0 || sprite >= 0 || current != undefined) return;
        var _f = files[at][0];
        began = get_timer();
        drawn = 0;
        if (string_pos(".png", _f) > 0) sprite = sprite_add(_f, 1, false, false, 0, 0);
        else current = basis_load(_f);
        call = get_timer() - began;
    };
    static draw = function()
    {
        // drawing it once makes sure that it is on the graphics card
        var _done = false, _s = -1, _t = get_timer();
        if (sprite >= 0 && sprite_get_width(sprite) == files[at][1]) _s = sprite;
        else if (basis_is_ready(current)) _s = basis_get_sprite(current);
        if (_s >= 0)
        {
            if (web && drawn == 0)
            {
                // a browser unpacks and uploads as late as it can: reading a pixel back makes it do that now
                if (!surface_exists(canvas)) canvas = surface_create(4, 4);
                surface_set_target(canvas);
                draw_sprite_ext(_s, 0, 0, 0, 0.01, 0.01, 0, c_white, 1);
                surface_reset_target();
                surface_getpixel(canvas, 1, 1);
            }
            draw_sprite_ext(_s, 0, DEMO_W - 40, DEMO_H - 40, 0.01, 0.01, 0, c_white, 1);
            draw_flush();
            drawn++;
            if (drawn == 1)
            {
                var _put = get_timer() - _t, _r = { file: files[at][0], main: 0, other: 0, total: 0, memory: files[at][1] * files[at][2] * 4, format: "RGBA" };
                if (current != undefined)
                {
                    var _l = basis_get_load_time(current);
                    _r.main = _l.main + _put / 1000; _r.other = _l.transcode; _r.total = (get_timer() - began) / 1000;
                    _r.memory = basis_get_memory(current); _r.format = basis_format_name(basis_get_format(current));
                }
                else { _r.main = (call + _put) / 1000; _r.total = (get_timer() - began) / 1000; }
                if (best == undefined || _r.main + _r.other < best.main + best.other) best = _r;
            }
            else if (drawn > 3) _done = true;
        }
        if (_done)
        {
            clean();
            rest = 6;
            if (++tries >= 5)
            {
                best.size = web ? __basis_web_value(sizes[at], "bytes") : demo_file_size(best.file);
                if (web) __basis_web_drop(sizes[at]);
                array_push(rows, best);
                bt_log($"measured {best.file}: {best.size} bytes, {best.format}, {string_format(best.main, 1, 1)} ms on the game's thread, {string_format(best.other, 1, 1)} ms on another, {best.memory} bytes on the graphics card");
                best = undefined;
                tries = 0;
                at++;
            }
        }
        var _x = [30, 460, 610, 760, 960, 1140];
        var _names = ["File", "Size", "Format", "Game waits", "Other thread", "Memory"];
        for (var _i = 0; _i < 6; _i++) demo_text(_x[_i], 90, _names[_i], DEMO_SOFT, 26);
        for (var _i = 0; _i < array_length(rows); _i++)
        {
            var _r = rows[_i], _y = 150 + _i * 70, _c = _r.format == "RGBA" ? DEMO_TEXT : DEMO_GOOD;
            demo_round(20, _y - 10, 1240, 60, DEMO_PANEL);
            demo_text(_x[0], _y, string_replace(_r.file, "basis_demo/", "") + $"  {files[_i][1]} x {files[_i][2]}", DEMO_TEXT, 26);
            demo_text(_x[1], _y, _r.size > 0 ? demo_bytes(_r.size) : "", DEMO_TEXT, 26);
            demo_text(_x[2], _y, _r.format, _c, 26);
            demo_text(_x[3], _y, string_format(_r.main, 1, 1) + " ms", DEMO_TEXT, 26);
            demo_text(_x[4], _y, string_format(_r.other, 1, 1) + " ms", DEMO_TEXT, 26);
            demo_text(_x[5], _y, demo_bytes(_r.memory), _c, 26);
        }
        demo_text(30, 560, "The fastest of five tries. \"Game waits\" is the time in which no frame can be drawn:\nfor a PNG file all of the unpacking, for a .ktx2 file only handing it over.", DEMO_SOFT, 24);
    };
}

function DemoTestsPage() constructor
{
    title = "Self-test";
    bt_start();
    static ready = function() { return global.bt_state.done; };
    static clean = function() { bt_stop(); };
    static step = function(_dt) { bt_step(); };
    static draw = function()
    {
        var _t = global.bt_state, _n = array_length(_t.lines), _first = max(0, _n - 21);
        for (var _i = _first; _i < _n; _i++) demo_text(30, 78 + (_i - _first) * 27, _t.lines[_i], string_pos("FAILED", _t.lines[_i]) > 0 ? DEMO_BAD : DEMO_TEXT, 20);
        demo_text(30, 660, _t.done ? $"{_t.passed} passed, {_t.failed} failed" : $"{_t.part} ...", _t.failed > 0 ? DEMO_BAD : DEMO_GOOD, 36);
    };
}
