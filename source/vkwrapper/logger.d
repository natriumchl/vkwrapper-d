module vkwrapper.logger;
import erupted;
import core.stdc.stdio;

extern(System) VkBool32 vkwDebugCallback(
    VkDebugUtilsMessageSeverityFlagBitsEXT messageSeverity,
    VkDebugUtilsMessageTypeFlagsEXT messageType,
    const(VkDebugUtilsMessengerCallbackDataEXT)* pCallbackData,
    void* pUserData
) nothrow @nogc {
    printf("Vulkan Validation: %s\n", pCallbackData.pMessage);
    return VK_FALSE;
}
