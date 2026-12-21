// GMBasisTextures: KTX2 textures that stay compressed on the graphics card. Copy this script with the two extensions
// GMBasisTextures and GMBasisTexturesWeb, ExtensionCore and its two scripts, and for HTML5 the Included Files "basistextures".
//
//     tex = basis_load("page.ktx2", function(_tex, _ok) { if (_ok) sprite_index = basis_get_sprite(_tex, "spr_robot"); });
//
// Functions that fail return a negative BasisError or undefined, and basis_last_error() says why.

global.__basis =
{
    web: os_browser != browser_not_a_browser,
    code: BasisError.Ok,
    message: "",
    next: 0,            // number of the next texture
    all: [],            // the textures that basis_free has not seen
    busy: [],           // the ones that are loading, and running basis_decode calls
    formats: undefined, // what this device can draw, the best first. undefined = not known yet
    probe: undefined
};
// Every frame, also while the game is paused: about nothing to do when no texture is loading
global.__basis.ticker = time_source_create(time_source_global, 1, time_source_units_frames, function() { __basis_step(); }, [], -1);
time_source_start(global.__basis.ticker);

// --------------------------------------------------------------------------------------------------------------- loading

/// @func basis_load(source, [callback], [options])
/// @desc Loads a .ktx2 file in the background. The picture is ready some frames later.
/// @param {String|Id.Buffer} source an Included File or saved file; on HTML5 also a web address. Or a buffer with the file: keep it until the texture is ready
/// @param {Function} [callback] callback(texture, ok), once
/// @param {Struct} [options] format: a BasisFormat instead of the best one; picture: which one of a file with several, default 0; mipmaps: false = leaves smaller levels out (they only work on Windows and HTML5)
/// @returns {Struct} the texture, for the other functions. undefined when an argument is wrong
function basis_load(_source, _callback = undefined, _options = {})
{
    if (!is_struct(_options)) { __basis_bad(BasisError.InvalidArgument, "options must be a struct"); return undefined; }
    if (_callback != undefined && !is_callable(_callback)) { __basis_bad(BasisError.InvalidArgument, "the callback is not a function"); return undefined; }
    var _format = _options[$ "format"];
    if (_format != undefined && (!is_numeric(_format) || _format < 0 || _format > BasisFormat.Astc)) { __basis_bad(BasisError.InvalidArgument, "no such format"); return undefined; }
    var _tex = __basis_new(_source, _callback, _options[$ "picture"] ?? 0);
    if (_tex == undefined) return undefined;
    _tex.wanted = _format;
    _tex.mipmaps = _options[$ "mipmaps"] ?? true;
    array_push(global.__basis.all, _tex);
    return _tex;
}

/// @func basis_decode(source, callback, [options])
/// @desc Turns a .ktx2 file into plain pixels in a buffer: red, green, blue, alpha, one byte each. For buffer_set_surface, or to read colours.
/// @param {String|Id.Buffer} source as in basis_load
/// @param {Function} callback callback(buffer, width, height, message), once. The buffer is yours: delete it. -1 when it failed
/// @param {Struct} [options] level: 0 = full size, 1 = half ...; picture
/// @returns {Real} BasisError.Ok, or a negative BasisError
function basis_decode(_source, _callback, _options = {})
{
    if (!is_struct(_options)) return __basis_bad(BasisError.InvalidArgument, "options must be a struct");
    if (!is_callable(_callback)) return __basis_bad(BasisError.InvalidArgument, "the callback is not a function");
    var _tex = __basis_new(_source, _callback, _options[$ "picture"] ?? 0);
    if (_tex == undefined) return global.__basis.code;
    _tex.decode = true;
    _tex.level = _options[$ "level"] ?? 0;
    _tex.wanted = BasisFormat.Rgba;
    return BasisError.Ok;
}

/// @func basis_free(texture)
/// @desc Frees the texture, its sprites and its memory. Sprites changed by basis_replace_sprites get their own pictures back. Stops a texture that is still loading: its callback never comes.
/// @param {Struct} texture
/// @returns {Real} BasisError.Ok, or a negative BasisError
function basis_free(_tex)
{
    if (!__basis_is(_tex)) return global.__basis.code;
    draw_flush();
    for (var _i = array_length(_tex.replaced) - 1; _i >= 0; _i--)
    {
        var _r = _tex.replaced[_i];
        if (!sprite_exists(_r.sprite) || !sprite_exists(_r.copy)) continue;
        __basis_detach(_r.sprite);
        sprite_assign(_r.sprite, _r.copy);
        __basis_describe(_r.sprite, _r.was);
        __basis_detach(_r.copy);
        sprite_delete(_r.copy);
    }
    _tex.replaced = [];
    __basis_end(_tex);
    _tex.status = BasisStatus.None;
    var _at = array_get_index(global.__basis.all, _tex);
    if (_at >= 0) array_delete(global.__basis.all, _at, 1);
    return BasisError.Ok;
}

/// @func basis_free_all()
/// @desc basis_free for all textures
function basis_free_all()
{
    while (array_length(global.__basis.all) > 0) basis_free(array_last(global.__basis.all));
}

