module vkwrapper.frame;

import core.stdc.stdlib : calloc, free;
import vkwrapper.console;
import vkwrapper.duolib;

@nogc nothrow:

struct VkwFrameCreateInfo {
    VkDevice device;
    uint graphicsQueueFamilyIndex;
    uint maxFramesInFlight = 2;
    VkCommandPoolCreateFlags commandPoolFlags = VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT;
}

/// Holds all per-frame-in-flight synchronization objects and command buffers.
/// Command buffers, image-available semaphores, and fences are indexed by frame
/// slot (0 .. framesInFlight - 1). Render-finished semaphores are indexed by
/// swapchain image index, as required for safe semaphore reuse with presentation.
struct VkwFrameContext {
    VkDevice device;
    VkCommandPool commandPool;
    VkCommandBuffer[] commandBuffers;
    VkSemaphore[] imageAvailableSemaphores;
    VkSemaphore[] renderFinishedSemaphores;
    VkFence[] inFlightFences;
    uint currentFrame;

    @property uint frameCount() const nothrow @nogc {
        return cast(uint) commandBuffers.length;
    }
}

struct VkwCreateFramesReturn {
    bool success;
    VkwFrameContext context;
}

private void destroyFrameResources(VkwFrameContext* ctx) {
    foreach (i; 0 .. ctx.inFlightFences.length) {
        if (ctx.inFlightFences[i] !is VK_NULL_HANDLE)
            vkDestroyFence(ctx.device, ctx.inFlightFences[i], null);
    }
    foreach (i; 0 .. ctx.imageAvailableSemaphores.length) {
        if (ctx.imageAvailableSemaphores[i] !is VK_NULL_HANDLE)
            vkDestroySemaphore(ctx.device, ctx.imageAvailableSemaphores[i], null);
    }
    foreach (i; 0 .. ctx.renderFinishedSemaphores.length) {
        if (ctx.renderFinishedSemaphores[i] !is VK_NULL_HANDLE)
            vkDestroySemaphore(ctx.device, ctx.renderFinishedSemaphores[i], null);
    }
    if (ctx.commandPool !is VK_NULL_HANDLE) {
        vkDestroyCommandPool(ctx.device, ctx.commandPool, null);
    }
    if (ctx.commandBuffers.ptr !is null) free(ctx.commandBuffers.ptr);
    if (ctx.imageAvailableSemaphores.ptr !is null) free(ctx.imageAvailableSemaphores.ptr);
    if (ctx.renderFinishedSemaphores.ptr !is null) free(ctx.renderFinishedSemaphores.ptr);
    if (ctx.inFlightFences.ptr !is null) free(ctx.inFlightFences.ptr);
    *ctx = VkwFrameContext.init;
}

/// Grow the per-swapchain-image render-finished semaphore array so imageIndex
/// is valid. Existing semaphores are preserved across swapchain re-creations.
private bool ensureRenderFinishedSemaphore(VkwFrameContext* ctx, uint imageIndex) {
    if (imageIndex < ctx.renderFinishedSemaphores.length) {
        return true;
    }

    size_t oldCount = ctx.renderFinishedSemaphores.length;
    size_t newCount = imageIndex + 1;
    auto newPtr = cast(VkSemaphore*) calloc(newCount, VkSemaphore.sizeof);
    if (newPtr is null) {
        log!(LogTypes.Error)("Failed to allocate render-finished semaphore array");
        return false;
    }

    if (oldCount > 0) {
        newPtr[0 .. oldCount] = ctx.renderFinishedSemaphores[];
    }

    VkSemaphoreCreateInfo semaphoreInfo = {
        sType: VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
    };
    foreach (i; oldCount .. newCount) {
        if (vkCreateSemaphore(ctx.device, &semaphoreInfo, null, &newPtr[i]) != VK_SUCCESS) {
            log!(LogTypes.Error)("Failed to create renderFinishedSemaphore");
            foreach (j; oldCount .. i) {
                vkDestroySemaphore(ctx.device, newPtr[j], null);
            }
            free(newPtr);
            return false;
        }
    }

    if (ctx.renderFinishedSemaphores.ptr !is null) {
        free(ctx.renderFinishedSemaphores.ptr);
    }
    ctx.renderFinishedSemaphores = newPtr[0 .. newCount];
    return true;
}

