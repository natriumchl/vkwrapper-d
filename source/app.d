import vkwrapper;
import vkwrapper.wrapper2;

private vkwShader vertexShaderSource = `
#version 450
void main() {
    vec2 positions[3] = vec2[](
        vec2(0.0, -0.5),
        vec2(0.5, 0.5),
        vec2(-0.5, 0.5)
    );
    gl_Position = vec4(positions[gl_VertexIndex], 0.0, 1.0);
}
`;

private vkwShader fragmentShaderSource = `
#version 450
layout(location = 0) out vec4 outColor;
void main() {
    outColor = vec4(1.0, 0.45, 0.2, 1.0);
}
`;

int main() {
    SDL_Window* window = vkwCreateWindow("vkwrapper-d triangle demo", 1280, 720);
    if (window is null) return 1;
    scope(exit) { vkwDestroyWindow(window); vkwShutdownWindow(); }

    auto prep = vkw2PrepareVkw(window);
    if (!prep.success) return 1;
    scope(exit) vkw2DestroyPreparedVkw(prep.ctx);

    VkwFrameCreateInfo frameInfo = {
        device: prep.ctx.device,
        graphicsQueueFamilyIndex: prep.ctx.graphicsQueueFamilyIndex,
        maxFramesInFlight: 2,
    };
    auto framesResult = vkwCreateFrames(frameInfo);
    if (!framesResult.success) return 1;
    scope(exit) vkwDestroyFrames(framesResult.context);

    scope(exit) vkwShutdownShaderCompiler();

    auto vertexShader = vkwCompileShader(prep.ctx.device, vertexShaderSource, VK_SHADER_STAGE_VERTEX_BIT);
    if (!vertexShader.success) return 1;
    scope(exit) vkwDestroyShaderModule(prep.ctx.device, vertexShader.shaderModule);

    auto fragmentShader = vkwCompileShader(prep.ctx.device, fragmentShaderSource, VK_SHADER_STAGE_FRAGMENT_BIT);
    if (!fragmentShader.success) return 1;
    scope(exit) vkwDestroyShaderModule(prep.ctx.device, fragmentShader.shaderModule);

    VkwGraphicsPipelineCreateInfo pipeInfo = {
        device: prep.ctx.device,
        vertexShader: vertexShader.shaderModule,
        fragmentShader: fragmentShader.shaderModule,
        colorFormat: prep.ctx.swapchain.imageFormat,
    };
    auto pipe = vkwCreateGraphicsPipeline(pipeInfo);
    if (!pipe.success) return 1;
    scope(exit) {
        vkDeviceWaitIdle(prep.ctx.device);
        vkwDestroyGraphicsPipeline(prep.ctx.device, pipe.pipeline, pipe.layout);
    }

    bool running = true;
    bool needRecreateSwapchain = false;
    SDL_Event event;

    while (running) {
        while (SDL_PollEvent(&event)) {
            if (event.type == SDL_EventType.SDL_EVENT_QUIT ||
                event.type == SDL_EventType.SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                running = false;
            } else if (event.type == SDL_EventType.SDL_EVENT_WINDOW_RESIZED ||
                       event.type == SDL_EventType.SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED) {
                needRecreateSwapchain = true;
            }
        }
        if (!running) break;

        if (needRecreateSwapchain) {
            VkwRec2 size = vkwGetWindowSize(window);
            if (size.width == 0 || size.height == 0) {
                SDL_Delay(16);
                continue;
            }
            if (!vkwRecreateSwapchain(prep.ctx.swapchainInfo, prep.ctx.swapchain, window)) break;
            needRecreateSwapchain = false;
        }

        auto begin = vkwBeginFrame(framesResult.context, prep.ctx.swapchain.swapchain);
        if (!begin.success) {
            if (begin.result == VK_ERROR_OUT_OF_DATE_KHR) {
                needRecreateSwapchain = true;
                continue;
            }
            break;
        }

        vkw2BeginSwapchainPass(begin.commandBuffer, prep.ctx.swapchain, begin.imageIndex);
        vkCmdBindPipeline(begin.commandBuffer, VK_PIPELINE_BIND_POINT_GRAPHICS, pipe.pipeline);
        vkCmdDraw(begin.commandBuffer, 3, 1, 0, 0);
        vkw2EndSwapchainPass(begin.commandBuffer, prep.ctx.swapchain, begin.imageIndex);

        VkResult presentResult = vkwEndFrame(
            framesResult.context,
            begin.frameIndex,
            prep.ctx.graphicsQueue,
            prep.ctx.presentQueue,
            prep.ctx.swapchain.swapchain,
            begin.imageIndex
        );

        if (presentResult == VK_ERROR_OUT_OF_DATE_KHR ||
            presentResult == VK_SUBOPTIMAL_KHR ||
            begin.result == VK_SUBOPTIMAL_KHR) {
            needRecreateSwapchain = true;
        } else if (presentResult != VK_SUCCESS) {
            break;
        }
    }

    return 0;
}