/// @func basis_prepare()
/// @desc HTML5: fetches the transcoder (105 to 217 KB) ahead of the first basis_load. Elsewhere there is nothing to fetch.
function basis_prepare()
{
    if (global.__basis.web) __basis_web_prepare(basis_best_format());
}

// ------------------------------------------------------------------------------------------------------ what was loaded

/// @func basis_is_ready(texture)
/// @returns {Bool} true when its sprites can be drawn
function basis_is_ready(_tex) { return is_struct(_tex) && _tex[$ "status"] == BasisStatus.Ready; }

/// @func basis_get_status(texture)
/// @returns {Real} a BasisStatus
function basis_get_status(_tex) { return is_struct(_tex) ? (_tex[$ "status"] ?? BasisStatus.None) : BasisStatus.None; }

/// @func basis_get_sprite(texture, [name])
/// @desc A sprite of the texture, for draw_sprite, sprite_index and all other sprite functions. basis_free deletes it: don't use sprite_delete.
/// @param {Struct} texture a texture that is ready
/// @param {String} [name] the name in the file (the PNG's or the project sprite's). Without one: the whole page
/// @returns {Asset.GMSprite} -1 when there is none
function basis_get_sprite(_tex, _name = undefined)
{
    if (!__basis_is(_tex, true)) return -1;
    if (_name == undefined) return _tex.page;
    var _sprite = is_string(_name) ? _tex.sprites[$ _name] : undefined;
    if (_sprite != undefined) return _sprite;
    __basis_bad(BasisError.InvalidArgument, "the file has no sprite called " + string(_name));
    return -1;
}

/// @func basis_get_sprites(texture)
/// @returns {Array<String>} the names of all sprites in the file
function basis_get_sprites(_tex)
{
    if (!__basis_is(_tex, true)) return [];
    var _names = [];
    for (var _i = 0; _i < array_length(_tex.layout); _i++) array_push(_names, _tex.layout[_i].name);
    return _names;
}

/// @func basis_get_texture(texture)
/// @desc The texture itself, for vertex_submit, draw_primitive_begin_texture and shaders. Multiply your texture coordinates with basis_get_uvs.
/// @returns {Pointer.Texture} -1 when it isn't ready
function basis_get_texture(_tex) { return __basis_is(_tex, true) ? sprite_get_texture(_tex.page, 0) : -1; }

/// @func basis_get_uvs(texture)
/// @desc How much of the texture the picture fills: sides that can't be divided by 4 are filled up.
/// @returns {Array<Real>} [left, top, right, bottom], mostly [0, 0, 1, 1]
function basis_get_uvs(_tex) { return __basis_is(_tex, true) ? [0, 0, _tex.width / _tex.full_width, _tex.height / _tex.full_height] : undefined; }

/// @func basis_get_width(texture)
function basis_get_width(_tex) { return __basis_is(_tex, true) ? _tex.width : 0; }

/// @func basis_get_height(texture)
function basis_get_height(_tex) { return __basis_is(_tex, true) ? _tex.height : 0; }

/// @func basis_get_format(texture)
/// @returns {Real} the BasisFormat it has on the graphics card
function basis_get_format(_tex) { return __basis_is(_tex, true) ? _tex.format : global.__basis.code; }

/// @func basis_get_memory(texture)
/// @returns {Real} its bytes on the graphics card. A sprite of the same size takes width * height * 4
function basis_get_memory(_tex) { return __basis_is(_tex, true) ? _tex.bytes : 0; }

/// @func basis_get_load_time(texture)
/// @returns {Struct} milliseconds: transcode (on another thread), main (work on the game's thread), total (from basis_load to ready, with the waiting between frames)
function basis_get_load_time(_tex) { return __basis_is(_tex, true) ? { transcode: _tex.transcode, main: _tex.spent / 1000, total: _tex.total / 1000 } : undefined; }

/// @func basis_replace_sprites(texture)
/// @desc Gives the sprites of your project their pictures out of this file: every sprite of the file replaces the project's sprite of the same name, everywhere in the game. The project's own can be tiny then. basis_free puts them back.
/// @returns {Real} how many were replaced, or a negative BasisError
function basis_replace_sprites(_tex)
{
    if (!__basis_is(_tex, true)) return global.__basis.code;
    if (array_length(_tex.replaced) > 0) return __basis_bad(BasisError.InvalidArgument, "this was done already");
    for (var _i = 0; _i < array_length(_tex.layout); _i++)
    {
        var _d = _tex.layout[_i], _sprite = asset_get_index(_d.name);
        if (!sprite_exists(_sprite)) continue;
        var _was = __basis_description_of(_sprite), _copy = sprite_duplicate(_sprite);
        if (global.__basis.web) for (var _f = 0; _f < sprite_get_number(_sprite); _f++) __basis_web_share(sprite_get_texture(_sprite, _f), sprite_get_texture(_copy, _f));
        sprite_assign(_sprite, _tex.sprites[$ _d.name]);
        __basis_describe(_sprite, _d);
        array_push(_tex.replaced, { sprite: _sprite, copy: _copy, was: _was });
    }
    return array_length(_tex.replaced);
}

