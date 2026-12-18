module vkwrapper.datatype;

struct VkwRec2 {
    uint width;
    uint height;
}

alias vkwShader = const string;
alias vkwNonConstShader = string;