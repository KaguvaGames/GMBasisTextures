/**
 * @function_partial __basis_native_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial __basis_native_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial __basis_native_inspect
 * @param {Buffer} data
 * @param {Real} size
 * @returns {Struct.BasisNativeInfo}
 * @function_end
 */

/**
 * @function_partial __basis_native_metadata
 * @param {Buffer} data
 * @param {Real} size
 * @param {String} key
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial __basis_native_size
 * @param {Buffer} data
 * @param {Real} size
 * @param {Real} format
 * @param {Real} container
 * @param {Real} first
 * @param {Real} count
 * @param {Real} layer
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_decode
 * @param {Buffer} data
 * @param {Real} size
 * @param {Real} format
 * @param {Real} container
 * @param {Real} first
 * @param {Real} count
 * @param {Real} layer
 * @param {Buffer} destination
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_start
 * @param {Buffer} data
 * @param {Real} size
 * @param {Real} format
 * @param {Real} container
 * @param {Real} first
 * @param {Real} count
 * @param {Real} layer
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_take
 * @param {Real} job
 * @param {Buffer} destination
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_drop
 * @param {Real} job
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_frame
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __basis_native_shutdown
 * @function_end
 */

/**
 * @struct_partial BasisNativeInfo
 * @member {Real} code
 * @member {String} message
 * @member {Real} width
 * @member {Real} height
 * @member {Real} levels
 * @member {Real} layers
 * @member {Real} source
 * @member {Real} block_width
 * @member {Real} block_height
 * @member {Bool} alpha
 * @member {Bool} srgb
 * @struct_end
 */

/**
 * @enum_partial BasisFormat
 * @member Rgba
 * @member Bc1
 * @member Bc3
 * @member Bc7
 * @member Etc2
 * @member Astc
 * @enum_end
 */

/**
 * @enum_partial BasisSource
 * @member Etc1s
 * @member Uastc
 * @member Xuastc
 * @member Astc
 * @member Xubc7
 * @member Hdr
 * @enum_end
 */

/**
 * @enum_partial BasisError
 * @member Ok
 * @member InvalidHandle
 * @member InvalidArgument
 * @member OutOfMemory
 * @member NotFinished
 * @member NotSupported
 * @member FileNotFound
 * @member DamagedData
 * @member BufferTooSmall
 * @member Cancelled
 * @member LoadFailed
 * @enum_end
 */

/**
 * @enum_partial BasisStatus
 * @member None
 * @member Loading
 * @member Ready
 * @member Failed
 * @enum_end
 */

