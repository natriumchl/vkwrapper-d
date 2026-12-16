module vkwrapper.vma;

public import erupted;
import core.stdc.stdio;

nothrow @nogc:

// Handles
struct VmaAllocator_T;
alias VmaAllocator = VmaAllocator_T*;
struct VmaPool_T;
alias VmaPool = VmaPool_T*;
struct VmaAllocation_T;
alias VmaAllocation = VmaAllocation_T*;
struct VmaDefragmentationContext_T;
alias VmaDefragmentationContext = VmaDefragmentationContext_T*;
struct VmaVirtualBlock_T;
alias VmaVirtualBlock = VmaVirtualBlock_T*;
version (D_LP64) {
    struct VmaVirtualAllocation_T;
    alias VmaVirtualAllocation = VmaVirtualAllocation_T*;
} else {
    alias VmaVirtualAllocation = ulong;
}

enum VmaAllocatorCreateFlagBits : uint {
    VMA_ALLOCATOR_CREATE_EXTERNALLY_SYNCHRONIZED_BIT = 0x00000001,
    VMA_ALLOCATOR_CREATE_KHR_DEDICATED_ALLOCATION_BIT = 0x00000002,
    VMA_ALLOCATOR_CREATE_KHR_BIND_MEMORY2_BIT = 0x00000004,
    VMA_ALLOCATOR_CREATE_EXT_MEMORY_BUDGET_BIT = 0x00000008,
    VMA_ALLOCATOR_CREATE_AMD_DEVICE_COHERENT_MEMORY_BIT = 0x00000010,
    VMA_ALLOCATOR_CREATE_BUFFER_DEVICE_ADDRESS_BIT = 0x00000020,
    VMA_ALLOCATOR_CREATE_EXT_MEMORY_PRIORITY_BIT = 0x00000040,
    VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE4_BIT = 0x00000080,
    VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE5_BIT = 0x00000100,
    VMA_ALLOCATOR_CREATE_KHR_EXTERNAL_MEMORY_WIN32_BIT = 0x00000200,
    VMA_ALLOCATOR_CREATE_KHR_EXTENDED_FLAGS_BIT = 0x00000400,
    VMA_ALLOCATOR_CREATE_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_ALLOCATOR_CREATE_EXTERNALLY_SYNCHRONIZED_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_EXTERNALLY_SYNCHRONIZED_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_DEDICATED_ALLOCATION_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_DEDICATED_ALLOCATION_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_BIND_MEMORY2_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_BIND_MEMORY2_BIT;
enum VMA_ALLOCATOR_CREATE_EXT_MEMORY_BUDGET_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_EXT_MEMORY_BUDGET_BIT;
enum VMA_ALLOCATOR_CREATE_AMD_DEVICE_COHERENT_MEMORY_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_AMD_DEVICE_COHERENT_MEMORY_BIT;
enum VMA_ALLOCATOR_CREATE_BUFFER_DEVICE_ADDRESS_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_BUFFER_DEVICE_ADDRESS_BIT;
enum VMA_ALLOCATOR_CREATE_EXT_MEMORY_PRIORITY_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_EXT_MEMORY_PRIORITY_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE4_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE4_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE5_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_MAINTENANCE5_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_EXTERNAL_MEMORY_WIN32_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_EXTERNAL_MEMORY_WIN32_BIT;
enum VMA_ALLOCATOR_CREATE_KHR_EXTENDED_FLAGS_BIT = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_KHR_EXTENDED_FLAGS_BIT;
enum VMA_ALLOCATOR_CREATE_FLAG_BITS_MAX_ENUM = VmaAllocatorCreateFlagBits.VMA_ALLOCATOR_CREATE_FLAG_BITS_MAX_ENUM;

enum VmaMemoryUsage : uint {
    VMA_MEMORY_USAGE_UNKNOWN = 0x00000000,
    VMA_MEMORY_USAGE_GPU_ONLY = 0x00000001,
    VMA_MEMORY_USAGE_CPU_ONLY = 0x00000002,
    VMA_MEMORY_USAGE_CPU_TO_GPU = 0x00000003,
    VMA_MEMORY_USAGE_GPU_TO_CPU = 0x00000004,
    VMA_MEMORY_USAGE_CPU_COPY = 0x00000005,
    VMA_MEMORY_USAGE_GPU_LAZILY_ALLOCATED = 0x00000006,
    VMA_MEMORY_USAGE_AUTO = 0x00000007,
    VMA_MEMORY_USAGE_AUTO_PREFER_DEVICE = 0x00000008,
    VMA_MEMORY_USAGE_AUTO_PREFER_HOST = 0x00000009,
    VMA_MEMORY_USAGE_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_MEMORY_USAGE_UNKNOWN = VmaMemoryUsage.VMA_MEMORY_USAGE_UNKNOWN;
enum VMA_MEMORY_USAGE_GPU_ONLY = VmaMemoryUsage.VMA_MEMORY_USAGE_GPU_ONLY;
enum VMA_MEMORY_USAGE_CPU_ONLY = VmaMemoryUsage.VMA_MEMORY_USAGE_CPU_ONLY;
enum VMA_MEMORY_USAGE_CPU_TO_GPU = VmaMemoryUsage.VMA_MEMORY_USAGE_CPU_TO_GPU;
enum VMA_MEMORY_USAGE_GPU_TO_CPU = VmaMemoryUsage.VMA_MEMORY_USAGE_GPU_TO_CPU;
enum VMA_MEMORY_USAGE_CPU_COPY = VmaMemoryUsage.VMA_MEMORY_USAGE_CPU_COPY;
enum VMA_MEMORY_USAGE_GPU_LAZILY_ALLOCATED = VmaMemoryUsage.VMA_MEMORY_USAGE_GPU_LAZILY_ALLOCATED;
enum VMA_MEMORY_USAGE_AUTO = VmaMemoryUsage.VMA_MEMORY_USAGE_AUTO;
enum VMA_MEMORY_USAGE_AUTO_PREFER_DEVICE = VmaMemoryUsage.VMA_MEMORY_USAGE_AUTO_PREFER_DEVICE;
enum VMA_MEMORY_USAGE_AUTO_PREFER_HOST = VmaMemoryUsage.VMA_MEMORY_USAGE_AUTO_PREFER_HOST;
enum VMA_MEMORY_USAGE_MAX_ENUM = VmaMemoryUsage.VMA_MEMORY_USAGE_MAX_ENUM;

enum VmaAllocationCreateFlagBits : uint {
    VMA_ALLOCATION_CREATE_DEDICATED_MEMORY_BIT = 0x00000001,
    VMA_ALLOCATION_CREATE_NEVER_ALLOCATE_BIT = 0x00000002,
    VMA_ALLOCATION_CREATE_MAPPED_BIT = 0x00000004,
    VMA_ALLOCATION_CREATE_USER_DATA_COPY_STRING_BIT = 0x00000020,
    VMA_ALLOCATION_CREATE_UPPER_ADDRESS_BIT = 0x00000040,
    VMA_ALLOCATION_CREATE_DONT_BIND_BIT = 0x00000080,
    VMA_ALLOCATION_CREATE_WITHIN_BUDGET_BIT = 0x00000100,
    VMA_ALLOCATION_CREATE_CAN_ALIAS_BIT = 0x00000200,
    VMA_ALLOCATION_CREATE_HOST_ACCESS_SEQUENTIAL_WRITE_BIT = 0x00000400,
    VMA_ALLOCATION_CREATE_HOST_ACCESS_RANDOM_BIT = 0x00000800,
    VMA_ALLOCATION_CREATE_HOST_ACCESS_ALLOW_TRANSFER_INSTEAD_BIT = 0x00001000,
    VMA_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT = 0x00010000,
    VMA_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT = 0x00020000,
    VMA_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT = 0x00040000,
    VMA_ALLOCATION_CREATE_STRATEGY_BEST_FIT_BIT = 0x00010000,
    VMA_ALLOCATION_CREATE_STRATEGY_FIRST_FIT_BIT = 0x00020000,
    VMA_ALLOCATION_CREATE_STRATEGY_MASK = 0x00070000,
    VMA_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_ALLOCATION_CREATE_DEDICATED_MEMORY_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_DEDICATED_MEMORY_BIT;
enum VMA_ALLOCATION_CREATE_NEVER_ALLOCATE_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_NEVER_ALLOCATE_BIT;
enum VMA_ALLOCATION_CREATE_MAPPED_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_MAPPED_BIT;
enum VMA_ALLOCATION_CREATE_USER_DATA_COPY_STRING_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_USER_DATA_COPY_STRING_BIT;
enum VMA_ALLOCATION_CREATE_UPPER_ADDRESS_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_UPPER_ADDRESS_BIT;
enum VMA_ALLOCATION_CREATE_DONT_BIND_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_DONT_BIND_BIT;
enum VMA_ALLOCATION_CREATE_WITHIN_BUDGET_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_WITHIN_BUDGET_BIT;
enum VMA_ALLOCATION_CREATE_CAN_ALIAS_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_CAN_ALIAS_BIT;
enum VMA_ALLOCATION_CREATE_HOST_ACCESS_SEQUENTIAL_WRITE_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_HOST_ACCESS_SEQUENTIAL_WRITE_BIT;
enum VMA_ALLOCATION_CREATE_HOST_ACCESS_RANDOM_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_HOST_ACCESS_RANDOM_BIT;
enum VMA_ALLOCATION_CREATE_HOST_ACCESS_ALLOW_TRANSFER_INSTEAD_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_HOST_ACCESS_ALLOW_TRANSFER_INSTEAD_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_BEST_FIT_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_BEST_FIT_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_FIRST_FIT_BIT = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_FIRST_FIT_BIT;
enum VMA_ALLOCATION_CREATE_STRATEGY_MASK = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_STRATEGY_MASK;
enum VMA_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM = VmaAllocationCreateFlagBits.VMA_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM;

enum VmaPoolCreateFlagBits : uint {
    VMA_POOL_CREATE_IGNORE_BUFFER_IMAGE_GRANULARITY_BIT = 0x00000002,
    VMA_POOL_CREATE_LINEAR_ALGORITHM_BIT = 0x00000004,
    VMA_POOL_CREATE_ALGORITHM_MASK = 0x00000004,
    VMA_POOL_CREATE_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_POOL_CREATE_IGNORE_BUFFER_IMAGE_GRANULARITY_BIT = VmaPoolCreateFlagBits.VMA_POOL_CREATE_IGNORE_BUFFER_IMAGE_GRANULARITY_BIT;
enum VMA_POOL_CREATE_LINEAR_ALGORITHM_BIT = VmaPoolCreateFlagBits.VMA_POOL_CREATE_LINEAR_ALGORITHM_BIT;
enum VMA_POOL_CREATE_ALGORITHM_MASK = VmaPoolCreateFlagBits.VMA_POOL_CREATE_ALGORITHM_MASK;
enum VMA_POOL_CREATE_FLAG_BITS_MAX_ENUM = VmaPoolCreateFlagBits.VMA_POOL_CREATE_FLAG_BITS_MAX_ENUM;

enum VmaDefragmentationFlagBits : uint {
    VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FAST_BIT = 0x00000001,
    VMA_DEFRAGMENTATION_FLAG_ALGORITHM_BALANCED_BIT = 0x00000002,
    VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FULL_BIT = 0x00000004,
    VMA_DEFRAGMENTATION_FLAG_ALGORITHM_EXTENSIVE_BIT = 0x00000008,
    VMA_DEFRAGMENTATION_FLAG_ALGORITHM_MASK = 0x0000000F,
    VMA_DEFRAGMENTATION_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FAST_BIT = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FAST_BIT;
enum VMA_DEFRAGMENTATION_FLAG_ALGORITHM_BALANCED_BIT = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_ALGORITHM_BALANCED_BIT;
enum VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FULL_BIT = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_ALGORITHM_FULL_BIT;
enum VMA_DEFRAGMENTATION_FLAG_ALGORITHM_EXTENSIVE_BIT = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_ALGORITHM_EXTENSIVE_BIT;
enum VMA_DEFRAGMENTATION_FLAG_ALGORITHM_MASK = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_ALGORITHM_MASK;
enum VMA_DEFRAGMENTATION_FLAG_BITS_MAX_ENUM = VmaDefragmentationFlagBits.VMA_DEFRAGMENTATION_FLAG_BITS_MAX_ENUM;

enum VmaDefragmentationMoveOperation : uint {
    VMA_DEFRAGMENTATION_MOVE_OPERATION_COPY = 0x00000000,
    VMA_DEFRAGMENTATION_MOVE_OPERATION_IGNORE = 0x00000001,
    VMA_DEFRAGMENTATION_MOVE_OPERATION_DESTROY = 0x00000002,
}
enum VMA_DEFRAGMENTATION_MOVE_OPERATION_COPY = VmaDefragmentationMoveOperation.VMA_DEFRAGMENTATION_MOVE_OPERATION_COPY;
enum VMA_DEFRAGMENTATION_MOVE_OPERATION_IGNORE = VmaDefragmentationMoveOperation.VMA_DEFRAGMENTATION_MOVE_OPERATION_IGNORE;
enum VMA_DEFRAGMENTATION_MOVE_OPERATION_DESTROY = VmaDefragmentationMoveOperation.VMA_DEFRAGMENTATION_MOVE_OPERATION_DESTROY;

enum VmaVirtualBlockCreateFlagBits : uint {
    VMA_VIRTUAL_BLOCK_CREATE_LINEAR_ALGORITHM_BIT = 0x00000001,
    VMA_VIRTUAL_BLOCK_CREATE_ALGORITHM_MASK = 0x00000001,
    VMA_VIRTUAL_BLOCK_CREATE_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_VIRTUAL_BLOCK_CREATE_LINEAR_ALGORITHM_BIT = VmaVirtualBlockCreateFlagBits.VMA_VIRTUAL_BLOCK_CREATE_LINEAR_ALGORITHM_BIT;
enum VMA_VIRTUAL_BLOCK_CREATE_ALGORITHM_MASK = VmaVirtualBlockCreateFlagBits.VMA_VIRTUAL_BLOCK_CREATE_ALGORITHM_MASK;
enum VMA_VIRTUAL_BLOCK_CREATE_FLAG_BITS_MAX_ENUM = VmaVirtualBlockCreateFlagBits.VMA_VIRTUAL_BLOCK_CREATE_FLAG_BITS_MAX_ENUM;

enum VmaVirtualAllocationCreateFlagBits : uint {
    VMA_VIRTUAL_ALLOCATION_CREATE_UPPER_ADDRESS_BIT = 0x00000040,
    VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT = 0x00010000,
    VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT = 0x00020000,
    VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT = 0x00040000,
    VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MASK = 0x00070000,
    VMA_VIRTUAL_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM = 0x7FFFFFFF,
}
enum VMA_VIRTUAL_ALLOCATION_CREATE_UPPER_ADDRESS_BIT = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_UPPER_ADDRESS_BIT;
enum VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_MEMORY_BIT;
enum VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_TIME_BIT;
enum VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MIN_OFFSET_BIT;
enum VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MASK = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_STRATEGY_MASK;
enum VMA_VIRTUAL_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM = VmaVirtualAllocationCreateFlagBits.VMA_VIRTUAL_ALLOCATION_CREATE_FLAG_BITS_MAX_ENUM;

alias VmaAllocatorCreateFlags = VkFlags;
alias VmaAllocationCreateFlags = VkFlags;
alias VmaPoolCreateFlags = VkFlags;
alias VmaDefragmentationFlags = VkFlags;
alias VmaVirtualBlockCreateFlags = VkFlags;
alias VmaVirtualAllocationCreateFlags = VkFlags;

// Callback types
extern(System) {
    alias PFN_vmaAllocateDeviceMemoryFunction = void function(VmaAllocator allocator, uint memoryType, VkDeviceMemory memory, VkDeviceSize size, void* pUserData);
    alias PFN_vmaFreeDeviceMemoryFunction = void function(VmaAllocator allocator, uint memoryType, VkDeviceMemory memory, VkDeviceSize size, void* pUserData);
    alias PFN_vmaCheckDefragmentationBreakFunction = VkBool32 function(void* pUserData);
}

struct VmaDeviceMemoryCallbacks {
    PFN_vmaAllocateDeviceMemoryFunction pfnAllocate;
    PFN_vmaFreeDeviceMemoryFunction pfnFree;
    void* pUserData;
}

struct VmaVulkanFunctions {
    PFN_vkGetInstanceProcAddr vkGetInstanceProcAddr;
    PFN_vkGetDeviceProcAddr vkGetDeviceProcAddr;
    PFN_vkGetPhysicalDeviceProperties vkGetPhysicalDeviceProperties;
    PFN_vkGetPhysicalDeviceMemoryProperties vkGetPhysicalDeviceMemoryProperties;
    PFN_vkAllocateMemory vkAllocateMemory;
    PFN_vkFreeMemory vkFreeMemory;
    PFN_vkMapMemory vkMapMemory;
    PFN_vkUnmapMemory vkUnmapMemory;
    PFN_vkFlushMappedMemoryRanges vkFlushMappedMemoryRanges;
    PFN_vkInvalidateMappedMemoryRanges vkInvalidateMappedMemoryRanges;
    PFN_vkBindBufferMemory vkBindBufferMemory;
    PFN_vkBindImageMemory vkBindImageMemory;
    PFN_vkGetBufferMemoryRequirements vkGetBufferMemoryRequirements;
    PFN_vkGetImageMemoryRequirements vkGetImageMemoryRequirements;
    PFN_vkCreateBuffer vkCreateBuffer;
    PFN_vkDestroyBuffer vkDestroyBuffer;
    PFN_vkCreateImage vkCreateImage;
    PFN_vkDestroyImage vkDestroyImage;
    PFN_vkCmdCopyBuffer vkCmdCopyBuffer;
    PFN_vkGetBufferMemoryRequirements2 vkGetBufferMemoryRequirements2KHR;
    PFN_vkGetImageMemoryRequirements2 vkGetImageMemoryRequirements2KHR;
    PFN_vkBindBufferMemory2 vkBindBufferMemory2KHR;
    PFN_vkBindImageMemory2 vkBindImageMemory2KHR;
    PFN_vkGetPhysicalDeviceMemoryProperties2 vkGetPhysicalDeviceMemoryProperties2KHR;
    PFN_vkGetDeviceBufferMemoryRequirements vkGetDeviceBufferMemoryRequirements;
    PFN_vkGetDeviceImageMemoryRequirements vkGetDeviceImageMemoryRequirements;
    void* vkGetMemoryWin32HandleKHR;
    PFN_vkGetPhysicalDeviceProperties2 vkGetPhysicalDeviceProperties2KHR;
}

struct VmaAllocatorCreateInfo {
    VmaAllocatorCreateFlags flags;
    VkPhysicalDevice physicalDevice;
    VkDevice device;
    VkDeviceSize preferredLargeHeapBlockSize;
    const(VkAllocationCallbacks)* pAllocationCallbacks;
    const(VmaDeviceMemoryCallbacks)* pDeviceMemoryCallbacks;
    const(VkDeviceSize)* pHeapSizeLimit;
    const(VmaVulkanFunctions)* pVulkanFunctions;
    VkInstance instance;
    uint vulkanApiVersion;
    const(VkExternalMemoryHandleTypeFlagsKHR)* pTypeExternalMemoryHandleTypes;
}

struct VmaAllocatorInfo {
    VkInstance instance;
    VkPhysicalDevice physicalDevice;
    VkDevice device;
}

struct VmaStatistics {
    uint blockCount;
    uint allocationCount;
    VkDeviceSize blockBytes;
    VkDeviceSize allocationBytes;
}

struct VmaDetailedStatistics {
    VmaStatistics statistics;
    uint unusedRangeCount;
    VkDeviceSize allocationSizeMin;
    VkDeviceSize allocationSizeMax;
    VkDeviceSize unusedRangeSizeMin;
    VkDeviceSize unusedRangeSizeMax;
}

struct VmaTotalStatistics {
    VmaDetailedStatistics[VK_MAX_MEMORY_TYPES] memoryType;
    VmaDetailedStatistics[VK_MAX_MEMORY_HEAPS] memoryHeap;
    VmaDetailedStatistics total;
}

struct VmaBudget {
    VmaStatistics statistics;
    VkDeviceSize usage;
    VkDeviceSize budget;
}

struct VmaAllocationCreateInfo {
    VmaAllocationCreateFlags flags;
    VmaMemoryUsage usage;
    VkMemoryPropertyFlags requiredFlags;
    VkMemoryPropertyFlags preferredFlags;
    uint memoryTypeBits;
    VmaPool pool;
    void* pUserData;
    float priority;
    VkDeviceSize minAlignment;
}

struct VmaPoolCreateInfo {
    uint memoryTypeIndex;
    VmaPoolCreateFlags flags;
    VkDeviceSize blockSize;
    size_t minBlockCount;
    size_t maxBlockCount;
    float priority;
    VkDeviceSize minAllocationAlignment;
    void* pMemoryAllocateNext;
}

struct VmaAllocationInfo {
    uint memoryType;
    VkDeviceMemory deviceMemory;
    VkDeviceSize offset;
    VkDeviceSize size;
    void* pMappedData;
    void* pUserData;
    const(char)* pName;
}

struct VmaAllocationInfo2 {
    VmaAllocationInfo allocationInfo;
    VkDeviceSize blockSize;
    VkBool32 dedicatedMemory;
}

struct VmaDefragmentationInfo {
    VmaDefragmentationFlags flags;
    VmaPool pool;
    VkDeviceSize maxBytesPerPass;
    uint maxAllocationsPerPass;
    PFN_vmaCheckDefragmentationBreakFunction pfnBreakCallback;
    void* pBreakCallbackUserData;
}

struct VmaDefragmentationMove {
    VmaDefragmentationMoveOperation operation;
    VmaAllocation srcAllocation;
    VmaAllocation dstTmpAllocation;
}

struct VmaDefragmentationPassMoveInfo {
    uint moveCount;
    VmaDefragmentationMove* pMoves;
}

struct VmaDefragmentationStats {
    VkDeviceSize bytesMoved;
    VkDeviceSize bytesFreed;
    uint allocationsMoved;
    uint deviceMemoryBlocksFreed;
}

struct VmaVirtualBlockCreateInfo {
    VkDeviceSize size;
    VmaVirtualBlockCreateFlags flags;
    const(VkAllocationCallbacks)* pAllocationCallbacks;
}

struct VmaVirtualAllocationCreateInfo {
    VkDeviceSize size;
    VkDeviceSize alignment;
    VmaVirtualAllocationCreateFlags flags;
    void* pUserData;
}

struct VmaVirtualAllocationInfo {
    VkDeviceSize offset;
    VkDeviceSize size;
    void* pUserData;
}

extern(C) {
    VkResult vmaCreateAllocator(const(VmaAllocatorCreateInfo)* pCreateInfo, VmaAllocator* pAllocator);
    void vmaDestroyAllocator(VmaAllocator allocator);
    void vmaGetAllocatorInfo(VmaAllocator allocator, VmaAllocatorInfo* pAllocatorInfo);
    void vmaGetPhysicalDeviceProperties(VmaAllocator allocator, const(VkPhysicalDeviceProperties)** ppPhysicalDeviceProperties);
    void vmaGetMemoryProperties(VmaAllocator allocator, const(VkPhysicalDeviceMemoryProperties)** ppPhysicalDeviceMemoryProperties);
    void vmaGetMemoryTypeProperties(VmaAllocator allocator, uint memoryTypeIndex, VkMemoryPropertyFlags* pFlags);
    void vmaSetCurrentFrameIndex(VmaAllocator allocator, uint frameIndex);
    void vmaCalculateStatistics(VmaAllocator allocator, VmaTotalStatistics* pStats);
    void vmaGetHeapBudgets(VmaAllocator allocator, VmaBudget* pBudgets);
    VkResult vmaFindMemoryTypeIndex(VmaAllocator allocator, uint memoryTypeBits, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, uint* pMemoryTypeIndex);
    VkResult vmaFindMemoryTypeIndexForBufferInfo(VmaAllocator allocator, const(VkBufferCreateInfo)* pBufferCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, uint* pMemoryTypeIndex);
    VkResult vmaFindMemoryTypeIndexForImageInfo(VmaAllocator allocator, const(VkImageCreateInfo)* pImageCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, uint* pMemoryTypeIndex);
    VkResult vmaCreatePool(VmaAllocator allocator, const(VmaPoolCreateInfo)* pCreateInfo, VmaPool* pPool);
    void vmaDestroyPool(VmaAllocator allocator, VmaPool pool);
    void vmaGetPoolStatistics(VmaAllocator allocator, VmaPool pool, VmaStatistics* pPoolStats);
    void vmaCalculatePoolStatistics(VmaAllocator allocator, VmaPool pool, VmaDetailedStatistics* pPoolStats);
    VkResult vmaCheckPoolCorruption(VmaAllocator allocator, VmaPool pool);
    void vmaGetPoolName(VmaAllocator allocator, VmaPool pool, const(char)** ppName);
    void vmaSetPoolName(VmaAllocator allocator, VmaPool pool, const(char)* pName);
    VkResult vmaAllocateMemory(VmaAllocator allocator, const(VkMemoryRequirements)* pVkMemoryRequirements, const(VmaAllocationCreateInfo)* pCreateInfo, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaAllocateDedicatedMemory(VmaAllocator allocator, const(VkMemoryRequirements)* pVkMemoryRequirements, const(VmaAllocationCreateInfo)* pCreateInfo, void* pMemoryAllocateNext, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaAllocateMemoryPages(VmaAllocator allocator, const(VkMemoryRequirements)* pVkMemoryRequirements, const(VmaAllocationCreateInfo)* pCreateInfo, size_t allocationCount, VmaAllocation* pAllocations, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaAllocateMemoryForBuffer(VmaAllocator allocator, VkBuffer buffer, const(VmaAllocationCreateInfo)* pCreateInfo, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaAllocateMemoryForImage(VmaAllocator allocator, VkImage image, const(VmaAllocationCreateInfo)* pCreateInfo, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    void vmaFreeMemory(VmaAllocator allocator, VmaAllocation allocation);
    void vmaFreeMemoryPages(VmaAllocator allocator, size_t allocationCount, const(VmaAllocation)* pAllocations);
    void vmaGetAllocationInfo(VmaAllocator allocator, VmaAllocation allocation, VmaAllocationInfo* pAllocationInfo);
    void vmaGetAllocationInfo2(VmaAllocator allocator, VmaAllocation allocation, VmaAllocationInfo2* pAllocationInfo);
    void vmaSetAllocationUserData(VmaAllocator allocator, VmaAllocation allocation, void* pUserData);
    void vmaSetAllocationName(VmaAllocator allocator, VmaAllocation allocation, const(char)* pName);
    void vmaGetAllocationMemoryProperties(VmaAllocator allocator, VmaAllocation allocation, VkMemoryPropertyFlags* pFlags);
    VkResult vmaMapMemory(VmaAllocator allocator, VmaAllocation allocation, void** ppData);
    void vmaUnmapMemory(VmaAllocator allocator, VmaAllocation allocation);
    VkResult vmaFlushAllocation(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize offset, VkDeviceSize size);
    VkResult vmaInvalidateAllocation(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize offset, VkDeviceSize size);
    VkResult vmaFlushAllocations(VmaAllocator allocator, uint allocationCount, const(VmaAllocation)* allocations, const(VkDeviceSize)* offsets, const(VkDeviceSize)* sizes);
    VkResult vmaInvalidateAllocations(VmaAllocator allocator, uint allocationCount, const(VmaAllocation)* allocations, const(VkDeviceSize)* offsets, const(VkDeviceSize)* sizes);
    VkResult vmaCopyMemoryToAllocation(VmaAllocator allocator, const(void)* pSrcHostPointer, VmaAllocation dstAllocation, VkDeviceSize dstAllocationLocalOffset, VkDeviceSize size);
    VkResult vmaCopyAllocationToMemory(VmaAllocator allocator, VmaAllocation srcAllocation, VkDeviceSize srcAllocationLocalOffset, void* pDstHostPointer, VkDeviceSize size);
    VkResult vmaCheckCorruption(VmaAllocator allocator, uint memoryTypeBits);
    VkResult vmaBeginDefragmentation(VmaAllocator allocator, const(VmaDefragmentationInfo)* pInfo, VmaDefragmentationContext* pContext);
    void vmaEndDefragmentation(VmaAllocator allocator, VmaDefragmentationContext context, VmaDefragmentationStats* pStats);
    VkResult vmaBeginDefragmentationPass(VmaAllocator allocator, VmaDefragmentationContext context, VmaDefragmentationPassMoveInfo* pPassInfo);
    VkResult vmaEndDefragmentationPass(VmaAllocator allocator, VmaDefragmentationContext context, VmaDefragmentationPassMoveInfo* pPassInfo);
    VkResult vmaBindBufferMemory(VmaAllocator allocator, VmaAllocation allocation, VkBuffer buffer);
    VkResult vmaBindBufferMemory2(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize allocationLocalOffset, VkBuffer buffer, const(void)* pNext);
    VkResult vmaBindImageMemory(VmaAllocator allocator, VmaAllocation allocation, VkImage image);
    VkResult vmaBindImageMemory2(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize allocationLocalOffset, VkImage image, const(void)* pNext);
    VkResult vmaCreateBuffer(VmaAllocator allocator, const(VkBufferCreateInfo)* pBufferCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, VkBuffer* pBuffer, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaCreateBufferWithAlignment(VmaAllocator allocator, const(VkBufferCreateInfo)* pBufferCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, VkDeviceSize minAlignment, VkBuffer* pBuffer, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaCreateDedicatedBuffer(VmaAllocator allocator, const(VkBufferCreateInfo)* pBufferCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, void* pMemoryAllocateNext, VkBuffer* pBuffer, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaCreateAliasingBuffer(VmaAllocator allocator, VmaAllocation allocation, const(VkBufferCreateInfo)* pBufferCreateInfo, VkBuffer* pBuffer);
    VkResult vmaCreateAliasingBuffer2(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize allocationLocalOffset, const(VkBufferCreateInfo)* pBufferCreateInfo, VkBuffer* pBuffer);
    void vmaDestroyBuffer(VmaAllocator allocator, VkBuffer buffer, VmaAllocation allocation);
    VkResult vmaCreateImage(VmaAllocator allocator, const(VkImageCreateInfo)* pImageCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, VkImage* pImage, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaCreateDedicatedImage(VmaAllocator allocator, const(VkImageCreateInfo)* pImageCreateInfo, const(VmaAllocationCreateInfo)* pAllocationCreateInfo, void* pMemoryAllocateNext, VkImage* pImage, VmaAllocation* pAllocation, VmaAllocationInfo* pAllocationInfo);
    VkResult vmaCreateAliasingImage(VmaAllocator allocator, VmaAllocation allocation, const(VkImageCreateInfo)* pImageCreateInfo, VkImage* pImage);
    VkResult vmaCreateAliasingImage2(VmaAllocator allocator, VmaAllocation allocation, VkDeviceSize allocationLocalOffset, const(VkImageCreateInfo)* pImageCreateInfo, VkImage* pImage);
    void vmaDestroyImage(VmaAllocator allocator, VkImage image, VmaAllocation allocation);
    VkResult vmaCreateVirtualBlock(const(VmaVirtualBlockCreateInfo)* pCreateInfo, VmaVirtualBlock* pVirtualBlock);
    void vmaDestroyVirtualBlock(VmaVirtualBlock virtualBlock);
    VkBool32 vmaIsVirtualBlockEmpty(VmaVirtualBlock virtualBlock);
    void vmaGetVirtualAllocationInfo(VmaVirtualBlock virtualBlock, VmaVirtualAllocation allocation, VmaVirtualAllocationInfo* pVirtualAllocInfo);
    VkResult vmaVirtualAllocate(VmaVirtualBlock virtualBlock, const(VmaVirtualAllocationCreateInfo)* pCreateInfo, VmaVirtualAllocation* pAllocation, VkDeviceSize* pOffset);
    void vmaVirtualFree(VmaVirtualBlock virtualBlock, VmaVirtualAllocation allocation);
    void vmaClearVirtualBlock(VmaVirtualBlock virtualBlock);
    void vmaSetVirtualAllocationUserData(VmaVirtualBlock virtualBlock, VmaVirtualAllocation allocation, void* pUserData);
    void vmaGetVirtualBlockStatistics(VmaVirtualBlock virtualBlock, VmaStatistics* pStats);
    void vmaCalculateVirtualBlockStatistics(VmaVirtualBlock virtualBlock, VmaDetailedStatistics* pStats);
    void vmaBuildVirtualBlockStatsString(VmaVirtualBlock virtualBlock, char** ppStatsString, VkBool32 detailedMap);
    void vmaFreeVirtualBlockStatsString(VmaVirtualBlock virtualBlock, char* pStatsString);
    void vmaBuildStatsString(VmaAllocator allocator, char** ppStatsString, VkBool32 detailedMap);
    void vmaFreeStatsString(VmaAllocator allocator, char* pStatsString);
}

struct VkwCreateAllocatorReturn {
    bool success;
    VmaAllocator allocator;
}

/// Creates a VMA allocator for a Vulkan device using the function pointers
/// loaded by erupted. VMA resolves its own Vulkan function table dynamically
/// from vkGetInstanceProcAddr / vkGetDeviceProcAddr.
VkwCreateAllocatorReturn vkwCreateAllocator(
    VkInstance instance,
    VkPhysicalDevice physicalDevice,
    VkDevice device,
    uint vulkanApiVersion = VK_API_VERSION_1_3,
    VmaAllocatorCreateFlags flags = 0
) {
    VkwCreateAllocatorReturn result;
    if (vkGetInstanceProcAddr is null || vkGetDeviceProcAddr is null) {
        printf("ERROR: Vulkan function pointers are not loaded. Call loadGlobalLevelFunctions and loadInstanceLevelFunctions first.\n");
        return result;
    }

    VmaVulkanFunctions vulkanFunctions;
    vulkanFunctions.vkGetInstanceProcAddr = vkGetInstanceProcAddr;
    vulkanFunctions.vkGetDeviceProcAddr = vkGetDeviceProcAddr;

    VmaAllocatorCreateInfo createInfo = {
        flags: flags,
        physicalDevice: physicalDevice,
        device: device,
        pVulkanFunctions: &vulkanFunctions,
        instance: instance,
        vulkanApiVersion: vulkanApiVersion
    };

    VmaAllocator allocator;
    VkResult res = vmaCreateAllocator(&createInfo, &allocator);
    if (res != VK_SUCCESS) {
        printf("ERROR: Failed to create VMA allocator (VkResult %d).\n", res);
        return result;
    }

    result.success = true;
    result.allocator = allocator;
    return result;
}
