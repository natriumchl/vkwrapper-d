module vkwrapper.initializer;

import erupted.vulkan_lib_loader;
import vkwrapper.duolib;

import core.stdc.stdio;
import bindbc.loader : LoadMsg;

import vkwrapper.console;
import vkwrapper.datatype;
import vkwrapper.global;


/// Load SDL3 (if needed) and initialize its video subsystem.
bool vkwInitializeWindow() {
    if (!isSDLLoaded()) {
        LoadMsg loadResult = loadSDL();
        if (loadResult != LoadMsg.success) {
            log!(LogTypes.Error)("Failed to load SDL3 shared library");
            return false;
        }
    }

    if (!SDL_Init(SDL_INIT_VIDEO)) {
        log!(LogTypes.Error)(i"Failed to initialize SDL video: $(SDL_GetError())");
        return false;
    }

    return true;
}

void vkwShutdownWindow() {
    if (isSDLLoaded()) {
        SDL_Quit();
    }
}

/// Create a Vulkan-capable SDL window after initializing SDL.
SDL_Window* vkwCreateWindow(
    const(char)* title = "Vk Wrapper Application",
    int width = 1280,
    int height = 720,
    ulong flags = SDL_WINDOW_VULKAN | SDL_WINDOW_RESIZABLE
) {
    if (!vkwInitializeWindow()) {
        return null;
    }

    SDL_Window* window = SDL_CreateWindow(title, width, height, flags);
    if (window is null) {
        log!(LogTypes.Error)(i"Failed to create SDL window: $(SDL_GetError())");
        return null;
    }
    return window;
}

void vkwDestroyWindow(SDL_Window* window) {
    if (window !is null) {
        SDL_DestroyWindow(window);
    }
}

VkwRec2 vkwGetWindowSize(SDL_Window* window) {
    VkwRec2 size;
    if (window is null) return size;

    int width = 0;
    int height = 0;
    if (SDL_GetWindowSizeInPixels(window, &width, &height) && width > 0 && height > 0) {
        size.width = cast(uint) width;
        size.height = cast(uint) height;
    } else if (SDL_GetWindowSize(window, &width, &height) && width > 0 && height > 0) {
        size.width = cast(uint) width;
        size.height = cast(uint) height;
    }
    return size;
}

struct VkwAppInfo {
    const(char*) applicationName = "Vk Wrapper Application";
    uint apiVersion = VK_API_VERSION_1_4;
}

bool vkwCreateVkInstance(VkwAppInfo vkwAppInfo) {
    // The tutorial follower
    if (!loadGlobalLevelFunctions()) {
        printf("ERROR: Failed to load Vulkan library or global functions.\n");
        return false;
    }
    VkApplicationInfo appInfo = {
        sType: VK_STRUCTURE_TYPE_APPLICATION_INFO,
        pApplicationName: vkwAppInfo.applicationName,
        apiVersion: vkwAppInfo.apiVersion
    };

    uint extensionCount = 0;
    const(char*)* extensions = SDL_Vulkan_GetInstanceExtensions(&extensionCount);
    if (extensions is null) {
        log!(LogTypes.Error)(i"Failed to get SDL Vulkan instance extensions: $(SDL_GetError())");
        return false;
    }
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

    VkResult createResult = vkCreateInstance(&instCreateInfo, null, &vkwVkInstance);
    if (createResult != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to create Vulkan instance");
        return false;
    }

    loadInstanceLevelFunctions(vkwVkInstance);

    return true;
}

struct VkwCreateWindowSurfaceReturn {
    bool success;
    VkSurfaceKHR surface;
}