/// Create command buffers, semaphores, and fences for frames-in-flight rendering.
VkwCreateFramesReturn vkwCreateFrames(VkwFrameCreateInfo info) {
    VkwCreateFramesReturn result;
    VkwFrameContext ctx;

    if (info.device is null) {
        log!(LogTypes.Error)("Cannot create frames: device is null");
        return result;
    }
    if (info.maxFramesInFlight == 0) {
        log!(LogTypes.Error)("Cannot create frames: maxFramesInFlight must be at least 1");
        return result;
    }

    ctx.device = info.device;

    VkCommandPoolCreateInfo poolInfo = {
        sType: VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
        flags: info.commandPoolFlags,
        queueFamilyIndex: info.graphicsQueueFamilyIndex,
    };
    if (vkCreateCommandPool(info.device, &poolInfo, null, &ctx.commandPool) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to create frame command pool");
        return result;
    }

    size_t count = info.maxFramesInFlight;

    auto cbPtr = cast(VkCommandBuffer*) calloc(count, VkCommandBuffer.sizeof);
    auto iaPtr = cast(VkSemaphore*) calloc(count, VkSemaphore.sizeof);
    auto fencePtr = cast(VkFence*) calloc(count, VkFence.sizeof);
    if (cbPtr is null || iaPtr is null || fencePtr is null) {
        log!(LogTypes.Error)("Failed to allocate frame arrays");
        if (cbPtr !is null) free(cbPtr);
        if (iaPtr !is null) free(iaPtr);
        if (fencePtr !is null) free(fencePtr);
        destroyFrameResources(&ctx);
        return result;
    }

    ctx.commandBuffers = cbPtr[0 .. count];
    ctx.imageAvailableSemaphores = iaPtr[0 .. count];
    ctx.inFlightFences = fencePtr[0 .. count];

    VkCommandBufferAllocateInfo allocInfo = {
        sType: VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        commandPool: ctx.commandPool,
        level: VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        commandBufferCount: cast(uint) count,
    };
    if (vkAllocateCommandBuffers(info.device, &allocInfo, ctx.commandBuffers.ptr) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to allocate frame command buffers");
        destroyFrameResources(&ctx);
        return result;
    }

    VkSemaphoreCreateInfo semaphoreInfo = {
        sType: VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
    };
    VkFenceCreateInfo fenceInfo = {
        sType: VK_STRUCTURE_TYPE_FENCE_CREATE_INFO,
        flags: VK_FENCE_CREATE_SIGNALED_BIT,
    };

    foreach (i; 0 .. count) {
        if (vkCreateSemaphore(info.device, &semaphoreInfo, null, &ctx.imageAvailableSemaphores[i]) != VK_SUCCESS) {
            log!(LogTypes.Error)("Failed to create imageAvailableSemaphore");
            destroyFrameResources(&ctx);
            return result;
        }
        if (vkCreateFence(info.device, &fenceInfo, null, &ctx.inFlightFences[i]) != VK_SUCCESS) {
            log!(LogTypes.Error)("Failed to create inFlightFence");
            destroyFrameResources(&ctx);
            return result;
        }
    }

    result.context = ctx;
    result.success = true;
    return result;
}

void vkwDestroyFrames(ref VkwFrameContext ctx) {
    if (ctx.device is null) {
        ctx = VkwFrameContext.init;
        return;
    }

    vkDeviceWaitIdle(ctx.device);
    destroyFrameResources(&ctx);
}

struct VkwBeginFrameReturn {
    bool success;
    VkResult result = VK_SUCCESS;
    uint frameIndex;
    uint imageIndex;
    VkCommandBuffer commandBuffer;
    VkSemaphore imageAvailableSemaphore;
    VkSemaphore renderFinishedSemaphore;
    VkFence inFlightFence;
}

