// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum BasisFormat
{
    Rgba = 0,
    Bc1 = 1,
    Bc3 = 2,
    Bc7 = 3,
    Etc2 = 4,
    Astc = 5
}

enum BasisSource
{
    Etc1s = 0,
    Uastc = 1,
    Xuastc = 2,
    Astc = 3,
    Xubc7 = 4,
    Hdr = 5
}

enum BasisError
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
}

enum BasisStatus
{
    None = 0,
    Loading = 1,
    Ready = 2,
    Failed = 3
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.BasisNativeInfo}
 */
function BasisNativeInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3496009770;

    self.code = undefined;
    self.message = undefined;
    self.width = undefined;
    self.height = undefined;
    self.levels = undefined;
    self.layers = undefined;
    self.source = undefined;
    self.block_width = undefined;
    self.block_height = undefined;
    self.alpha = undefined;
    self.srgb = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __BasisNativeInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.BasisNativeInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __BasisNativeInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: code, type: Float64
        if (!is_numeric(self.code)) show_error($"{_where} :: self.code expected number", true);
        buffer_write(_buffer, buffer_f64, self.code);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: width, type: Float64
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_f64, self.width);

        // field: height, type: Float64
        if (!is_numeric(self.height)) show_error($"{_where} :: self.height expected number", true);
        buffer_write(_buffer, buffer_f64, self.height);

        // field: levels, type: Float64
        if (!is_numeric(self.levels)) show_error($"{_where} :: self.levels expected number", true);
        buffer_write(_buffer, buffer_f64, self.levels);

        // field: layers, type: Float64
        if (!is_numeric(self.layers)) show_error($"{_where} :: self.layers expected number", true);
        buffer_write(_buffer, buffer_f64, self.layers);

        // field: source, type: Float64
        if (!is_numeric(self.source)) show_error($"{_where} :: self.source expected number", true);
        buffer_write(_buffer, buffer_f64, self.source);

        // field: block_width, type: Float64
        if (!is_numeric(self.block_width)) show_error($"{_where} :: self.block_width expected number", true);
        buffer_write(_buffer, buffer_f64, self.block_width);

        // field: block_height, type: Float64
        if (!is_numeric(self.block_height)) show_error($"{_where} :: self.block_height expected number", true);
        buffer_write(_buffer, buffer_f64, self.block_height);

        // field: alpha, type: Bool
        if (!is_bool(self.alpha)) show_error($"{_where} :: self.alpha expected bool", true);
        buffer_write(_buffer, buffer_bool, self.alpha);

        // field: srgb, type: Bool
        if (!is_bool(self.srgb)) show_error($"{_where} :: self.srgb expected bool", true);
        buffer_write(_buffer, buffer_bool, self.srgb);

    }
}

/**
 * @func __BasisNativeInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.BasisNativeInfo}
 * @ignore
 */
