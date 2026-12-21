// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class BasisFormat : std::int32_t
    {
        Rgba = 0,
        Bc1 = 1,
        Bc3 = 2,
        Bc7 = 3,
        Etc2 = 4,
        Astc = 5
    };

    enum class BasisSource : std::int32_t
    {
        Etc1s = 0,
        Uastc = 1,
        Xuastc = 2,
        Astc = 3,
        Xubc7 = 4,
        Hdr = 5
    };

    enum class BasisError : std::int32_t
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

    enum class BasisStatus : std::int32_t
    {
        None = 0,
        Loading = 1,
        Ready = 2,
        Failed = 3
    };

}


namespace gm_structs
{
    struct BasisNativeInfo;

    struct BasisNativeInfo
    {
        double code;
        std::string message;
        double width;
        double height;
        double levels;
        double layers;
        double source;
        double block_width;
        double block_height;
        bool alpha;
        bool srgb;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::BasisNativeInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::BasisNativeInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.code);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.height);
        gm::wire::codec::writeValue(_buf, obj.levels);
        gm::wire::codec::writeValue(_buf, obj.layers);
        gm::wire::codec::writeValue(_buf, obj.source);
        gm::wire::codec::writeValue(_buf, obj.block_width);
        gm::wire::codec::writeValue(_buf, obj.block_height);
        gm::wire::codec::writeValue(_buf, obj.alpha);
        gm::wire::codec::writeValue(_buf, obj.srgb);
    }

    template<>
    inline gm_structs::BasisNativeInfo readValue<gm_structs::BasisNativeInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::BasisNativeInfo obj;
        obj.code = gm::wire::codec::readValue<double>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.width = gm::wire::codec::readValue<double>(_buf);
        obj.height = gm::wire::codec::readValue<double>(_buf);
        obj.levels = gm::wire::codec::readValue<double>(_buf);
        obj.layers = gm::wire::codec::readValue<double>(_buf);
        obj.source = gm::wire::codec::readValue<double>(_buf);
        obj.block_width = gm::wire::codec::readValue<double>(_buf);
        obj.block_height = gm::wire::codec::readValue<double>(_buf);
        obj.alpha = gm::wire::codec::readValue<bool>(_buf);
        obj.srgb = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::BasisNativeInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

}

std::string __basis_native_version();
std::string __basis_native_error();
gm_structs::BasisNativeInfo __basis_native_inspect(gm::wire::GMBuffer data, double size);
std::string __basis_native_metadata(gm::wire::GMBuffer data, double size, std::string_view key);
double __basis_native_size(gm::wire::GMBuffer data, double size, double format, double container, double first, double count, double layer);
double __basis_native_decode(gm::wire::GMBuffer data, double size, double format, double container, double first, double count, double layer, gm::wire::GMBuffer destination);
double __basis_native_start(gm::wire::GMBuffer data, double size, double format, double container, double first, double count, double layer, const gm::wire::GMFunction& callback);
double __basis_native_take(double job, gm::wire::GMBuffer destination);
double __basis_native_drop(double job);
double __basis_native_frame();
void __basis_native_shutdown();
