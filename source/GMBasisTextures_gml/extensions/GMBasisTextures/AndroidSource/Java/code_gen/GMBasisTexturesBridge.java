package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMBasisTexturesBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMBasisTextures");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMBasisTextures_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMBasisTextures_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI____basis_native_version();
    public static native String __EXT_JNI____basis_native_error();
    public static native double __EXT_JNI____basis_native_inspect(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native String __EXT_JNI____basis_native_metadata(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____basis_native_size(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____basis_native_decode(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____basis_native_start(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____basis_native_take(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____basis_native_drop(double job);
    public static native double __EXT_JNI____basis_native_frame();
    public static native double __EXT_JNI____basis_native_shutdown();
}