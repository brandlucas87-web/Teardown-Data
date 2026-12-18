#pragma once
#include <android_native_app_glue.h>
#include <vulkan/vulkan.h>
#include <vector>

namespace MobileVulkan {
struct VulkanApp {
    android_app* app{};
    VkInstance instance{};
    VkSurfaceKHR surface{};
    VkPhysicalDevice gpu{};
    VkDevice device{};
    uint32_t queueFamily{};
    VkQueue queue{};
    VkSwapchainKHR swapchain{};
    VkRenderPass renderPass{};
    std::vector<VkImageView> imageViews;
    std::vector<VkFramebuffer> framebuffers;
    VkFormat format{};
    VkExtent2D extent{};
    VkSurfaceTransformFlagBitsKHR transform{};
    VkCommandPool commandPool{};
    std::vector<VkCommandBuffer> commands;
    VkSemaphore acquired{}, rendered{};
};
void Shutdown(VulkanApp& app);
bool Initialize(VulkanApp& app);
void Draw(VulkanApp& app);
}