function __BasisNativeInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new BasisNativeInfo();
    with (_inst)
    {
        // field: code, type: Float64
        self.code = buffer_read(_buffer, buffer_f64);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: width, type: Float64
        self.width = buffer_read(_buffer, buffer_f64);

        // field: height, type: Float64
        self.height = buffer_read(_buffer, buffer_f64);

        // field: levels, type: Float64
        self.levels = buffer_read(_buffer, buffer_f64);

        // field: layers, type: Float64
        self.layers = buffer_read(_buffer, buffer_f64);

        // field: source, type: Float64
        self.source = buffer_read(_buffer, buffer_f64);

        // field: block_width, type: Float64
        self.block_width = buffer_read(_buffer, buffer_f64);

        // field: block_height, type: Float64
        self.block_height = buffer_read(_buffer, buffer_f64);

        // field: alpha, type: Bool
        self.alpha = bool(buffer_read(_buffer, buffer_bool));

        // field: srgb, type: Bool
        self.srgb = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function __basis_native_version (no wrapper is required)


// Skipping function __basis_native_error (no wrapper is required)


/**
 * @param {Id.Buffer} _data
 * @param {Real} _size
 * @returns {Struct.BasisNativeInfo}
 */
function __basis_native_inspect(_data, _size)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _data, type: Buffer
    if (!buffer_exists(_data)) show_error($"{_GMFUNCTION_} :: _data expected Id.Buffer", true);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    __GMBasisTextures_queue_buffer(buffer_get_address(_data), buffer_get_size(_data));
    var __return_value__ = ____basis_native_inspect(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __BasisNativeInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Id.Buffer} _data
 * @param {Real} _size
 * @param {String} _key
 * @returns {String}
 */
function __basis_native_metadata(_data, _size, _key)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _data, type: Buffer
    if (!buffer_exists(_data)) show_error($"{_GMFUNCTION_} :: _data expected Id.Buffer", true);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    // param: _key, type: String
    if (!is_string(_key)) show_error($"{_GMFUNCTION_} :: _key expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_key));
    buffer_write(__args_buffer__, buffer_string, _key);

    __GMBasisTextures_queue_buffer(buffer_get_address(_data), buffer_get_size(_data));
    var __return_value__ = ____basis_native_metadata(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _data
 * @param {Real} _size
 * @param {Real} _format
 * @param {Real} _container
 * @param {Real} _first
 * @param {Real} _count
 * @param {Real} _layer
 * @returns {Real}
 */
function __basis_native_size(_data, _size, _format, _container, _first, _count, _layer)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _data, type: Buffer
    if (!buffer_exists(_data)) show_error($"{_GMFUNCTION_} :: _data expected Id.Buffer", true);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    // param: _format, type: Float64
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _format);

    // param: _container, type: Float64
    if (!is_numeric(_container)) show_error($"{_GMFUNCTION_} :: _container expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _container);

    // param: _first, type: Float64
    if (!is_numeric(_first)) show_error($"{_GMFUNCTION_} :: _first expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _first);

    // param: _count, type: Float64
    if (!is_numeric(_count)) show_error($"{_GMFUNCTION_} :: _count expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _count);

    // param: _layer, type: Float64
    if (!is_numeric(_layer)) show_error($"{_GMFUNCTION_} :: _layer expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _layer);

    __GMBasisTextures_queue_buffer(buffer_get_address(_data), buffer_get_size(_data));
    var __return_value__ = ____basis_native_size(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _data
 * @param {Real} _size
 * @param {Real} _format
 * @param {Real} _container
 * @param {Real} _first
 * @param {Real} _count
 * @param {Real} _layer
 * @param {Id.Buffer} _destination
 * @returns {Real}
 */
function __basis_native_decode(_data, _size, _format, _container, _first, _count, _layer, _destination)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _data, type: Buffer
    if (!buffer_exists(_data)) show_error($"{_GMFUNCTION_} :: _data expected Id.Buffer", true);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    // param: _format, type: Float64
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _format);

    // param: _container, type: Float64
    if (!is_numeric(_container)) show_error($"{_GMFUNCTION_} :: _container expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _container);

    // param: _first, type: Float64
    if (!is_numeric(_first)) show_error($"{_GMFUNCTION_} :: _first expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _first);

    // param: _count, type: Float64
    if (!is_numeric(_count)) show_error($"{_GMFUNCTION_} :: _count expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _count);

    // param: _layer, type: Float64
    if (!is_numeric(_layer)) show_error($"{_GMFUNCTION_} :: _layer expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _layer);

    // param: _destination, type: Buffer
    if (!buffer_exists(_destination)) show_error($"{_GMFUNCTION_} :: _destination expected Id.Buffer", true);

    __GMBasisTextures_queue_buffer(buffer_get_address(_data), buffer_get_size(_data));
    __GMBasisTextures_queue_buffer(buffer_get_address(_destination), buffer_get_size(_destination));
    var __return_value__ = ____basis_native_decode(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _data
 * @param {Real} _size
 * @param {Real} _format
 * @param {Real} _container
 * @param {Real} _first
 * @param {Real} _count
 * @param {Real} _layer
 * @param {Function} _callback
 * @returns {Real}
 */
function __basis_native_start(_data, _size, _format, _container, _first, _count, _layer, _callback)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMBasisTextures_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _data, type: Buffer
    if (!buffer_exists(_data)) show_error($"{_GMFUNCTION_} :: _data expected Id.Buffer", true);

    // param: _size, type: Float64
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _size);

    // param: _format, type: Float64
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _format);

    // param: _container, type: Float64
    if (!is_numeric(_container)) show_error($"{_GMFUNCTION_} :: _container expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _container);

    // param: _first, type: Float64
    if (!is_numeric(_first)) show_error($"{_GMFUNCTION_} :: _first expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _first);

    // param: _count, type: Float64
    if (!is_numeric(_count)) show_error($"{_GMFUNCTION_} :: _count expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _count);

    // param: _layer, type: Float64
    if (!is_numeric(_layer)) show_error($"{_GMFUNCTION_} :: _layer expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _layer);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    __GMBasisTextures_queue_buffer(buffer_get_address(_data), buffer_get_size(_data));
    var __return_value__ = ____basis_native_start(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _job
 * @param {Id.Buffer} _destination
 * @returns {Real}
 */
function __basis_native_take(_job, _destination)
{
    var __available__ = __GMBasisTextures_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _job, type: Float64
    if (!is_numeric(_job)) show_error($"{_GMFUNCTION_} :: _job expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _job);

    // param: _destination, type: Buffer
    if (!buffer_exists(_destination)) show_error($"{_GMFUNCTION_} :: _destination expected Id.Buffer", true);

    __GMBasisTextures_queue_buffer(buffer_get_address(_destination), buffer_get_size(_destination));
    var __return_value__ = ____basis_native_take(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __basis_native_drop (no wrapper is required)


// Skipping function __basis_native_frame (no wrapper is required)


// Skipping function __basis_native_shutdown (no wrapper is required)


/// @ignore
function __GMBasisTextures_get_decoders()
{
    static __decoders__ = [
        __BasisNativeInfo_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMBasisTextures_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(function(_buffer, _size) {
        // tools/patch_callbacks_web.py
        var _n = __GMBasisTextures_invocation_handler(_buffer, _size);
        if (_n > 0 && os_browser != browser_not_a_browser)
        {
            var _b = __ext_core_get_async_buffer(); // writes "undefined" over the first byte
            buffer_set_used_size(_b, _n);
            buffer_poke(_b, 0, buffer_u8, EXT_CORE_GM_TYPE_ARRAY);
        }
        return _n;
    }, __GMBasisTextures_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMBasisTextures_is_available()
{
    static __available__ = extension_exists("GMBasisTextures");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export BasisFormat, BasisSource, BasisError, BasisStatus, BasisNativeInfo, __basis_native_inspect, __basis_native_metadata, __basis_native_size, __basis_native_decode, __basis_native_start, __basis_native_take
