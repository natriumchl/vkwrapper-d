module vkwrapper.initializer;

import erupted.vulkan_lib_loader;
import vkwrapper.duolib;

import core.stdc.stdio;

import vkwrapper.logger;
import vkwrapper.global;

struct VkwAppInfo {
    const(char*) applicationName = "Vk Wrapper Application";
    uint apiVersion;
}

bool vkwInitializeWindow() {
    return true;
}

bool vkwCreateVkInstance(VkwAppInfo vkwAppInfo) {
    // The tutorial follower
    if (!loadGlobalLevelFunctions()) {
        printf("ERROR: Failed to load Vulkan library or global functions.");
        return false;
    }
    VkApplicationInfo appInfo = {
        sType: VK_STRUCTURE_TYPE_APPLICATION_INFO,
        pApplicationName: vkwAppInfo.applicationName,
        apiVersion: vkwAppInfo.apiVersion
    };

    uint extensionCount = 0;
    const(char*)* extensions = SDL_Vulkan_GetInstanceExtensions(&extensionCount);
    const(char*)[] requestedExtensions = [
        VK_EXT_DEBUG_UTILS_EXTENSION_NAME
    ];
    requestedExtensions ~= extensions[0 .. extensionCount];

    const(char*)[] requestedLayers = [
        "VK_LAYER_KHRONOS_validation"
    ];

    VkDebugUtilsMessengerCreateInfoEXT debugInfo = {
        sType: VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT,
        messageSeverity: VK_DEBUG_UTILS_MESSAGE_SEVERITY_VERBOSE_BIT_EXT |
                         VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT |
                         VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT,
        messageType: VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT |
                     VK_DEBUG_UTILS_MESSAGE_TYPE_PERFORMANCE_BIT_EXT,
        pfnUserCallback: &vkwDebugCallback
    };

    VkInstanceCreateInfo instCreateInfo = {
        sType: VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
        pNext: &debugInfo,
        pApplicationInfo: &appInfo,
        enabledLayerCount: cast(uint) requestedLayers.length,
        ppEnabledLayerNames: requestedLayers.ptr,
        enabledExtensionCount: cast(uint) requestedExtensions.length,
        ppEnabledExtensionNames: requestedExtensions.ptr
    };

    if(vkCreateInstance(&instCreateInfo, null, &vkwVkInstance) != VK_SUCCESS) {
        return false;
    }

    loadInstanceLevelFunctions(vkwVkInstance);

    return true;
}

bool vkwCreateWindowSurface(SDL_Window* window, out VkSurfaceKHR surface) {
    if (!SDL_Vulkan_CreateSurface(
            window,
            cast(sdl.vulkan.VkInstance) vkwVkInstance,
            null,
            cast(sdl.vulkan.VkSurfaceKHR*) &surface)) {
        printf("ERROR: Failed to create Vulkan window surface: %s\n", SDL_GetError());
        return false;
    }
    return true;
}

VkPhysicalDevice[] vkwFindPhysicalDevice() {
    uint physicalDeviceCount = 0;
    vkEnumeratePhysicalDevices(vkwVkInstance, &physicalDeviceCount, null);
    auto physicalDevices = new VkPhysicalDevice[](physicalDeviceCount);
    vkEnumeratePhysicalDevices(vkwVkInstance, &physicalDeviceCount, physicalDevices.ptr);

    VkPhysicalDevice[] selectedPhysicalDevices = null;
    if (physicalDeviceCount) {
        selectedPhysicalDevices ~= physicalDevices[0]; // first GPU default
        bool firstGPUdefaulted = true;

        foreach (fd; physicalDevices) {
            VkPhysicalDeviceProperties pdp = {};
            vkGetPhysicalDeviceProperties(fd, &pdp);
            if (pdp.deviceType == VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU) {
                if (firstGPUdefaulted) {
                    selectedPhysicalDevices = [fd];
                    firstGPUdefaulted = false;
                } else {
                    selectedPhysicalDevices ~= fd;
                }
            }
        }
    }

    return selectedPhysicalDevices;
}

bool vkwFindGraphicsQueue(
    VkPhysicalDevice passedPhysicalDevice, 
    VkSurfaceKHR surface, 
    out uint outGraphicsQueueIndex
) {
    outGraphicsQueueIndex = uint.max;

    uint queueFamilyCount = 0;
    vkGetPhysicalDeviceQueueFamilyProperties2(passedPhysicalDevice, &queueFamilyCount, null);

    auto queueFamilyProperties = new VkQueueFamilyProperties2[](queueFamilyCount);
    queueFamilyProperties[] = VkQueueFamilyProperties2(sType: VK_STRUCTURE_TYPE_QUEUE_FAMILY_PROPERTIES_2);

    vkGetPhysicalDeviceQueueFamilyProperties2(passedPhysicalDevice, &queueFamilyCount, queueFamilyProperties.ptr);

    foreach (uint cfi, const ref prop; queueFamilyProperties) {
        VkBool32 hasPresentationSupport = VK_FALSE;
        VkResult res = vkGetPhysicalDeviceSurfaceSupportKHR(
            passedPhysicalDevice, cfi, surface, &hasPresentationSupport);

        const ref properties = prop.queueFamilyProperties;

        if ((properties.queueFlags & VK_QUEUE_GRAPHICS_BIT) && 
            res == VK_SUCCESS && 
            hasPresentationSupport == VK_TRUE) {
            
            outGraphicsQueueIndex = cfi;
            return true;
        }
    }

    return false;
}

bool vkwCreateDevice(
    VkPhysicalDevice pd, 
    uint graphicsQueueFamilyIndex, 
    out VkDevice outDevice, 
    out VkQueue outGraphicsQueue
) {
    // query supported features
    VkPhysicalDeviceVulkan14Features supportedFeatures14 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_4_FEATURES,
        pNext: null
    };
    VkPhysicalDeviceVulkan13Features supportedFeatures13 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES,
        pNext: &supportedFeatures14
    };
    VkPhysicalDeviceVulkan12Features supportedFeatures12 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES,
        pNext: &supportedFeatures13
    };
    VkPhysicalDeviceFeatures2 supportedFeatures = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2,
        pNext: &supportedFeatures12
    };

    VkBool32[] vkwRequiredFeatures = [    
        supportedFeatures13.dynamicRendering,
        supportedFeatures13.synchronization2,
        supportedFeatures12.timelineSemaphore
    ];

    foreach (feature; vkwRequiredFeatures) {
        if (feature != VK_TRUE) {
            printf("ERROR: Missing required features.\n");
            return false;
        }
    }

}