// -------------------------------------------------------------------------------------------------------------- general

/// @func basis_get_info(source)
/// @desc What a file says about itself, without loading it. On HTML5 only from a buffer.
/// @param {String|Id.Buffer} source
/// @returns {Struct} width, height, levels, pictures, source (a BasisSource), block_width, block_height, alpha, srgb, sprites (names). undefined when it can't be read
function basis_get_info(_source)
{
    var _own = is_string(_source), _buffer = _source;
    if (_own)
    {
        if (global.__basis.web) { __basis_bad(BasisError.NotSupported, "on HTML5 basis_get_info needs a buffer"); return undefined; }
        _buffer = __basis_file(_source);
        if (_buffer < 0) return undefined;
    }
    else if (!__basis_buffer(_source)) return undefined;
    var _info = __basis_inspect(_buffer);
    if (_own) buffer_delete(_buffer);
    if (_info.code != BasisError.Ok) { __basis_bad(_info.code, _info.message); return undefined; }
    var _names = [], _layout = __basis_layout(_info.layout);
    for (var _i = 0; _i < array_length(_layout); _i++) array_push(_names, _layout[_i].name);
    return { width: _info.width, height: _info.height, levels: _info.levels, pictures: _info.layers, source: _info.source, block_width: _info.block_width, block_height: _info.block_height, alpha: _info.alpha, srgb: _info.srgb, sprites: _names };
}

/// @func basis_best_format()
/// @desc The format that basis_load picks on this device. It is tried out in the first frames of the game: before that, Rgba.
/// @returns {Real} a BasisFormat
function basis_best_format()
{
    var _f = __basis_formats();
    return _f == undefined ? BasisFormat.Rgba : _f[0];
}

/// @func basis_format_is_supported(format)
/// @returns {Bool} can this device draw it, through GameMaker?
function basis_format_is_supported(_format) { return array_contains(__basis_formats() ?? [BasisFormat.Rgba], _format); }

/// @func basis_format_name(format)
/// @returns {String} "BC7", "ASTC" ...
function basis_format_name(_format)
{
    static _names = ["RGBA", "BC1", "BC3", "BC7", "ETC2", "ASTC"];
    return is_numeric(_format) && _format >= 0 && _format < array_length(_names) ? _names[_format] : "?";
}

/// @func basis_last_error_code()
/// @returns {Real} the BasisError of the last call that failed
function basis_last_error_code() { return global.__basis.code; }

/// @func basis_last_error()
/// @returns {String} what went wrong last
function basis_last_error() { return global.__basis.message; }

/// @func basis_get_error(texture)
/// @returns {String} why this texture failed to load, or ""
function basis_get_error(_tex) { return is_struct(_tex) ? (_tex[$ "message"] ?? "") : "not a texture"; }

/// @func basis_get_version()
function basis_get_version() { return "1.0.0"; }

// ================================================================================================= from here on: inside

/// @ignore
function __basis_bad(_code, _message)
{
    global.__basis.code = _code;
    global.__basis.message = _message;
    return _code;
}

/// @ignore
function __basis_is(_tex, _ready = false)
{
    if (!is_struct(_tex) || _tex[$ "__basis"] != true || _tex.status == BasisStatus.None) { __basis_bad(BasisError.InvalidHandle, "this is not a texture of basis_load, or it was freed"); return false; }
    if (!_ready || _tex.status == BasisStatus.Ready) return true;
    if (_tex.status == BasisStatus.Failed) __basis_bad(_tex.code, _tex.message);
    else __basis_bad(BasisError.NotFinished, "the texture is still loading");
    return false;
}

/// @ignore
function __basis_buffer(_buffer)
{
    if (!is_string(_buffer) && !is_undefined(_buffer) && !is_struct(_buffer) && !is_array(_buffer) && buffer_exists(_buffer)) return true;
    __basis_bad(BasisError.InvalidArgument, "the source is neither a file name nor a buffer");
    return false;
}

/// @ignore
function __basis_file(_name)
{
    if (!file_exists(_name)) return __basis_bad(BasisError.FileNotFound, "file not found: " + _name);
    var _buffer = buffer_load(_name);
    if (_buffer < 0) return __basis_bad(BasisError.FileNotFound, "can't read the file: " + _name);
    return _buffer;
}

/// @ignore
function __basis_new(_source, _callback, _picture)
{
    var _file = is_string(_source);
    if (!_file && !__basis_buffer(_source)) return undefined;
    var _tex =
    {
        __basis: true, number: ++global.__basis.next, status: BasisStatus.Loading, code: BasisError.Ok, message: "", stage: "open",
        source: _source, file: _file, data: _file ? -1 : _source, callback: _callback, picture: _picture, wanted: undefined, mipmaps: true, decode: false, level: 0,
        width: 0, height: 0, full_width: 0, full_height: 0, format: BasisFormat.Rgba, bytes: 0, layout: [], sprites: {}, page: -1, replaced: [],
        job: 0, answer: undefined, group: "", buffer: -1, info: undefined, wait: 0, made: [], started: get_timer(), spent: 0, transcode: 0, total: 0
    };
    array_push(global.__basis.busy, _tex);
    return _tex;
}

