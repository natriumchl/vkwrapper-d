// Vulkan Memory Allocator implementation unit.
// Compiled by dub as C++ and linked into the D application.
// Vulkan functions are resolved through the function pointers provided in
// VmaAllocatorCreateInfo::pVulkanFunctions, so no static libvulkan dependency
// is required.

#define VMA_STATIC_VULKAN_FUNCTIONS 0
#define VMA_DYNAMIC_VULKAN_FUNCTIONS 1
#define VMA_IMPLEMENTATION
#include "vk_mem_alloc.h"
