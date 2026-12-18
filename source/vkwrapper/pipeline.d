module vkwrapper.pipeline;
import vkwrapper;

struct VkwGraphicsPipelineCreateInfo {
    VkDevice device;
    VkShaderModule vertexShader;
    VkShaderModule fragmentShader;
    VkFormat colorFormat;
    VkPrimitiveTopology topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    VkCullModeFlags cullMode = VK_CULL_MODE_NONE;
    VkPolygonMode polygonMode = VK_POLYGON_MODE_FILL;
    bool enableAlphaBlend = false;
    const(VkPushConstantRange)[] pushConstants = null;
    const(VkDescriptorSetLayout)[] descriptorSetLayouts = null;
    const(VkVertexInputBindingDescription)[] vertexBindings = null;
    const(VkVertexInputAttributeDescription)[] vertexAttributes = null;
}

struct VkwCreateGraphicsPipelineReturn {
    bool success;
    VkPipelineLayout layout;
    VkPipeline pipeline;
}

VkwCreateGraphicsPipelineReturn vkwCreateGraphicsPipeline(VkwGraphicsPipelineCreateInfo info) {
    VkwCreateGraphicsPipelineReturn result;

    VkPipelineLayoutCreateInfo layoutInfo = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
        setLayoutCount: cast(uint) info.descriptorSetLayouts.length,
        pSetLayouts: info.descriptorSetLayouts.ptr,
        pushConstantRangeCount: cast(uint) info.pushConstants.length,
        pPushConstantRanges: info.pushConstants.ptr,
    };
    if (vkCreatePipelineLayout(info.device, &layoutInfo, null, &result.layout) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to create pipeline layout");
        return result;
    }

    VkPipelineShaderStageCreateInfo[2] stages = [
        {
            sType: VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
            stage: VK_SHADER_STAGE_VERTEX_BIT,
            Module: info.vertexShader,
            pName: "main".ptr,
        },
        {
            sType: VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
            stage: VK_SHADER_STAGE_FRAGMENT_BIT,
            Module: info.fragmentShader,
            pName: "main".ptr,
        },
    ];

    VkPipelineVertexInputStateCreateInfo vertexInput = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_VERTEX_INPUT_STATE_CREATE_INFO,
        vertexBindingDescriptionCount: cast(uint) info.vertexBindings.length,
        pVertexBindingDescriptions: info.vertexBindings.ptr,
        vertexAttributeDescriptionCount: cast(uint) info.vertexAttributes.length,
        pVertexAttributeDescriptions: info.vertexAttributes.ptr,
    };

    VkPipelineInputAssemblyStateCreateInfo inputAssembly = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_INPUT_ASSEMBLY_STATE_CREATE_INFO,
        topology: info.topology,
    };

    VkPipelineViewportStateCreateInfo viewportState = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_VIEWPORT_STATE_CREATE_INFO,
        viewportCount: 1,
        scissorCount: 1,
    };

    VkPipelineRasterizationStateCreateInfo rasterizer = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_RASTERIZATION_STATE_CREATE_INFO,
        polygonMode: info.polygonMode,
        cullMode: info.cullMode,
        frontFace: VK_FRONT_FACE_COUNTER_CLOCKWISE,
        lineWidth: 1.0f,
    };

    VkPipelineMultisampleStateCreateInfo multisampling = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_MULTISAMPLE_STATE_CREATE_INFO,
        rasterizationSamples: VK_SAMPLE_COUNT_1_BIT,
    };

    VkPipelineColorBlendAttachmentState colorAttachment = {
        blendEnable: info.enableAlphaBlend ? VK_TRUE : VK_FALSE,
        srcColorBlendFactor: VK_BLEND_FACTOR_SRC_ALPHA,
        dstColorBlendFactor: VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA,
        colorBlendOp: VK_BLEND_OP_ADD,
        srcAlphaBlendFactor: VK_BLEND_FACTOR_ONE,
        dstAlphaBlendFactor: VK_BLEND_FACTOR_ZERO,
        alphaBlendOp: VK_BLEND_OP_ADD,
        colorWriteMask: VK_COLOR_COMPONENT_R_BIT | VK_COLOR_COMPONENT_G_BIT |
            VK_COLOR_COMPONENT_B_BIT | VK_COLOR_COMPONENT_A_BIT,
    };

    VkPipelineColorBlendStateCreateInfo colorBlending = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO,
        attachmentCount: 1,
        pAttachments: &colorAttachment,
    };

    VkDynamicState[2] dynamicStates = [VK_DYNAMIC_STATE_VIEWPORT, VK_DYNAMIC_STATE_SCISSOR];
    VkPipelineDynamicStateCreateInfo dynamicState = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO,
        dynamicStateCount: dynamicStates.length,
        pDynamicStates: dynamicStates.ptr,
    };

    VkPipelineRenderingCreateInfo renderingInfo = {
        sType: VK_STRUCTURE_TYPE_PIPELINE_RENDERING_CREATE_INFO,
        colorAttachmentCount: 1,
        pColorAttachmentFormats: &info.colorFormat,
    };

    VkGraphicsPipelineCreateInfo pipelineInfo = {
        sType: VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO,
        pNext: &renderingInfo,
        stageCount: stages.length,
        pStages: stages.ptr,
        pVertexInputState: &vertexInput,
        pInputAssemblyState: &inputAssembly,
        pViewportState: &viewportState,
        pRasterizationState: &rasterizer,
        pMultisampleState: &multisampling,
        pColorBlendState: &colorBlending,
        pDynamicState: &dynamicState,
        layout: result.layout,
        renderPass: VK_NULL_HANDLE,
    };

    if (vkCreateGraphicsPipelines(info.device, VK_NULL_HANDLE, 1, &pipelineInfo, null, &result.pipeline) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to create graphics pipeline");
        vkDestroyPipelineLayout(info.device, result.layout, null);
        result.layout = VK_NULL_HANDLE;
        return result;
    }

    result.success = true;
    return result;
}

void vkwDestroyGraphicsPipeline(VkDevice device, VkPipeline pipeline, VkPipelineLayout layout) {
    if (device is null) return;
    if (pipeline !is VK_NULL_HANDLE) vkDestroyPipeline(device, pipeline, null);
    if (layout !is VK_NULL_HANDLE) vkDestroyPipelineLayout(device, layout, null);
}
