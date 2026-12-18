module vkwrapper.swapchain;

import std.algorithm : clamp;
import vkwrapper.datatype;
import vkwrapper.duolib;
import vkwrapper.console;
import core.stdc.stdlib;

@nogc nothrow:

struct VkwSwapchainCreateInfo {
    VkPhysicalDevice physicalDevice;
    VkDevice device;
    VkSurfaceKHR surface;
    VkwRec2 windowSize;
    VkFormat preferredFormat = VK_FORMAT_B8G8R8A8_SRGB;
    VkColorSpaceKHR preferredColorSpace = VK_COLORSPACE_SRGB_NONLINEAR_KHR;
    VkFormat depthFormat = VK_FORMAT_D32_SFLOAT;
    VkPresentModeKHR presentMode = VK_PRESENT_MODE_FIFO_KHR;
    VkBool32 clipped = VK_TRUE;
    VkImageViewType viewType = VK_IMAGE_VIEW_TYPE_2D;
    VkSwapchainKHR oldSwapchain = VK_NULL_HANDLE;
}

struct VkwCreateSwapchainReturn {
    bool success;
    VkSwapchainKHR swapchain;
    VkFormat imageFormat;
    VkExtent2D extent;
    VkImage[] images;
    VkImageView[] imageViews;
}

VkwCreateSwapchainReturn vkwCreateSwapchain(ref VkwSwapchainCreateInfo info) {
    VkwCreateSwapchainReturn ret;

    VkSurfaceCapabilitiesKHR surfaceCapabilities = {};
    if (vkGetPhysicalDeviceSurfaceCapabilitiesKHR(info.physicalDevice, info.surface, &surfaceCapabilities) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to get surface capabilities");
        return ret;
    }

    uint formatCount = 0;
    vkGetPhysicalDeviceSurfaceFormatsKHR(info.physicalDevice, info.surface, &formatCount, null);
    if (formatCount == 0) {
        log!(LogTypes.Error)("No surface formats available");
        return ret;
    }

    auto formats = cast(VkSurfaceFormatKHR*) malloc(VkSurfaceFormatKHR.sizeof * formatCount);
    if (formats is null) return ret;
    scope(exit) free(formats);

    vkGetPhysicalDeviceSurfaceFormatsKHR(info.physicalDevice, info.surface, &formatCount, formats);

    VkSurfaceFormatKHR chosenFormat = formats[0];
    foreach (i; 0 .. formatCount) {
        if (formats[i].format == info.preferredFormat && formats[i].colorSpace == info.preferredColorSpace) {
            chosenFormat = formats[i];
            break;
        }
    }
    ret.imageFormat = chosenFormat.format;

    if (surfaceCapabilities.currentExtent.width != uint.max) {
        ret.extent = surfaceCapabilities.currentExtent;
    } else {
        ret.extent.width = clamp(
            info.windowSize.width,
            surfaceCapabilities.minImageExtent.width,
            surfaceCapabilities.maxImageExtent.width
        );
        ret.extent.height = clamp(
            info.windowSize.height,
            surfaceCapabilities.minImageExtent.height,
            surfaceCapabilities.maxImageExtent.height
        );
    }

    if (ret.extent.width == 0 || ret.extent.height == 0) {
        log!(LogTypes.Warn)("Swapchain extent is zero; window is likely minimized");
        return ret;
    }

    uint imageCount = surfaceCapabilities.minImageCount + 1;
    if (surfaceCapabilities.maxImageCount > 0 && imageCount > surfaceCapabilities.maxImageCount) {
        imageCount = surfaceCapabilities.maxImageCount;
    }

    VkSwapchainCreateInfoKHR swapchainCreateInfo = {
        sType: VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
        surface: info.surface,
        minImageCount: imageCount,
        imageFormat: chosenFormat.format,
        imageColorSpace: chosenFormat.colorSpace,
        imageExtent: ret.extent,
        imageArrayLayers: 1,
        imageUsage: VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT,
        imageSharingMode: VK_SHARING_MODE_EXCLUSIVE,
        preTransform: surfaceCapabilities.currentTransform,
        compositeAlpha: VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR,
        presentMode: info.presentMode,
        clipped: info.clipped,
        oldSwapchain: info.oldSwapchain,
    };

    if (vkCreateSwapchainKHR(info.device, &swapchainCreateInfo, null, &ret.swapchain) != VK_SUCCESS) {
        log!(LogTypes.Error)("Error creating swapchain");
        return ret;
    }
    uint imagesCount = 0;
    vkGetSwapchainImagesKHR(info.device, ret.swapchain, &imagesCount, null);
    
    auto ptr = cast(VkImage*) malloc(VkImage.sizeof * imagesCount);
    if (ptr is null) {
        vkDestroySwapchainKHR(info.device, ret.swapchain, null);
        return ret;
    }
    ret.images = ptr[0 .. imagesCount];
    vkGetSwapchainImagesKHR(info.device, ret.swapchain, &imagesCount, ret.images.ptr);

    auto viewPtr = cast(VkImageView*) malloc(VkImageView.sizeof * ret.images.length);
    if (viewPtr is null) {
        free(ret.images.ptr);
        vkDestroySwapchainKHR(info.device, ret.swapchain, null);
        return ret;
    }
    ret.imageViews = viewPtr[0 .. ret.images.length];

    foreach (i, image; ret.images) {
        VkImageViewCreateInfo imgViewInfo = {
            sType: VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
            image: image,
            viewType: info.viewType,
            format: ret.imageFormat,
            subresourceRange: {
                aspectMask: VK_IMAGE_ASPECT_COLOR_BIT,
                baseMipLevel: 0,
                levelCount: 1,
                baseArrayLayer: 0,
                layerCount: 1,
            },
        };

        if (vkCreateImageView(info.device, &imgViewInfo, null, &ret.imageViews[i]) != VK_SUCCESS) {
            log!(LogTypes.Error)("Error creating swapchain image view");
            foreach (j; 0 .. i) {
                vkDestroyImageView(info.device, ret.imageViews[j], null);
            }
            free(ret.imageViews.ptr);
            free(ret.images.ptr);
            vkDestroySwapchainKHR(info.device, ret.swapchain, null);
            return ret;
        }
    }
    ret.success = true;
    return ret;
}

void vkwDestroySwapchain(VkDevice device, ref VkwCreateSwapchainReturn sc) {
    if (device is null) {
        free(sc.imageViews.ptr);
        free(sc.images.ptr);
        sc = VkwCreateSwapchainReturn.init;
        return;
    }

    if (sc.imageViews.ptr !is null) {
        foreach (view; sc.imageViews) {
            if (view !is VK_NULL_HANDLE)
                vkDestroyImageView(device, view, null);
        }
        free(sc.imageViews.ptr);
        sc.imageViews = null;
    }

    if (sc.images.ptr !is null) {
        free(sc.images.ptr);
        sc.images = null;
    }

    if (sc.swapchain !is VK_NULL_HANDLE) {
        vkDestroySwapchainKHR(device, sc.swapchain, null);
        sc.swapchain = VK_NULL_HANDLE;
    }

    sc.success = false;
    sc.imageFormat = VkFormat.init;
    sc.extent = VkExtent2D.init;
}