/// Wait for the current frame slot, acquire the next swapchain image, and
/// begin recording its command buffer. The command buffer is returned in the
/// recording state; the caller must call vkEndCommandBuffer before vkwEndFrame.
VkwBeginFrameReturn vkwBeginFrame(ref VkwFrameContext ctx, VkSwapchainKHR swapchain) {
    VkwBeginFrameReturn result;

    if (ctx.device is null || ctx.frameCount == 0) {
        result.result = VK_ERROR_INITIALIZATION_FAILED;
        log!(LogTypes.Error)("Cannot begin frame: frame context is not initialized");
        return result;
    }
    if (swapchain is VK_NULL_HANDLE) {
        result.result = VK_ERROR_INITIALIZATION_FAILED;
        log!(LogTypes.Error)("Cannot begin frame: swapchain is null");
        return result;
    }

    // Render-finished semaphores are indexed by swapchain image, so make sure
    // all images in the current swapchain have one before acquiring.
    uint swapchainImageCount = 0;
    if (vkGetSwapchainImagesKHR(ctx.device, swapchain, &swapchainImageCount, null) != VK_SUCCESS ||
        swapchainImageCount == 0) {
        log!(LogTypes.Error)("Failed to query swapchain image count");
        result.result = VK_ERROR_INITIALIZATION_FAILED;
        return result;
    }
    if (!ensureRenderFinishedSemaphore(&ctx, swapchainImageCount - 1)) {
        result.result = VK_ERROR_OUT_OF_HOST_MEMORY;
        return result;
    }

    uint frameIndex = ctx.currentFrame % ctx.frameCount;
    VkFence fence = ctx.inFlightFences[frameIndex];

    VkResult waitResult = vkWaitForFences(ctx.device, 1, &fence, VK_TRUE, ulong.max);
    if (waitResult != VK_SUCCESS) {
        if (waitResult != VK_ERROR_DEVICE_LOST)
            log!(LogTypes.Error)("Failed to wait for in-flight fence");
        result.result = waitResult;
        return result;
    }

    uint imageIndex = 0;
    VkSemaphore imageAvailable = ctx.imageAvailableSemaphores[frameIndex];
    VkResult acquireResult = vkAcquireNextImageKHR(
        ctx.device,
        swapchain,
        ulong.max,
        imageAvailable,
        VK_NULL_HANDLE,
        &imageIndex
    );

    if (acquireResult != VK_SUCCESS && acquireResult != VK_SUBOPTIMAL_KHR) {
        if (acquireResult != VK_ERROR_OUT_OF_DATE_KHR)
            log!(LogTypes.Error)("Failed to acquire swapchain image");
        result.result = acquireResult;
        return result;
    }
    if (imageIndex >= ctx.renderFinishedSemaphores.length) {
        log!(LogTypes.Error)("Acquired swapchain image index is out of range");
        result.result = VK_ERROR_INITIALIZATION_FAILED;
        return result;
    }

    VkCommandBuffer commandBuffer = ctx.commandBuffers[frameIndex];
    if (vkResetCommandBuffer(commandBuffer, 0) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to reset frame command buffer");
        result.result = VK_ERROR_UNKNOWN;
        return result;
    }

    VkCommandBufferBeginInfo beginInfo = {
        sType: VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
        flags: VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT,
    };
    if (vkBeginCommandBuffer(commandBuffer, &beginInfo) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to begin frame command buffer");
        result.result = VK_ERROR_UNKNOWN;
        return result;
    }

    result.success = true;
    result.result = acquireResult;
    result.frameIndex = frameIndex;
    result.imageIndex = imageIndex;
    result.commandBuffer = commandBuffer;
    result.imageAvailableSemaphore = imageAvailable;
    result.renderFinishedSemaphore = ctx.renderFinishedSemaphores[imageIndex];
    result.inFlightFence = fence;
    return result;
}

