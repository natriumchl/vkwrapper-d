module vkwrapper.console;
import core.interpolation;
import core.stdc.stdio : fprintf, snprintf, stderr, stdout;
import erupted;

enum LogTypes {
    Error,
    Warn,
    Info,
}

void log(LogTypes lt, Args...)(Args args) @nogc nothrow
{
    enum size_t bufSize = 1024;
    enum size_t maxLen = 1023;
    char[bufSize] buf = void;
    size_t pos = 0;

    void append(const(char)[] s) @nogc nothrow
    {
        if (pos >= maxLen) return;
        size_t space = maxLen - pos;
        size_t len = s.length < space ? s.length : space;
        buf[pos .. pos + len] = s[0 .. len];
        pos += len;
    }

    void appendFmt(T)(const(char)* fmt, T val) @nogc nothrow
    {
        if (pos >= maxLen) return;
        size_t space = maxLen - pos;
        int n = snprintf(buf.ptr + pos, space + 1, fmt, val);
        if (n > 0)
        {
            pos += (cast(size_t) n < space) ? cast(size_t) n : space;
        }
    }

    // Prefix
    static if (lt == LogTypes.Error)
        append("[ERROR] ");
    else static if (lt == LogTypes.Warn)
        append("[WARN]  ");
    else
        append("[INFO]  ");

    // Curly braces give each static foreach iteration its own isolated scope
    static foreach (arg; args)
    {{
        alias T = typeof(arg);
        static if (is(T == InterpolationHeader) || 
                   is(T == InterpolationFooter) || 
                   is(T : InterpolatedExpression!expr, string expr))
        {
            // Skip interpolation metadata
        }
        else static if (is(T : InterpolatedLiteral!lit, string lit))
        {
            append(lit);
        }
        else static if (is(T : const(char)[]))
        {
            append(arg);
        }
        else static if (is(T : const(char)*))
        {
            if (arg !is null)
                appendFmt("%s", arg);
        }
        else static if (is(T == bool))
        {
            append(arg ? "true" : "false");
        }
        else static if (is(T == enum) || is(T : long))
        {
            appendFmt("%lld", cast(long) arg);
        }
        else static if (is(T : double))
        {
            appendFmt("%g", cast(double) arg);
        }
        else static if (is(T : const(void)*))
        {
            appendFmt("%p", arg);
        }
        else
        {
            static assert(false, "Unsupported type in log: " ~ T.stringof);
        }
    }}

    buf[pos] = '\0';

    static if (lt == LogTypes.Error)
        fprintf(stderr, "%s\n", buf.ptr);
    else
        fprintf(stdout, "%s\n", buf.ptr);
}

extern(System) VkBool32 vkwDebugCallback(
    VkDebugUtilsMessageSeverityFlagBitsEXT messageSeverity,
    VkDebugUtilsMessageTypeFlagsEXT messageType,
    const(VkDebugUtilsMessengerCallbackDataEXT)* pCallbackData,
    void* pUserData
) nothrow @nogc {
    const(char)* msg = (pCallbackData !is null && pCallbackData.pMessage !is null) 
        ? pCallbackData.pMessage 
        : "No message";

    if (messageSeverity & VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT)
        log!(LogTypes.Error)(i"Vulkan Validation: $(msg)");
    else if (messageSeverity & VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT)
        log!(LogTypes.Warn)(i"Vulkan Validation: $(msg)");
    else
        log!(LogTypes.Info)(i"Vulkan Validation: $(msg)");

    return VK_FALSE;
}
