module vkwrapper.helper;

import vkwrapper.datatype;
import vkwrapper.duolib;
import vkwrapper.initializer;
import vkwrapper.swapchain;

/// Recreate a swapchain for the current window size. Returns false when the
/// window is minimized (zero-sized) or swapchain creation fails.
bool vkwRecreateSwapchain(
    ref VkwSwapchainCreateInfo info,
    ref VkwCreateSwapchainReturn swapchain,
    SDL_Window* window
) {
    VkwRec2 windowSize = vkwGetWindowSize(window);
    if (windowSize.width == 0 || windowSize.height == 0) {
        return false;
    }

    vkDeviceWaitIdle(info.device);
    vkwDestroySwapchain(info.device, swapchain);

    info.windowSize = windowSize;
    info.oldSwapchain = VK_NULL_HANDLE;
    swapchain = vkwCreateSwapchain(info);
    return swapchain.success;
}

/// Record a dynamic-rendering clear pass into commandBuffer:
/// UNDEFINED -> COLOR_ATTACHMENT_OPTIMAL, clear, then -> PRESENT_SRC_KHR.
/// The command buffer is ended before this function returns.
void vkwRecordClearFrame(
    VkCommandBuffer commandBuffer,
    ref VkwCreateSwapchainReturn swapchain,
    uint imageIndex,
    VkClearColorValue clearColor
) {
    VkImageMemoryBarrier toColorAttachment = {
        sType: VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        srcAccessMask: 0,
        dstAccessMask: VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT,
        oldLayout: VK_IMAGE_LAYOUT_UNDEFINED,
        newLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        srcQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        dstQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        image: swapchain.images[imageIndex],
        subresourceRange: {
            aspectMask: VK_IMAGE_ASPECT_COLOR_BIT,
            baseMipLevel: 0,
            levelCount: 1,
            baseArrayLayer: 0,
            layerCount: 1,
        },
    };

    vkCmdPipelineBarrier(
        commandBuffer,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        0,
        0, null,
        0, null,
        1, &toColorAttachment
    );

    VkRenderingAttachmentInfo colorAttachment = {
        sType: VK_STRUCTURE_TYPE_RENDERING_ATTACHMENT_INFO,
        imageView: swapchain.imageViews[imageIndex],
        imageLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        loadOp: VK_ATTACHMENT_LOAD_OP_CLEAR,
        storeOp: VK_ATTACHMENT_STORE_OP_STORE,
    };
    colorAttachment.clearValue.color = clearColor;

    VkRenderingInfo renderingInfo = {
        sType: VK_STRUCTURE_TYPE_RENDERING_INFO,
        renderArea: {
            offset: { x: 0, y: 0 },
            extent: swapchain.extent,
        },
        layerCount: 1,
        colorAttachmentCount: 1,
        pColorAttachments: &colorAttachment,
    };

    vkCmdBeginRendering(commandBuffer, &renderingInfo);
    vkCmdEndRendering(commandBuffer);

    VkImageMemoryBarrier toPresent = {
        sType: VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        srcAccessMask: VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT,
        dstAccessMask: 0,
        oldLayout: VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        newLayout: VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
        srcQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        dstQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
        image: swapchain.images[imageIndex],
        subresourceRange: {
            aspectMask: VK_IMAGE_ASPECT_COLOR_BIT,
            baseMipLevel: 0,
            levelCount: 1,
            baseArrayLayer: 0,
            layerCount: 1,
        },
    };

    vkCmdPipelineBarrier(
        commandBuffer,
        VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT,
        VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT,
        0,
        0, null,
        0, null,
        1, &toPresent
    );

    vkEndCommandBuffer(commandBuffer);
}

/// Convenience overload with the demo's default clear color.
void vkwRecordClearFrame(
    VkCommandBuffer commandBuffer,
    ref VkwCreateSwapchainReturn swapchain,
    uint imageIndex
) {
    VkClearColorValue clearColor;
    clearColor.float32 = [0.05f, 0.07f, 0.12f, 1.0f];
    vkwRecordClearFrame(commandBuffer, swapchain, imageIndex, clearColor);
}