/// Submit the command buffer recorded for frameIndex, signaling the
/// render-finished semaphore associated with imageIndex.
VkResult vkwSubmitFrame(ref VkwFrameContext ctx, uint frameIndex, uint imageIndex, VkQueue graphicsQueue) {
    if (ctx.device is null || frameIndex >= ctx.frameCount || graphicsQueue is null) {
        log!(LogTypes.Error)("Cannot submit frame: invalid frame context or queue");
        return VK_ERROR_INITIALIZATION_FAILED;
    }
    if (imageIndex >= ctx.renderFinishedSemaphores.length) {
        log!(LogTypes.Error)("Cannot submit frame: invalid swapchain image index");
        return VK_ERROR_INITIALIZATION_FAILED;
    }

    VkSemaphore waitSemaphore = ctx.imageAvailableSemaphores[frameIndex];
    VkPipelineStageFlags waitStage = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    VkCommandBuffer commandBuffer = ctx.commandBuffers[frameIndex];
    VkSemaphore signalSemaphore = ctx.renderFinishedSemaphores[imageIndex];
    VkFence fence = ctx.inFlightFences[frameIndex];

    VkSubmitInfo submitInfo = {
        sType: VK_STRUCTURE_TYPE_SUBMIT_INFO,
        waitSemaphoreCount: 1,
        pWaitSemaphores: &waitSemaphore,
        pWaitDstStageMask: &waitStage,
        commandBufferCount: 1,
        pCommandBuffers: &commandBuffer,
        signalSemaphoreCount: 1,
        pSignalSemaphores: &signalSemaphore,
    };

    if (vkResetFences(ctx.device, 1, &fence) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to reset in-flight fence");
        return VK_ERROR_UNKNOWN;
    }

    VkResult res = vkQueueSubmit(graphicsQueue, 1, &submitInfo, fence);
    if (res != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to submit frame");
    }
    return res;
}

/// Present the acquired swapchain image after its render-finished semaphore signals.
VkResult vkwPresentFrame(
    ref VkwFrameContext ctx,
    uint frameIndex,
    VkQueue presentQueue,
    VkSwapchainKHR swapchain,
    uint imageIndex
) {
    if (ctx.device is null || frameIndex >= ctx.frameCount || imageIndex >= ctx.renderFinishedSemaphores.length ||
        presentQueue is null || swapchain is VK_NULL_HANDLE) {
        log!(LogTypes.Error)("Cannot present frame: invalid frame context, queue, or swapchain");
        return VK_ERROR_INITIALIZATION_FAILED;
    }

    VkSemaphore waitSemaphore = ctx.renderFinishedSemaphores[imageIndex];
    VkSwapchainKHR[1] swapchains = [swapchain];

    VkPresentInfoKHR presentInfo = {
        sType: VK_STRUCTURE_TYPE_PRESENT_INFO_KHR,
        waitSemaphoreCount: 1,
        pWaitSemaphores: &waitSemaphore,
        swapchainCount: 1,
        pSwapchains: swapchains.ptr,
        pImageIndices: &imageIndex,
    };

    VkResult res = vkQueuePresentKHR(presentQueue, &presentInfo);
    if (res != VK_SUCCESS && res != VK_SUBOPTIMAL_KHR && res != VK_ERROR_OUT_OF_DATE_KHR) {
        log!(LogTypes.Error)("Failed to present frame");
    }
    return res;
}

/// Convenience helper: submit and present using the frame slot and swapchain
/// image index returned by vkwBeginFrame. Advances the current frame slot.
VkResult vkwEndFrame(
    ref VkwFrameContext ctx,
    uint frameIndex,
    VkQueue graphicsQueue,
    VkQueue presentQueue,
    VkSwapchainKHR swapchain,
    uint imageIndex
) {
    VkResult submitResult = vkwSubmitFrame(ctx, frameIndex, imageIndex, graphicsQueue);
    if (submitResult != VK_SUCCESS) {
        return submitResult;
    }

    VkResult presentResult = vkwPresentFrame(ctx, frameIndex, presentQueue, swapchain, imageIndex);

    if (ctx.frameCount > 0) {
        ctx.currentFrame = (frameIndex + 1) % ctx.frameCount;
    }

    return presentResult;
}
