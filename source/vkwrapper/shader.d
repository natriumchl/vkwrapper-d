module vkwrapper.shader;

import core.stdc.stdlib : getenv;
import core.stdc.string : strlen;
import std.algorithm.searching : startsWith;
import std.file : dirEntries, exists, SpanMode;
import std.path : baseName, buildPath;
import std.string : toStringz;
import bindbc.glslang;
import vkwrapper.console;
import vkwrapper.duolib;

private bool glslangProcessInitialized = false;

private bool tryLoadGlslang(const(char)[] name) {
    auto support = loadGLSLang(toStringz(name));
    return support == GLSLangSupport.v15;
}

private bool tryLoadGlslangFromFlatpak() {
    version (Posix) {
        const(char)* homePtr = getenv("HOME");
        string[] roots;
        if (homePtr !is null) {
            roots ~= buildPath(homePtr[0 .. strlen(homePtr)], ".local/share/flatpak/runtime");
        }
        roots ~= "/var/lib/flatpak/runtime";

        foreach (root; roots) {
            if (!exists(root)) continue;
            try {
                foreach (runtimeEntry; dirEntries(root, SpanMode.shallow)) {
                    if (!runtimeEntry.isDir) continue;
                    foreach (archEntry; dirEntries(runtimeEntry.name, SpanMode.shallow)) {
                        if (!archEntry.isDir) continue;
                        foreach (branchEntry; dirEntries(archEntry.name, SpanMode.shallow)) {
                            if (!branchEntry.isDir) continue;
                            string libRoot = buildPath(branchEntry.name, "active", "files", "lib");
                            if (!exists(libRoot)) continue;
                            foreach (libDir; dirEntries(libRoot, SpanMode.shallow)) {
                                if (!libDir.isDir) continue;
                                foreach (file; dirEntries(libDir.name, SpanMode.shallow)) {
                                    if (!baseName(file.name).startsWith("libglslang.so")) continue;
                                    if (tryLoadGlslang(file.name)) return true;
                                }
                            }
                        }
                    }
                }
            } catch (Exception) {
                // Ignore unreadable runtime directories and keep searching.
            }
        }
    }
    return false;
}

private bool loadGlslangLibrary() {
    // Allow an explicit override for custom installations.
    const(char)* customPath = getenv("GLSLANG_LIBRARY_PATH");
    if (customPath !is null && customPath[0] != '\0') {
        if (tryLoadGlslang(customPath[0 .. strlen(customPath)])) return true;
    }

    version (Windows) {
        immutable string[] candidates = [
            "glslang.dll",
        ];
    } else version (OSX) {
        immutable string[] candidates = [
            "libglslang.dylib",
            "/usr/local/lib/libglslang.dylib",
            "/opt/homebrew/lib/libglslang.dylib",
            "libglslang.16.dylib",
            "libglslang.15.dylib",
        ];
    } else {
        immutable string[] candidates = [
            "libglslang.so",
            "/usr/local/lib/libglslang.so",
            "libglslang.so.17",
            "libglslang.so.16",
            "libglslang.so.15",
            "libglslang.so.14",
            "libglslang.so.13",
            "libglslang.so.12",
        ];
    }

    foreach (candidate; candidates) {
        if (tryLoadGlslang(candidate)) {
            return true;
        }
    }

    // Many distributions ship glslang only inside Flatpak runtimes.
    return tryLoadGlslangFromFlatpak();
}

/// Load the GLSLang library and initialize the compiler process.
/// Safe to call multiple times; initialization is reference-counted by this module.
bool vkwInitializeShaderCompiler() {
    if (glslangProcessInitialized) {
        return true;
    }

    if (!isGLSLangLoaded() && !loadGlslangLibrary()) {
        log!(LogTypes.Error)("Failed to load GLSLang shared library");
        return false;
    }

    if (glslang_initialize_process() == 0) {
        log!(LogTypes.Error)("Failed to initialize GLSLang process");
        return false;
    }

    glslangProcessInitialized = true;
    return true;
}

/// Finalize the GLSLang compiler process. Should be called once at shutdown.
void vkwShutdownShaderCompiler() {
    if (glslangProcessInitialized) {
        glslang_finalize_process();
        glslangProcessInitialized = false;
    }
}