VkwCreateWindowSurfaceReturn vkwCreateWindowSurface(SDL_Window* window) {
    VkwCreateWindowSurfaceReturn result;
    if (!SDL_Vulkan_CreateSurface(
            window,
            cast(sdl.vulkan.VkInstance) vkwVkInstance,
            null,
            cast(sdl.vulkan.VkSurfaceKHR*) &result.surface)) {
        printf("ERROR: Failed to create Vulkan window surface: %s\n", SDL_GetError());
        return result;
    }
    result.success = true;
    return result;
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

struct VkwFindGraphicsQueueReturn {
    bool found;
    uint queueFamilyIndex = uint.max;
}

VkwFindGraphicsQueueReturn vkwFindGraphicsQueue(
    VkPhysicalDevice passedPhysicalDevice,
    VkSurfaceKHR surface
) {
    VkwFindGraphicsQueueReturn result;

    uint queueFamilyCount = 0;
    vkGetPhysicalDeviceQueueFamilyProperties2(passedPhysicalDevice, &queueFamilyCount, null);

    auto queueFamilyProperties = new VkQueueFamilyProperties2[](queueFamilyCount);
    queueFamilyProperties[] = VkQueueFamilyProperties2(sType: VK_STRUCTURE_TYPE_QUEUE_FAMILY_PROPERTIES_2);

    vkGetPhysicalDeviceQueueFamilyProperties2(passedPhysicalDevice, &queueFamilyCount, queueFamilyProperties.ptr);

    foreach (size_t cfi, const ref prop; queueFamilyProperties) {
        VkBool32 hasPresentationSupport = VK_FALSE;
        VkResult res = vkGetPhysicalDeviceSurfaceSupportKHR(
            passedPhysicalDevice, cast(uint) cfi, surface, &hasPresentationSupport);

        const ref properties = prop.queueFamilyProperties;

        if ((properties.queueFlags & VK_QUEUE_GRAPHICS_BIT) &&
            res == VK_SUCCESS &&
            hasPresentationSupport == VK_TRUE) {
            result.found = true;
            result.queueFamilyIndex = cast(uint) cfi;
            return result;
        }
    }

    return result;
}

enum VkwFeature {
    // Vulkan 1.4 Core
    pushDescriptor,
    dynamicRenderingLocalRead,
    hostImageCopy,
    indexTypeUint8,
    vertexAttributeInstanceRateDivisor,
    maintenance5,
    maintenance6,

    // Vulkan 1.3 Core
    dynamicRendering,
    synchronization2,
    maintenance4,

    // Vulkan 1.2 Core & Bindless
    timelineSemaphore,
    bufferDeviceAddress,
    scalarBlockLayout,
    runtimeDescriptorArray,
    descriptorBindingPartiallyBound,
    descriptorBindingSampledImageUpdateAfterBind,
    shaderSampledImageArrayNonUniformIndexing,

    // Vulkan 1.1 Core
    shaderDrawParameters,

    // Vulkan 1.0 Core
    samplerAnisotropy,
    fillModeNonSolid,
    multiDrawIndirect
}

struct VkwCreateDeviceReturn {
    bool success;
    VkDevice device;
    VkQueue graphicsQueue;
}

VkwCreateDeviceReturn vkwCreateDevice(
    VkPhysicalDevice pd,
    uint graphicsQueueFamilyIndex,
    VkwFeature[] vkwRequiredFeatures = [
        VkwFeature.dynamicRendering,
        VkwFeature.synchronization2,
        VkwFeature.timelineSemaphore
    ]
) {
    VkwCreateDeviceReturn result;
    VkPhysicalDeviceProperties pdProps;
    vkGetPhysicalDeviceProperties(pd, &pdProps);
    bool supportsVulkan14 = pdProps.apiVersion >= VK_API_VERSION_1_4;

    // query supported features 
    VkPhysicalDeviceVulkan14Features supported14 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_4_FEATURES
    };
    VkPhysicalDeviceVulkan13Features supported13 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES,
        pNext: supportsVulkan14 ? &supported14 : null
    };
    VkPhysicalDeviceVulkan12Features supported12 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES,
        pNext: &supported13
    };
    VkPhysicalDeviceVulkan11Features supported11 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_1_FEATURES,
        pNext: &supported12
    };
    VkPhysicalDeviceFeatures2 supported = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2,
        pNext: &supported11
    };

    vkGetPhysicalDeviceFeatures2(pd, &supported);

    VkPhysicalDeviceVulkan14Features enabled14 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_4_FEATURES
    };
    VkPhysicalDeviceVulkan13Features enabled13 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES,
        pNext: supportsVulkan14 ? &enabled14 : null
    };
    VkPhysicalDeviceVulkan12Features enabled12 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES,
        pNext: &enabled13
    };
    VkPhysicalDeviceVulkan11Features enabled11 = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_1_FEATURES,
        pNext: &enabled12
    };
    VkPhysicalDeviceFeatures2 enabled = {
        sType: VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2,
        pNext: &enabled11
    };

    // enable requested features (code gore)
    foreach (feature; vkwRequiredFeatures) {
        final switch (feature) {
            // Vulkan 1.4
            case VkwFeature.pushDescriptor:
                if (!supportsVulkan14 || !supported14.pushDescriptor) return result;
                enabled14.pushDescriptor = VK_TRUE;
                break;
            case VkwFeature.dynamicRenderingLocalRead:
                if (!supportsVulkan14 || !supported14.dynamicRenderingLocalRead) return result;
                enabled14.dynamicRenderingLocalRead = VK_TRUE;
                break;
            case VkwFeature.hostImageCopy:
                if (!supportsVulkan14 || !supported14.hostImageCopy) return result;
                enabled14.hostImageCopy = VK_TRUE;
                break;
            case VkwFeature.indexTypeUint8:
                if (!supportsVulkan14 || !supported14.indexTypeUint8) return result;
                enabled14.indexTypeUint8 = VK_TRUE;
                break;
            case VkwFeature.vertexAttributeInstanceRateDivisor:
                if (!supportsVulkan14 || !supported14.vertexAttributeInstanceRateDivisor) return result;
                enabled14.vertexAttributeInstanceRateDivisor = VK_TRUE;
                break;
            case VkwFeature.maintenance5:
                if (!supportsVulkan14 || !supported14.maintenance5) return result;
                enabled14.maintenance5 = VK_TRUE;
                break;
            case VkwFeature.maintenance6:
                if (!supportsVulkan14 || !supported14.maintenance6) return result;
                enabled14.maintenance6 = VK_TRUE;
                break;

            // Vulkan 1.3
            case VkwFeature.dynamicRendering:
                if (!supported13.dynamicRendering) return result;
                enabled13.dynamicRendering = VK_TRUE;
                break;
            case VkwFeature.synchronization2:
                if (!supported13.synchronization2) return result;
                enabled13.synchronization2 = VK_TRUE;
                break;
            case VkwFeature.maintenance4:
                if (!supported13.maintenance4) return result;
                enabled13.maintenance4 = VK_TRUE;
                break;

            // Vulkan 1.2
            case VkwFeature.timelineSemaphore:
                if (!supported12.timelineSemaphore) return result;
                enabled12.timelineSemaphore = VK_TRUE;
                break;
            case VkwFeature.bufferDeviceAddress:
                if (!supported12.bufferDeviceAddress) return result;
                enabled12.bufferDeviceAddress = VK_TRUE;
                break;
            case VkwFeature.scalarBlockLayout:
                if (!supported12.scalarBlockLayout) return result;
                enabled12.scalarBlockLayout = VK_TRUE;
                break;
            case VkwFeature.runtimeDescriptorArray:
                if (!supported12.runtimeDescriptorArray) return result;
                enabled12.runtimeDescriptorArray = VK_TRUE;
                break;
            case VkwFeature.descriptorBindingPartiallyBound:
                if (!supported12.descriptorBindingPartiallyBound) return result;
                enabled12.descriptorBindingPartiallyBound = VK_TRUE;
                break;
            case VkwFeature.descriptorBindingSampledImageUpdateAfterBind:
                if (!supported12.descriptorBindingSampledImageUpdateAfterBind) return result;
                enabled12.descriptorBindingSampledImageUpdateAfterBind = VK_TRUE;
                break;
            case VkwFeature.shaderSampledImageArrayNonUniformIndexing:
                if (!supported12.shaderSampledImageArrayNonUniformIndexing) return result;
                enabled12.shaderSampledImageArrayNonUniformIndexing = VK_TRUE;
                break;

            // Vulkan 1.1
            case VkwFeature.shaderDrawParameters:
                if (!supported11.shaderDrawParameters) return result;
                enabled11.shaderDrawParameters = VK_TRUE;
                break;

            // Vulkan 1.0
            case VkwFeature.samplerAnisotropy:
                if (!supported.features.samplerAnisotropy) return result;
                enabled.features.samplerAnisotropy = VK_TRUE;
                break;
            case VkwFeature.fillModeNonSolid:
                if (!supported.features.fillModeNonSolid) return result;
                enabled.features.fillModeNonSolid = VK_TRUE;
                break;
            case VkwFeature.multiDrawIndirect:
                if (!supported.features.multiDrawIndirect) return result;
                enabled.features.multiDrawIndirect = VK_TRUE;
                break;
        }
    }

    // request queues
    float queuePriority = 1.0f;
    VkDeviceQueueCreateInfo queueCreateInfo = {
        sType: VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
        queueFamilyIndex: graphicsQueueFamilyIndex,
        queueCount: 1,
        pQueuePriorities: &queuePriority
    };

    // device specific extensions
    const(char*)[] deviceExtensions = [
        VK_KHR_SWAPCHAIN_EXTENSION_NAME
    ];

    // create info
    VkDeviceCreateInfo deviceCreateInfo = {
        sType: VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,
        pNext: &enabled,
        queueCreateInfoCount: 1,
        pQueueCreateInfos: &queueCreateInfo,
        enabledExtensionCount: cast(uint) deviceExtensions.length,
        ppEnabledExtensionNames: deviceExtensions.ptr
    };

    // we finally create the device
    if (vkCreateDevice(pd, &deviceCreateInfo, null, &result.device) != VK_SUCCESS) {
        printf("ERROR: Failed to create logical device.\n");
        return result;
    }

    loadDeviceLevelFunctions(result.device);
    // get the queue object!!!!
    vkGetDeviceQueue(result.device, graphicsQueueFamilyIndex, 0, &result.graphicsQueue);
    if(!result.graphicsQueue) {
        printf("ERROR: Cannot get VkQueue");
        result.device = null;
        result.success = false;
        return result;
    }

    result.success = true;
    return result;
}


struct VkwInitializeVMAReturn {
    bool success = false;
    VmaAllocator allocator = null;
    VkResult result = VK_ERROR_UNKNOWN;
}

VkwInitializeVMAReturn vkwInitializeVMA(
    VkInstance instance,
    VkPhysicalDevice physicalDevice,
    VkDevice device,
    uint vulkanApiVersion = VK_API_VERSION_1_4,
    bool enableBufferDeviceAddress = false
) {
    VkwInitializeVMAReturn ret;

    VmaAllocatorCreateFlags flags = enableBufferDeviceAddress
        ? VMA_ALLOCATOR_CREATE_BUFFER_DEVICE_ADDRESS_BIT
        : 0;

    auto created = vkwCreateAllocator(
        instance,
        physicalDevice,
        device,
        vulkanApiVersion,
        flags
    );

    ret.success = created.success;
    ret.allocator = created.allocator;
    ret.result = created.success ? VK_SUCCESS : VK_ERROR_INITIALIZATION_FAILED;
    return ret;
}

