module vkwrapper.destructor;

import vkwrapper.vma;
import vkwrapper.duolib;
import vkwrapper.frame;
import vkwrapper.swapchain;

struct VkwDestructorInfo {
    VkInstance destroyInfoVkInstance;
    VmaAllocator destroyInfoAllocator;
    VkSurfaceKHR destroyInfoSurface;
    VkDevice destroyInfoDevice;

    // Optional higher-level resources. When provided, they are torn down
    // before the device and allocator.
    VkwFrameContext* destroyInfoFrames;
    VkwCreateSwapchainReturn* destroyInfoSwapchain;
}

void destroy(ref VkwDestructorInfo di) {
    if (di.destroyInfoFrames !is null) {
        vkwDestroyFrames(*di.destroyInfoFrames);
        di.destroyInfoFrames = null;
    }

    if (di.destroyInfoSwapchain !is null) {
        vkwDestroySwapchain(di.destroyInfoDevice, *di.destroyInfoSwapchain);
        di.destroyInfoSwapchain = null;
    }

    if (di.destroyInfoAllocator !is null) {
        vmaDestroyAllocator(di.destroyInfoAllocator);
        di.destroyInfoAllocator = null;
    }

    if (di.destroyInfoDevice !is null) {
        vkDestroyDevice(di.destroyInfoDevice, null);
        di.destroyInfoDevice = null;
    }

    if (di.destroyInfoSurface !is null && di.destroyInfoVkInstance !is null) {
        vkDestroySurfaceKHR(di.destroyInfoVkInstance, di.destroyInfoSurface, null);
        di.destroyInfoSurface = null;
    }

    if (di.destroyInfoVkInstance !is null) {
        vkDestroyInstance(di.destroyInfoVkInstance, null);
        di.destroyInfoVkInstance = null;
    }
}