/// Build a resource limits table suitable for Vulkan GLSL shaders.
/// GLSLang's C API requires a valid resource pointer even for simple shaders.
private glslang_resource_t makeDefaultResource() pure nothrow @nogc {
    glslang_resource_t r;

    r.max_lights = 32;
    r.max_clip_planes = 8;
    r.max_texture_units = 32;
    r.max_texture_coords = 32;
    r.max_vertex_attribs = 64;
    r.max_vertex_uniform_components = 4096;
    r.max_varying_floats = 64;
    r.max_vertex_texture_image_units = 32;
    r.max_combined_texture_image_units = 80;
    r.max_texture_image_units = 32;
    r.max_fragment_uniform_components = 4096;
    r.max_draw_buffers = 32;
    r.max_vertex_uniform_vectors = 128;
    r.max_varying_vectors = 8;
    r.max_fragment_uniform_vectors = 16;
    r.max_vertex_output_vectors = 16;
    r.max_fragment_input_vectors = 15;
    r.min_program_texel_offset = -8;
    r.max_program_texel_offset = 7;
    r.max_clip_distances = 8;

    r.max_compute_work_group_count_x = 65535;
    r.max_compute_work_group_count_y = 65535;
    r.max_compute_work_group_count_z = 65535;
    r.max_compute_work_group_size_x = 1024;
    r.max_compute_work_group_size_y = 1024;
    r.max_compute_work_group_size_z = 1024;
    r.max_compute_uniform_components = 4096;
    r.max_compute_texture_image_units = 32;
    r.max_compute_image_uniforms = 8;
    r.max_compute_atomic_counters = 8;
    r.max_compute_atomic_counter_buffers = 1;

    r.max_varying_components = 128;
    r.max_vertex_output_components = 64;
    r.max_geometry_input_components = 64;
    r.max_geometry_output_components = 128;
    r.max_fragment_input_components = 128;
    r.max_image_units = 8;
    r.max_combined_image_units_and_fragment_outputs = 8;
    r.max_combined_shader_output_resources = 8;
    r.max_image_samples = 8;
    r.max_vertex_image_uniforms = 8;
    r.max_tess_control_image_uniforms = 8;
    r.max_tess_evaluation_image_uniforms = 8;
    r.max_geometry_image_uniforms = 8;
    r.max_fragment_image_uniforms = 8;
    r.max_combined_image_uniforms = 8;

    r.max_geometry_texture_image_units = 16;
    r.max_geometry_output_vertices = 256;
    r.max_geometry_total_output_components = 1024;
    r.max_geometry_uniform_components = 4096;
    r.max_geometry_varying_components = 64;

    r.max_tess_control_input_components = 64;
    r.max_tess_control_output_components = 64;
    r.max_tess_control_texture_image_units = 16;
    r.max_tess_control_uniform_components = 4096;
    r.max_tess_control_total_output_components = 1024;
    r.max_tess_evaluation_input_components = 64;
    r.max_tess_evaluation_output_components = 64;
    r.max_tess_evaluation_texture_image_units = 16;
    r.max_tess_evaluation_uniform_components = 4096;
    r.max_tess_patch_components = 128;
    r.max_patch_vertices = 32;
    r.max_tess_gen_level = 64;

    r.max_viewports = 16;
    r.max_vertex_atomic_counters = 8;
    r.max_tess_control_atomic_counters = 8;
    r.max_tess_evaluation_atomic_counters = 8;
    r.max_geometry_atomic_counters = 8;
    r.max_fragment_atomic_counters = 8;
    r.max_combined_atomic_counters = 8;
    r.max_atomic_counter_bindings = 8;
    r.max_vertex_atomic_counter_buffers = 1;
    r.max_tess_control_atomic_counter_buffers = 1;
    r.max_tess_evaluation_atomic_counter_buffers = 1;
    r.max_geometry_atomic_counter_buffers = 1;
    r.max_fragment_atomic_counter_buffers = 1;
    r.max_combined_atomic_counter_buffers = 1;
    r.max_atomic_counter_buffer_size = 4096;

    r.max_transform_feedback_buffers = 4;
    r.max_transform_feedback_interleaved_components = 128;
    r.max_cull_distances = 8;
    r.max_combined_clip_and_cull_distances = 8;
    r.max_samples = 8;

    r.max_mesh_output_vertices_nv = 256;
    r.max_mesh_output_primitives_nv = 512;
    r.max_mesh_work_group_size_x_nv = 32;
    r.max_mesh_work_group_size_y_nv = 32;
    r.max_mesh_work_group_size_z_nv = 32;
    r.max_task_work_group_size_x_nv = 32;
    r.max_task_work_group_size_y_nv = 32;
    r.max_task_work_group_size_z_nv = 32;
    r.max_mesh_view_count_nv = 32;
    r.max_mesh_output_vertices_ext = 256;
    r.max_mesh_output_primitives_ext = 512;
    r.max_mesh_work_group_size_x_ext = 32;
    r.max_mesh_work_group_size_y_ext = 32;
    r.max_mesh_work_group_size_z_ext = 32;
    r.max_task_work_group_size_x_ext = 32;
    r.max_task_work_group_size_y_ext = 32;
    r.max_task_work_group_size_z_ext = 32;
    r.max_mesh_view_count_ext = 32;
    r.max_dual_source_draw_buffers_ext = 1;

    r.limits.non_inductive_for_loops = true;
    r.limits.while_loops = true;
    r.limits.do_while_loops = true;
    r.limits.general_uniform_indexing = true;
    r.limits.general_attribute_matrix_vector_indexing = true;
    r.limits.general_varying_indexing = true;
    r.limits.general_sampler_indexing = true;
    r.limits.general_variable_indexing = true;
    r.limits.general_constant_matrix_vector_indexing = true;

    return r;
}