/// @ignore
function __basis_inspect(_buffer)
{
    if (global.__basis.web) return json_parse(__basis_web_inspect(buffer_get_address(_buffer), buffer_get_size(_buffer)));
    var _n = __basis_native_inspect(_buffer, buffer_get_size(_buffer));
    return { code: _n.code, message: _n.message, width: _n.width, height: _n.height, levels: _n.levels, layers: _n.layers, source: _n.source, block_width: _n.block_width, block_height: _n.block_height,
        alpha: _n.alpha, srgb: _n.srgb, layout: _n.code == BasisError.Ok ? __basis_native_metadata(_buffer, buffer_get_size(_buffer), "GMBasisTextures") : "" };
}

/// @ignore
/// The sprites that gmbasis wrote into the file. Another program's file has none
function __basis_layout(_text)
{
    var _out = [];
    if (_text == "") return _out;
    try
    {
        var _list = json_parse(_text).sprites;
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _s = _list[_i], _f = _s[10], _frames = [];
            for (var _j = 0; _j + 5 < array_length(_f); _j += 6) array_push(_frames, { x: _f[_j], y: _f[_j + 1], w: _f[_j + 2], h: _f[_j + 3], cut_x: _f[_j + 4], cut_y: _f[_j + 5] });
            if (array_length(_frames) == 0) continue;
            array_push(_out, { name: string(_s[0]), width: _s[1], height: _s[2], origin_x: _s[3], origin_y: _s[4], fps: _s[5], fps_type: _s[6], box: _s[7], kind: _s[8], nine: _s[9], frames: _frames });
        }
    }
    catch (_error) { return []; }
    return _out;
}

/// @ignore
/// Origin, speed, collision box and nine slice
function __basis_describe(_sprite, _d)
{
    sprite_set_offset(_sprite, _d.origin_x, _d.origin_y);
    sprite_set_speed(_sprite, _d.fps, _d.fps_type == 1 ? spritespeed_framespergameframe : spritespeed_framespersecond);
    // A precise mask would need the picture's pixels in the game's memory: it becomes the box
    var _kind = _d.kind == 2 ? bboxkind_ellipse : (_d.kind == 3 ? bboxkind_diamond : bboxkind_rectangular);
    sprite_collision_mask(_sprite, false, bboxmode_manual, _d.box[0], _d.box[1], _d.box[2], _d.box[3], _kind, 0);
    if (is_struct(_d.nine)) sprite_set_nineslice(_sprite, _d.nine);
    else if (is_array(_d.nine) && array_length(_d.nine) == 9)
    {
        var _n = sprite_nineslice_create(), _v = _d.nine;
        _n.enabled = true;
        _n.left = _v[0]; _n.top = _v[1]; _n.right = _v[2]; _n.bottom = _v[3];
        _n.tilemode = [_v[4], _v[5], _v[6], _v[7], _v[8]];
        sprite_set_nineslice(_sprite, _n);
    }
}

/// @ignore
function __basis_description_of(_sprite)
{
    var _nine = sprite_get_nineslice(_sprite);
    return { origin_x: sprite_get_xoffset(_sprite), origin_y: sprite_get_yoffset(_sprite), fps: sprite_get_speed(_sprite), fps_type: sprite_get_speed_type(_sprite) == spritespeed_framespergameframe ? 1 : 0,
        box: [sprite_get_bbox_left(_sprite), sprite_get_bbox_top(_sprite), sprite_get_bbox_right(_sprite), sprite_get_bbox_bottom(_sprite)], kind: 1, nine: is_struct(_nine) ? _nine : [] };
}

/// @ignore
/// HTML5: takes the page away from a sprite's frames, so that deleting the sprite leaves it alone
function __basis_detach(_sprite)
{
    if (!global.__basis.web || !sprite_exists(_sprite)) return;
    for (var _i = 0; _i < sprite_get_number(_sprite); _i++) __basis_web_detach(sprite_get_texture(_sprite, _i));
}

/// @ignore
/// Lets go of everything that a texture holds
function __basis_end(_tex)
{
    var _busy = array_get_index(global.__basis.busy, _tex);
    if (_busy >= 0) array_delete(global.__basis.busy, _busy, 1);
    if (global.__basis.web)
    {
        for (var _i = 0; _i < array_length(_tex.made); _i++) if (sprite_exists(_tex.made[_i])) { __basis_detach(_tex.made[_i]); sprite_delete(_tex.made[_i]); }
        if (_tex.job > 0) __basis_web_drop(_tex.job);
    }
    else
    {
        if (_tex.job > 0) __basis_native_drop(_tex.job);
        if (_tex.group != "") texturegroup_delete(_tex.group);
    }
    if (_tex.buffer >= 0) buffer_delete(_tex.buffer);
    if (_tex.file && _tex.data >= 0) buffer_delete(_tex.data);
    _tex.made = []; _tex.sprites = {}; _tex.page = -1; _tex.job = 0; _tex.group = ""; _tex.buffer = -1; _tex.data = -1; _tex.bytes = 0;
}

