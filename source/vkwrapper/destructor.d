module vkwrapper.destructor;

import vkwrapper.vma;
import vkwrapper.duolib;

struct VkwDestructorInfo {
    VkInstance destroyInfoVkInstance;
    VmaAllocator destroyInfoAllocator;
    VkSurfaceKHR destroyInfoSurface;
    VkDevice destroyInfoDevice;
}

void destroy(ref VkwDestructorInfo di) {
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
