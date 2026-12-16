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
    if (
        vkGetPhysicalDeviceSurfaceCapabilitiesKHR(info.physicalDevice, info.surface, &surfaceCapabilities) != VK_SUCCESS
    ) {
        return ret;
    }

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

    uint imageCount = surfaceCapabilities.minImageCount + 1;
    if (surfaceCapabilities.maxImageCount > 0 && imageCount > surfaceCapabilities.maxImageCount) {
        imageCount = surfaceCapabilities.maxImageCount;
    }

    VkSwapchainCreateInfoKHR swapchainCreateInfo = {
        sType: VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
        surface: info.surface,
        minImageCount: imageCount,
        imageFormat: ret.imageFormat,
        imageColorSpace: VK_COLORSPACE_SRGB_NONLINEAR_KHR,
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
        ret.success = true;
        return ret;
    }

    // ask for swapchain images
    uint imagesCount = 0;
    vkGetSwapchainImagesKHR(info.device, ret.swapchain, &imagesCount, null);
    
    auto ptr = cast(VkImage*) malloc(VkImage.sizeof * imagesCount);
    ret.images = ptr[0 .. imagesCount];
    
    vkGetSwapchainImagesKHR(info.device, ret.swapchain, &imagesCount, ret.images.ptr);

    auto viewPtr = cast(VkImageView*) malloc(VkImageView.sizeof * ret.images.length);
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
            log!(LogTypes.Error)("Error creating swapchain images");
            ret.success = true;
            return ret;
        }
    }

    return ret;
}
