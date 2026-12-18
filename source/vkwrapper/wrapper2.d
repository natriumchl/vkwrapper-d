module vkwrapper.wrapper2;

import vkwrapper;

struct Vkw2PreparedVkw {
    VkInstance instance;
    VkSurfaceKHR surface;
    VkPhysicalDevice physicalDevice;
    uint graphicsQueueFamilyIndex;
    VkDevice device;
    VkQueue graphicsQueue;
    VkQueue presentQueue;
    VmaAllocator allocator;
    VkwSwapchainCreateInfo swapchainInfo;
    VkwCreateSwapchainReturn swapchain;
}

void vkw2DestroyPreparedVkw(ref Vkw2PreparedVkw ctx) {
    if (ctx.device !is null) {
        vkDeviceWaitIdle(ctx.device);
        if (ctx.swapchain.success) {
            vkwDestroySwapchain(ctx.device, ctx.swapchain);
        }
    }
    if (ctx.allocator !is null) {
        vmaDestroyAllocator(ctx.allocator);
    }
    if (ctx.device !is null) {
        vkDestroyDevice(ctx.device, null);
    }
    if (ctx.instance !is null && ctx.surface !is VK_NULL_HANDLE) {
        vkDestroySurfaceKHR(ctx.instance, ctx.surface, null);
    }
    if (ctx.instance !is null) {
        vkDestroyInstance(ctx.instance, null);
    }
    ctx = Vkw2PreparedVkw.init;
}


struct Vkw2PrepareReturn {
    bool success;
    Vkw2PreparedVkw ctx;
}

Vkw2PrepareReturn vkw2PrepareVkw(
    SDL_Window* window,
    VkwAppInfo appInfo = VkwAppInfo(),
    uint apiVersion = VK_API_VERSION_1_4
) {
    Vkw2PrepareReturn result;
    scope(exit) {
        if (!result.success) {
            vkw2DestroyPreparedVkw(result.ctx);
        }
    }

    if (window is null) {
        log!(LogTypes.Error)("Cannot prepare Vulkan: window is null");
        return result;
    }

    if (!vkwCreateVkInstance(appInfo)) {
        log!(LogTypes.Error)("Failed to create Vulkan instance");
        return result;
    }
    result.ctx.instance = vkwVkInstance;

    auto surfaceResult = vkwCreateWindowSurface(window);
    if (!surfaceResult.success) {
        log!(LogTypes.Error)("Failed to create window surface");
        return result;
    }
    result.ctx.surface = surfaceResult.surface;

    auto physicalDevices = vkwFindPhysicalDevice();
    if (physicalDevices.length == 0) {
        log!(LogTypes.Error)("No Vulkan physical devices found");
        return result;
    }
    result.ctx.physicalDevice = physicalDevices[0];

    auto queueResult = vkwFindGraphicsQueue(result.ctx.physicalDevice, result.ctx.surface);
    if (!queueResult.found) {
        log!(LogTypes.Error)("No graphics/present queue family found");
        return result;
    }
    result.ctx.graphicsQueueFamilyIndex = queueResult.queueFamilyIndex;

    auto deviceResult = vkwCreateDevice(result.ctx.physicalDevice, result.ctx.graphicsQueueFamilyIndex);
    if (!deviceResult.success) {
        log!(LogTypes.Error)("Failed to create logical device");
        return result;
    }
    result.ctx.device = deviceResult.device;
    result.ctx.graphicsQueue = deviceResult.graphicsQueue;
    result.ctx.presentQueue = deviceResult.graphicsQueue;

    auto vmaResult = vkwInitializeVMA(
        result.ctx.instance,
        result.ctx.physicalDevice,
        result.ctx.device,
        apiVersion
    );
    if (!vmaResult.success) {
        log!(LogTypes.Error)("Failed to create VMA allocator");
        return result;
    }
    result.ctx.allocator = vmaResult.allocator;

    result.ctx.swapchainInfo.physicalDevice = result.ctx.physicalDevice;
    result.ctx.swapchainInfo.device = result.ctx.device;
    result.ctx.swapchainInfo.surface = result.ctx.surface;
    result.ctx.swapchainInfo.windowSize = vkwGetWindowSize(window);

    result.ctx.swapchain = vkwCreateSwapchain(result.ctx.swapchainInfo);
    if (!result.ctx.swapchain.success) {
        log!(LogTypes.Error)("Failed to create swapchain");
        return result;
    }

    result.success = true;
    return result;
}


void vkw2BeginSwapchainPass(
    VkCommandBuffer cmd,
    ref VkwCreateSwapchainReturn swapchain,
    uint imageIndex,
    float[4] clearColor = [0.05f, 0.07f, 0.12f, 1.0f]
) @nogc nothrow {
    VkImageMemoryBarrier toColor = {
        sType: VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        dstAccessMask: VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT,
        oldLayout: VK_IMAGE_LAYOUT_UNDEFINED,
        newLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        srcQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        dstQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        image: swapchain.images[imageIndex],
        subresourceRange: { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 },
    };
    vkCmdPipelineBarrier(
        cmd,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        0, 0, null, 0, null, 1, &toColor
    );

    VkRenderingAttachmentInfo colorAttachment = {
        sType: VK_STRUCTURE_TYPE_RENDERING_ATTACHMENT_INFO,
        imageView: swapchain.imageViews[imageIndex],
        imageLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        loadOp: VK_ATTACHMENT_LOAD_OP_CLEAR,
        storeOp: VK_ATTACHMENT_STORE_OP_STORE,
    };
    colorAttachment.clearValue.color.float32 = clearColor;

    VkRenderingInfo renderingInfo = {
        sType: VK_STRUCTURE_TYPE_RENDERING_INFO,
        renderArea: { { 0, 0 }, swapchain.extent },
        layerCount: 1,
        colorAttachmentCount: 1,
        pColorAttachments: &colorAttachment,
    };

    vkCmdBeginRendering(cmd, &renderingInfo);

    VkViewport viewport = {
        0.0f, 0.0f,
        cast(float) swapchain.extent.width,
        cast(float) swapchain.extent.height,
        0.0f, 1.0f,
    };
    VkRect2D scissor = { { 0, 0 }, swapchain.extent };
    vkCmdSetViewport(cmd, 0, 1, &viewport);
    vkCmdSetScissor(cmd, 0, 1, &scissor);
}

void vkw2EndSwapchainPass(
    VkCommandBuffer cmd,
    ref VkwCreateSwapchainReturn swapchain,
    uint imageIndex
) {
    vkCmdEndRendering(cmd);

    VkImageMemoryBarrier toPresent = {
        sType: VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        srcAccessMask: VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT,
        oldLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        newLayout: VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
        srcQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        dstQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        image: swapchain.images[imageIndex],
        subresourceRange: { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 },
    };
    vkCmdPipelineBarrier(
        cmd,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT,
        0, 0, null, 0, null, 1, &toPresent
    );

    vkEndCommandBuffer(cmd);
}
