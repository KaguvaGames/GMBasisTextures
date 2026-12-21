package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMBasisTexturesBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMBasisTexturesInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMBasisTextures_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMBasisTextures_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMBasisTextures_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMBasisTextures_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE____basis_native_version()
    {
        return __EXT_JNI____basis_native_version();
    }
    public String __EXT_NATIVE____basis_native_error()
    {
        return __EXT_JNI____basis_native_error();
    }
    public double __EXT_NATIVE____basis_native_inspect(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI____basis_native_inspect(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
    public String __EXT_NATIVE____basis_native_metadata(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____basis_native_metadata(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____basis_native_size(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____basis_native_size(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____basis_native_decode(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____basis_native_decode(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____basis_native_start(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____basis_native_start(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____basis_native_take(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI____basis_native_take(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE____basis_native_drop(double job)
    {
        return __EXT_JNI____basis_native_drop(job);
    }
    public double __EXT_NATIVE____basis_native_frame()
    {
        return __EXT_JNI____basis_native_frame();
    }
    public double __EXT_NATIVE____basis_native_shutdown()
    {
        return __EXT_JNI____basis_native_shutdown();
    }
}