/// @ignore
function __basis_fail(_tex, _code, _message)
{
    __basis_end(_tex);
    _tex.status = BasisStatus.Failed;
    _tex.code = _code;
    _tex.message = _message;
    __basis_bad(_code, _message);
    var _callback = _tex.callback;
    if (_callback == undefined) return;
    if (_tex.decode) _callback(-1, 0, 0, _message);
    else _callback(_tex, false);
}

/// @ignore
function __basis_step()
{
    var _g = global.__basis;
    if (_g.formats == undefined && !_g.web) __basis_probe_step();
    var _n = array_length(_g.busy);
    if (_n == 0) return;
    if (!_g.web) __basis_native_frame();
    var _list = [];
    array_copy(_list, 0, _g.busy, 0, _n);
    for (var _i = 0; _i < _n; _i++)
    {
        var _tex = _list[_i], _t = get_timer();
        if (_tex.status != BasisStatus.Loading) continue; // a callback freed it
        // goes on until it has to wait
        for (var _turn = 0; _turn < 8 && _tex.status == BasisStatus.Loading; _turn++) if (!__basis_advance(_tex)) break;
        _tex.spent += get_timer() - _t;
        if (_tex.stage != "done" || _tex.status != BasisStatus.Loading) continue;
        var _at = array_get_index(_g.busy, _tex), _callback = _tex.callback;
        if (_at >= 0) array_delete(_g.busy, _at, 1);
        _tex.total = get_timer() - _tex.started;
        _tex.status = BasisStatus.Ready;
        if (_tex.decode)
        {
            var _pixels = _tex.buffer;
            _tex.buffer = -1;
            __basis_end(_tex);
            _callback(_pixels, _tex.width, _tex.height, "");
        }
        else if (_callback != undefined) _callback(_tex, true);
    }
}