private glslang_stage_t toGlslangStage(VkShaderStageFlagBits stage) nothrow @nogc {
    switch (stage) {
        case VK_SHADER_STAGE_VERTEX_BIT:
            return GLSLANG_STAGE_VERTEX;
        case VK_SHADER_STAGE_TESSELLATION_CONTROL_BIT:
            return GLSLANG_STAGE_TESSCONTROL;
        case VK_SHADER_STAGE_TESSELLATION_EVALUATION_BIT:
            return GLSLANG_STAGE_TESSEVALUATION;
        case VK_SHADER_STAGE_GEOMETRY_BIT:
            return GLSLANG_STAGE_GEOMETRY;
        case VK_SHADER_STAGE_FRAGMENT_BIT:
            return GLSLANG_STAGE_FRAGMENT;
        case VK_SHADER_STAGE_COMPUTE_BIT:
            return GLSLANG_STAGE_COMPUTE;
        case VK_SHADER_STAGE_RAYGEN_BIT_KHR:
            return GLSLANG_STAGE_RAYGEN;
        case VK_SHADER_STAGE_INTERSECTION_BIT_KHR:
            return GLSLANG_STAGE_INTERSECT;
        case VK_SHADER_STAGE_ANY_HIT_BIT_KHR:
            return GLSLANG_STAGE_ANYHIT;
        case VK_SHADER_STAGE_CLOSEST_HIT_BIT_KHR:
            return GLSLANG_STAGE_CLOSESTHIT;
        case VK_SHADER_STAGE_MISS_BIT_KHR:
            return GLSLANG_STAGE_MISS;
        case VK_SHADER_STAGE_CALLABLE_BIT_KHR:
            return GLSLANG_STAGE_CALLABLE;
        case VK_SHADER_STAGE_TASK_BIT_EXT:
            return GLSLANG_STAGE_TASK;
        case VK_SHADER_STAGE_MESH_BIT_EXT:
            return GLSLANG_STAGE_MESH;
        default:
            return -1;
    }
}

private string copyCString(const(char)* s) {
    if (s is null) return null;
    return s[0 .. strlen(s)].idup;
}

struct VkwCompileGLSLResult {
    bool success;
    uint[] spirv;
    string infoLog;
}