/// @ignore
/// The next step of loading. false = it has to wait for the next frame
function __basis_advance(_tex)
{
    var _web = global.__basis.web, _i, _j, _n, _d;
    switch (_tex.stage)
    {
        case "open":
            if (_tex.file && _web)
            {
                _tex.job = __basis_web_fetch(_tex.source);
                _tex.stage = "fetch";
                return true;
            }
            if (_tex.file)
            {
                _tex.data = __basis_file(_tex.source);
                if (_tex.data < 0) { _tex.data = -1; __basis_fail(_tex, global.__basis.code, global.__basis.message); return false; }
            }
            else if (!buffer_exists(_tex.data)) { __basis_fail(_tex, BasisError.InvalidArgument, "the buffer was deleted before the texture was ready"); return false; }
            _tex.stage = "inspect";
            return true;

        case "fetch":
            var _state = __basis_web_state(_tex.job);
            if (_state == 1) return false;
            if (_state != 2) { __basis_fail(_tex, __basis_web_code(_tex.job), __basis_web_message(_tex.job)); return false; }
            _tex.data = buffer_create(max(1, __basis_web_value(_tex.job, "bytes")), buffer_fixed, 1);
            __basis_web_copy(_tex.job, buffer_get_address(_tex.data));
            __basis_web_drop(_tex.job);
            _tex.job = 0;
            _tex.stage = "inspect";
            return true;

        case "inspect":
            _tex.info = __basis_inspect(_tex.data);
            if (_tex.info.code != BasisError.Ok) { __basis_fail(_tex, _tex.info.code, _tex.info.message); return false; }
            _tex.stage = "choose";
            return true;

        case "choose":
            // In the first frames of the game it isn't known yet what this device can draw
            if (!_tex.decode && __basis_formats() == undefined) return false;
            if (!buffer_exists(_tex.data)) { __basis_fail(_tex, BasisError.InvalidArgument, "the buffer was deleted before the texture was ready"); return false; }
            var _format = _tex.wanted ?? global.__basis.formats[0], _count = _tex.mipmaps && !_tex.decode && __basis_levels(_format) ? 0 : 1;
            if (!_tex.decode && !array_contains(global.__basis.formats, _format)) { __basis_fail(_tex, BasisError.NotSupported, basis_format_name(_format) + " textures don't work on this device"); return false; }
            _tex.format = _format;
            if (_web) _tex.job = __basis_web_start(buffer_get_address(_tex.data), buffer_get_size(_tex.data), _format, _tex.level, _count, _tex.picture, _tex.info.alpha);
            else
            {
                _tex.job = __basis_native_start(_tex.data, buffer_get_size(_tex.data), _format, _tex.decode ? 0 : 1, _tex.level, _count, _tex.picture, method(_tex, function(_job, _code, _message, _bytes, _ms)
                {
                    answer = { code: _code, message: _message, bytes: _bytes, ms: _ms };
                }));
                if (_tex.job <= 0) { var _code = _tex.job; _tex.job = 0; __basis_fail(_tex, _code, __basis_native_error()); return false; }
            }
            if (_tex.file) { buffer_delete(_tex.data); _tex.data = -1; }
            _tex.width = max(1, _tex.info.width >> _tex.level);
            _tex.height = max(1, _tex.info.height >> _tex.level);
            _tex.stage = "work";
            return false;

        case "work":
            if (_web)
            {
                var _s = __basis_web_state(_tex.job);
                if (_s == 1) return false;
                if (_s != 2) { __basis_fail(_tex, __basis_web_code(_tex.job), __basis_web_message(_tex.job)); return false; }
                _tex.bytes = __basis_web_value(_tex.job, "bytes");
                _tex.transcode = __basis_web_value(_tex.job, "time");
                _tex.full_width = __basis_web_value(_tex.job, "width");
                _tex.full_height = __basis_web_value(_tex.job, "height");
            }
            else
            {
                if (_tex.answer == undefined) return false;
                if (_tex.answer.code != BasisError.Ok) { __basis_fail(_tex, _tex.answer.code, _tex.answer.message); return false; }
                _tex.bytes = _tex.answer.bytes;
                _tex.transcode = _tex.answer.ms;
                var _block = _tex.format == BasisFormat.Bc3 || _tex.format == BasisFormat.Bc7 ? 4 : 1;
                _tex.full_width = ceil(_tex.width / _block) * _block;
                _tex.full_height = ceil(_tex.height / _block) * _block;
            }
            if (!_web || _tex.decode)
            {
                _tex.buffer = buffer_create(_tex.bytes, buffer_fixed, 1);
                var _copied = _web ? __basis_web_copy(_tex.job, buffer_get_address(_tex.buffer)) == 1 : __basis_native_take(_tex.job, _tex.buffer) == BasisError.Ok;
                if (!_web) _tex.job = 0;
                if (!_copied) { __basis_fail(_tex, BasisError.OutOfMemory, "the result could not be copied"); return false; }
                buffer_set_used_size(_tex.buffer, _tex.bytes); // the extension's writes don't move it
            }
            if (_tex.decode) { _tex.stage = "done"; return true; }
            _tex.stage = "make";
            return true;

        case "make":
            _tex.layout = __basis_layout(_tex.info.layout);
            if (_web) return __basis_make_web(_tex);
            _tex.bytes -= _tex.format == BasisFormat.Bc7 ? 148 : (_tex.format == BasisFormat.Bc3 ? 128 : 16); // the file's header
            _tex.group = "__basis_" + string(_tex.number);
            __basis_make_group(_tex.group, _tex.buffer, _tex.layout, _tex.width, _tex.height);
            _tex.page = asset_get_index(_tex.group + "_page");
            if (!sprite_exists(_tex.page)) { __basis_fail(_tex, BasisError.LoadFailed, "GameMaker did not take the texture"); return false; }
            for (_i = 0; _i < array_length(_tex.layout); _i++) _tex.sprites[$ _tex.layout[_i].name] = asset_get_index(_tex.group + "_" + string(_i));
            _tex.wait = 0;
            _tex.stage = "group";
            return false;

        case "group":
            if (texturegroup_get_status(_tex.group) != texturegroup_status_fetched)
            {
                if (++_tex.wait > 600) __basis_fail(_tex, BasisError.LoadFailed, "GameMaker did not take the texture");
                return false;
            }
            for (_i = 0; _i < array_length(_tex.layout); _i++) __basis_describe(_tex.sprites[$ _tex.layout[_i].name], _tex.layout[_i]);
            _tex.stage = "done";
            return true;

        case "web":
            // sprite_add's empty pictures come one after the other
            _n = array_length(_tex.made);
            while (_tex.wait < _n && sprite_get_width(_tex.made[_tex.wait]) == _tex.layout[_tex.wait].width) _tex.wait++;
            if (_tex.wait < _n)
            {
                if (get_timer() - _tex.started > 60000000) __basis_fail(_tex, BasisError.LoadFailed, "the browser did not make the sprites");
                return false;
            }
            for (_i = 0; _i < _n; _i++)
            {
                _d = _tex.layout[_i];
                var _sprite = _tex.made[_i];
                for (_j = 0; _j < array_length(_d.frames); _j++)
                {
                    var _f = _d.frames[_j];
                    // _j * width: where the empty picture has this frame
                    if (__basis_web_point(sprite_get_texture(_sprite, _j), _tex.job, _j * _d.width, _f.x, _f.y, _f.w, _f.h, _f.cut_x, _f.cut_y, _d.width, _d.height) == 1) continue;
                    __basis_fail(_tex, BasisError.NotSupported, "this version of GameMaker's web runner is not known");
                    return false;
                }
                __basis_describe(_sprite, _d);
            }
            array_pop(_tex.layout);
            _tex.page = _tex.made[_n - 1];
            for (_i = 0; _i < array_length(_tex.layout); _i++) _tex.sprites[$ _tex.layout[_i].name] = _tex.made[_i];
            _tex.stage = "done";
            return true;
    }
    return false;
}

/// @ignore
/// Does GameMaker use the smaller levels of a file here? Where it doesn't, they are left out
function __basis_levels(_format) { return global.__basis.web || (os_type == os_windows && _format != BasisFormat.Rgba); }

/// @ignore
function __basis_make_group(_group, _buffer, _layout, _width, _height)
{
    var _sprites = {};
    for (var _i = 0; _i < array_length(_layout); _i++)
    {
        var _d = _layout[_i], _frames = [];
        for (var _j = 0; _j < array_length(_d.frames); _j++)
        {
            var _f = _d.frames[_j];
            array_push(_frames, { x: _f.x, y: _f.y, w: _f.w, h: _f.h, x_offset: _f.cut_x, y_offset: _f.cut_y, crop_width: _f.w, crop_height: _f.h, original_width: _d.width, original_height: _d.height, tp: 0 });
        }
        _sprites[$ _group + "_" + string(_i)] = { width: _d.width, height: _d.height, frames: _frames };
    }
    _sprites[$ _group + "_page"] = { width: _width, height: _height, frames: [{ x: 0, y: 0, w: _width, h: _height }] };
    texturegroup_add(_group, _buffer, { sprites: _sprites });
    texturegroup_load(_group, true);
}

/// @ignore
function __basis_make_web(_tex)
{
    if (__basis_web_page(_tex.job) != 1) { __basis_fail(_tex, BasisError.LoadFailed, "there is no WebGL"); return false; }
    // The page itself is one more sprite, the last one
    array_push(_tex.layout, { name: "", width: _tex.width, height: _tex.height, origin_x: 0, origin_y: 0, fps: 30, fps_type: 0, box: [0, 0, _tex.width - 1, _tex.height - 1], kind: 1, nine: [],
        frames: [{ x: 0, y: 0, w: _tex.width, h: _tex.height, cut_x: 0, cut_y: 0 }] });
    for (var _i = 0; _i < array_length(_tex.layout); _i++)
    {
        var _d = _tex.layout[_i], _n = array_length(_d.frames);
        array_push(_tex.made, sprite_add(__basis_web_empty(_d.width * _n, _d.height), _n, false, false, 0, 0));
    }
    _tex.wait = 0;
    _tex.stage = "web";
    return false;
}

// ----------------------------------------------------------------------------- what can this device draw? (not on HTML5)
// A runner that doesn't take a format draws black or rubbish, and says nothing. So a small known picture in each format that
// could work is drawn once, in the first frames of the game, and its pixels are read back.

/// @ignore
function __basis_formats()
{
    var _g = global.__basis;
    if (_g.formats == undefined && _g.web)
    {
        _g.formats = [];
        var _list = string_split(__basis_web_formats(), ",", true);
        for (var _i = 0; _i < array_length(_list); _i++) array_push(_g.formats, real(_list[_i]));
        if (array_length(_g.formats) == 0) _g.formats = [BasisFormat.Rgba];
    }
    return _g.formats;
}

/// @ignore
function __basis_probe_step()
{
    var _g = global.__basis;
    if (_g.probe == undefined)
    {
        // Only what is known to be harmless: GameMaker's Windows runner freezes on DXT1
        var _try = [];
        switch (os_type)
        {
            case os_windows: _try = [BasisFormat.Bc7, BasisFormat.Bc3]; break;
            case os_macosx: _try = [BasisFormat.Bc3]; break;
            case os_android: case os_ios: case os_tvos: _try = [BasisFormat.Astc]; break;
        }
        _g.probe = { list: _try, at: -1, good: [], group: "", buffer: -1, wait: 0 };
        return;
    }
    var _p = _g.probe;
    if (_p.at >= 0)
    {
        if (texturegroup_get_status(_p.group) != texturegroup_status_fetched && ++_p.wait < 300) return;
        if (__basis_probe_look(_p.group)) array_push(_p.good, _p.list[_p.at]);
        texturegroup_delete(_p.group);
        buffer_delete(_p.buffer);
    }
    if (++_p.at >= array_length(_p.list))
    {
        array_push(_p.good, BasisFormat.Rgba);
        _g.formats = _p.good;
        _g.probe = undefined;
        return;
    }
    _p.buffer = __basis_probe_picture(_p.list[_p.at]);
    _p.group = "__basis_probe_" + string(_p.at);
    _p.wait = 0;
    __basis_make_group(_p.group, _p.buffer, [], 16, 16);
}