/// Compile a GLSL source string to SPIR-V using GLSLang.
VkwCompileGLSLResult vkwCompileGLSL(
    const(char)[] source,
    VkShaderStageFlagBits stage,
    int glslVersion = 450
) {
    VkwCompileGLSLResult result;

    if (source.length == 0) {
        result.infoLog = "Shader source is empty";
        log!(LogTypes.Error)("Shader compilation failed: source is empty");
        return result;
    }

    if (!vkwInitializeShaderCompiler()) {
        result.infoLog = "Failed to initialize GLSLang";
        return result;
    }

    auto glslangStage = toGlslangStage(stage);
    if (glslangStage < 0) {
        result.infoLog = "Unsupported shader stage";
        log!(LogTypes.Error)("Shader compilation failed: unsupported shader stage");
        return result;
    }

    // GLSLang expects a null-terminated source string.
    auto code = source ~ '\0';
    auto resource = makeDefaultResource();

    glslang_input_t input;
    input.language = GLSLANG_SOURCE_GLSL;
    input.stage = glslangStage;
    input.client = GLSLANG_CLIENT_VULKAN;
    input.client_version = cast(glslang_target_client_version_t) ((1 << 22) | (3 << 12));
    input.target_language = GLSLANG_TARGET_SPV;
    input.target_language_version = GLSLANG_TARGET_SPV_1_6;
    input.code = code.ptr;
    input.default_version = glslVersion;
    input.default_profile = GLSLANG_CORE_PROFILE;
    input.force_default_version_and_profile = 1;
    input.forward_compatible = 0;
    input.messages = GLSLANG_MSG_DEFAULT_BIT;
    input.resource = &resource;

    auto shader = glslang_shader_create(&input);
    if (shader is null) {
        result.infoLog = "Failed to create GLSLang shader";
        log!(LogTypes.Error)(i"Shader compilation failed: $(result.infoLog)");
        return result;
    }
    scope(exit) glslang_shader_delete(shader);

    if (!glslang_shader_preprocess(shader, &input)) {
        result.infoLog = copyCString(glslang_shader_get_info_log(shader));
        if (result.infoLog.length == 0) result.infoLog = "GLSLang preprocessing failed";
        log!(LogTypes.Error)(i"Shader preprocessing failed: $(result.infoLog)");
        return result;
    }

    if (!glslang_shader_parse(shader, &input)) {
        result.infoLog = copyCString(glslang_shader_get_info_log(shader));
        if (result.infoLog.length == 0) result.infoLog = "GLSLang parsing failed";
        log!(LogTypes.Error)(i"Shader parsing failed: $(result.infoLog)");
        return result;
    }

    auto program = glslang_program_create();
    if (program is null) {
        result.infoLog = "Failed to create GLSLang program";
        log!(LogTypes.Error)(i"Shader compilation failed: $(result.infoLog)");
        return result;
    }
    scope(exit) glslang_program_delete(program);

    glslang_program_add_shader(program, shader);

    if (!glslang_program_link(program, GLSLANG_MSG_DEFAULT_BIT)) {
        auto programLog = copyCString(glslang_program_get_info_log(program));
        auto shaderLog = copyCString(glslang_shader_get_info_log(shader));
        result.infoLog = programLog.length ? programLog : shaderLog;
        if (result.infoLog.length == 0) result.infoLog = "GLSLang linking failed";
        log!(LogTypes.Error)(i"Shader linking failed: $(result.infoLog)");
        return result;
    }

    glslang_program_SPIRV_generate(program, glslangStage);
    size_t spirvSize = glslang_program_SPIRV_get_size(program);
    if (spirvSize == 0) {
        result.infoLog = copyCString(glslang_program_SPIRV_get_messages(program));
        if (result.infoLog.length == 0) result.infoLog = "GLSLang produced no SPIR-V";
        log!(LogTypes.Error)(i"Shader SPIR-V generation failed: $(result.infoLog)");
        return result;
    }

    result.spirv = new uint[spirvSize];
    glslang_program_SPIRV_get(program, result.spirv.ptr);
    result.success = true;
    return result;
}

struct VkwCreateShaderModuleReturn {
    bool success;
    VkShaderModule shaderModule;
}

/// Create a VkShaderModule from SPIR-V code.
VkwCreateShaderModuleReturn vkwCreateShaderModule(VkDevice device, const(uint)[] spirv) {
    VkwCreateShaderModuleReturn result;

    if (device is null) {
        log!(LogTypes.Error)("Cannot create shader module: device is null");
        return result;
    }
    if (spirv.length == 0) {
        log!(LogTypes.Error)("Cannot create shader module: SPIR-V is empty");
        return result;
    }

    VkShaderModuleCreateInfo createInfo = {
        sType: VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        codeSize: spirv.length * uint.sizeof,
        pCode: spirv.ptr,
    };

    if (vkCreateShaderModule(device, &createInfo, null, &result.shaderModule) != VK_SUCCESS) {
        log!(LogTypes.Error)("Failed to create shader module");
        return result;
    }

    result.success = true;
    return result;
}

/// Compile GLSL and immediately create a VkShaderModule from the resulting SPIR-V.
VkwCreateShaderModuleReturn vkwCompileShader(
    VkDevice device,
    const(char)[] source,
    VkShaderStageFlagBits stage,
    int glslVersion = 450
) {
    auto compiled = vkwCompileGLSL(source, stage, glslVersion);
    if (!compiled.success) {
        VkwCreateShaderModuleReturn failed;
        return failed;
    }
    return vkwCreateShaderModule(device, compiled.spirv);
}

void vkwDestroyShaderModule(VkDevice device, VkShaderModule shaderModule) {
    if (device !is null && shaderModule !is VK_NULL_HANDLE) {
        vkDestroyShaderModule(device, shaderModule, null);
    }
}