/// @ignore
/// 16 x 16 pixels: red, half-clear green, blue, and white that is a quarter visible
function __basis_probe_picture(_format)
{
    var _colours = [[255, 0, 0, 255], [0, 255, 0, 128], [0, 0, 255, 255], [255, 255, 255, 64]];
    var _head = _format == BasisFormat.Bc7 ? 148 : (_format == BasisFormat.Bc3 ? 128 : 16);
    var _b = buffer_create(_head + 256, buffer_fixed, 1), _k, _j;
    buffer_fill(_b, 0, buffer_u8, 0, _head + 256);
    if (_format == BasisFormat.Astc)
    {
        buffer_poke(_b, 0, buffer_u32, 0x5CA1AB13);
        buffer_poke(_b, 4, buffer_u8, 4); buffer_poke(_b, 5, buffer_u8, 4); buffer_poke(_b, 6, buffer_u8, 1);
        buffer_poke(_b, 7, buffer_u8, 16); buffer_poke(_b, 10, buffer_u8, 16); buffer_poke(_b, 13, buffer_u8, 1);
    }
    else
    {
        buffer_poke(_b, 0, buffer_u32, 0x20534444); buffer_poke(_b, 4, buffer_u32, 124); buffer_poke(_b, 8, buffer_u32, 0x81007);
        buffer_poke(_b, 12, buffer_u32, 16); buffer_poke(_b, 16, buffer_u32, 16); buffer_poke(_b, 20, buffer_u32, 256); buffer_poke(_b, 28, buffer_u32, 1);
        buffer_poke(_b, 76, buffer_u32, 32); buffer_poke(_b, 80, buffer_u32, 4); buffer_poke(_b, 84, buffer_u32, _format == BasisFormat.Bc7 ? 0x30315844 : 0x35545844);
        buffer_poke(_b, 108, buffer_u32, 0x1000);
        if (_format == BasisFormat.Bc7) { buffer_poke(_b, 128, buffer_u32, 98); buffer_poke(_b, 132, buffer_u32, 3); buffer_poke(_b, 140, buffer_u32, 1); }
    }
    for (var _i = 0; _i < 16; _i++)
    {
        var _c = _colours[((_i >> 3) << 1) | ((_i >> 1) & 1)], _at = _head + _i * 16;
        if (_format == BasisFormat.Astc)
        {
            // a block of one colour
            buffer_poke(_b, _at, buffer_u16, 0xFDFC); buffer_poke(_b, _at + 2, buffer_u16, 0xFFFF); buffer_poke(_b, _at + 4, buffer_u32, 0xFFFFFFFF);
            for (_k = 0; _k < 4; _k++) buffer_poke(_b, _at + 8 + _k * 2, buffer_u16, _c[_k] * 257);
        }
        else if (_format == BasisFormat.Bc3)
        {
            var _v = ((_c[0] >> 3) << 11) | ((_c[1] >> 2) << 5) | (_c[2] >> 3);
            buffer_poke(_b, _at, buffer_u8, _c[3]); buffer_poke(_b, _at + 1, buffer_u8, _c[3]);
            buffer_poke(_b, _at + 8, buffer_u16, _v); buffer_poke(_b, _at + 10, buffer_u16, _v);
        }
        else
        {
            // BC7 mode 5: a bit at place 5, then twice 7 bits of red, green and blue, then twice 8 bits of alpha
            var _place = 8;
            buffer_poke(_b, _at, buffer_u8, 32);
            for (_k = 0; _k < 8; _k++)
            {
                var _bits = _k < 6 ? 7 : 8, _value = _k < 6 ? _c[_k div 2] >> 1 : _c[3];
                for (_j = 0; _j < _bits; _j++)
                {
                    var _byte = _at + (_place >> 3);
                    if ((_value >> _j) & 1) buffer_poke(_b, _byte, buffer_u8, buffer_peek(_b, _byte, buffer_u8) | (1 << (_place & 7)));
                    _place++;
                }
            }
        }
    }
    return _b;
}

/// @ignore
function __basis_probe_look(_group)
{
    var _sprite = asset_get_index(_group + "_page");
    if (!sprite_exists(_sprite)) return false;
    var _surface = surface_create(16, 16);
    if (!surface_exists(_surface)) return false;
    var _shader = shader_current(), _matrix = matrix_get(matrix_world);
    if (_shader != -1) shader_reset();
    matrix_set(matrix_world, matrix_build_identity());
    surface_set_target(_surface);
    draw_clear_alpha(c_black, 0);
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_texfilter(false);
    gpu_set_ztestenable(false);
    gpu_set_cullmode(cull_noculling);
    gpu_set_alphatestenable(false);
    gpu_set_colorwriteenable(true, true, true, true);
    gpu_set_fog(false, 0, 0, 1);
    draw_sprite_ext(_sprite, 0, 0, 0, 1, 1, 0, c_white, 1);
    gpu_pop_state();
    surface_reset_target();
    matrix_set(matrix_world, _matrix);
    if (_shader != -1) shader_set(_shader);
    var _pixels = buffer_create(1024, buffer_fixed, 1), _good = true, _want = [255, 0, 0, 255, 0, 255, 0, 128, 0, 0, 255, 255, 255, 255, 255, 64];
    buffer_get_surface(_pixels, _surface, 0);
    surface_free(_surface);
    for (var _i = 0; _i < 4; _i++)
    {
        var _at = ((_i >> 1) * 8 + 4) * 64 + ((_i & 1) * 8 + 4) * 4;
        for (var _k = 0; _k < 4; _k++) if (abs(buffer_peek(_pixels, _at + _k, buffer_u8) - _want[_i * 4 + _k]) > 12) _good = false;
    }
    buffer_delete(_pixels);
    return _good;
}
