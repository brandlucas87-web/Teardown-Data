#include "vulkan_renderer.hpp"
#include <algorithm>
#include <vector>

namespace MobileVulkan {
void Shutdown(VulkanApp& v) {
    auto* activity = v.app;
    if (v.device) vkDeviceWaitIdle(v.device);
    if (v.device && v.acquired) vkDestroySemaphore(v.device, v.acquired, nullptr);
    if (v.device && v.rendered) vkDestroySemaphore(v.device, v.rendered, nullptr);
    if (v.device && v.commandPool) vkDestroyCommandPool(v.device, v.commandPool, nullptr);
    if (v.device) for (auto framebuffer : v.framebuffers) vkDestroyFramebuffer(v.device, framebuffer, nullptr);
    if (v.device) for (auto view : v.imageViews) vkDestroyImageView(v.device, view, nullptr);
    if (v.device && v.renderPass) vkDestroyRenderPass(v.device, v.renderPass, nullptr);
    if (v.device && v.swapchain) vkDestroySwapchainKHR(v.device, v.swapchain, nullptr);
    if (v.device) vkDestroyDevice(v.device, nullptr);
    if (v.instance && v.surface) vkDestroySurfaceKHR(v.instance, v.surface, nullptr);
    if (v.instance) vkDestroyInstance(v.instance, nullptr);
    v = {};
    v.app = activity;
}

bool Initialize(VulkanApp& v) {
    const char* extensions[] = { VK_KHR_SURFACE_EXTENSION_NAME, VK_KHR_ANDROID_SURFACE_EXTENSION_NAME };
    VkApplicationInfo app{VK_STRUCTURE_TYPE_APPLICATION_INFO};
    app.pApplicationName = "Teardown";
    app.applicationVersion = VK_MAKE_VERSION(1,0,0);
    app.pEngineName = "Teardown";
    app.engineVersion = VK_MAKE_VERSION(1,0,0);
    app.apiVersion = VK_API_VERSION_1_0;
    VkInstanceCreateInfo ici{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};
    ici.pApplicationInfo = &app;
    ici.enabledExtensionCount = 2;
    ici.ppEnabledExtensionNames = extensions;
    if (vkCreateInstance(&ici, nullptr, &v.instance) != VK_SUCCESS) return false;
    VkAndroidSurfaceCreateInfoKHR sci{VK_STRUCTURE_TYPE_ANDROID_SURFACE_CREATE_INFO_KHR};
    sci.window = v.app->window;
    if (vkCreateAndroidSurfaceKHR(v.instance, &sci, nullptr, &v.surface) != VK_SUCCESS) return false;

    uint32_t count = 0;
    vkEnumeratePhysicalDevices(v.instance, &count, nullptr);
    if (!count) return false;
    std::vector<VkPhysicalDevice> devices(count);
    vkEnumeratePhysicalDevices(v.instance, &count, devices.data());
    bool found = false;
    for (auto gpu : devices) {
        uint32_t n = 0;
        vkGetPhysicalDeviceQueueFamilyProperties(gpu, &n, nullptr);
        std::vector<VkQueueFamilyProperties> props(n);
        vkGetPhysicalDeviceQueueFamilyProperties(gpu, &n, props.data());
        for (uint32_t i=0; i<n; ++i) {
            VkBool32 supported = VK_FALSE;
            vkGetPhysicalDeviceSurfaceSupportKHR(gpu, i, v.surface, &supported);
            if (supported && (props[i].queueFlags & VK_QUEUE_GRAPHICS_BIT)) {
                v.gpu = gpu; v.queueFamily = i; found = true; break;
            }
        }
        if (found) break;
    }
    if (!found) return false;
    float priority = 1.0f;
    VkDeviceQueueCreateInfo qci{VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
    qci.queueFamilyIndex = v.queueFamily; qci.queueCount = 1; qci.pQueuePriorities = &priority;
    const char* deviceExt[] = { VK_KHR_SWAPCHAIN_EXTENSION_NAME };
    VkDeviceCreateInfo dci{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO};
    dci.queueCreateInfoCount = 1; dci.pQueueCreateInfos = &qci;
    dci.enabledExtensionCount = 1; dci.ppEnabledExtensionNames = deviceExt;
    if (vkCreateDevice(v.gpu, &dci, nullptr, &v.device) != VK_SUCCESS) return false;
    vkGetDeviceQueue(v.device, v.queueFamily, 0, &v.queue);

    VkSurfaceCapabilitiesKHR caps{};
    vkGetPhysicalDeviceSurfaceCapabilitiesKHR(v.gpu, v.surface, &caps);
    uint32_t formatCount = 0;
    vkGetPhysicalDeviceSurfaceFormatsKHR(v.gpu, v.surface, &formatCount, nullptr);
    if (!formatCount) return false;
    std::vector<VkSurfaceFormatKHR> formats(formatCount);
    vkGetPhysicalDeviceSurfaceFormatsKHR(v.gpu, v.surface, &formatCount, formats.data());
    auto chosen = formats[0];
    for (auto f : formats) if (f.format == VK_FORMAT_B8G8R8A8_UNORM) { chosen = f; break; }
    v.format = chosen.format;
    v.transform = (caps.supportedTransforms & VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR)
        ? VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR : caps.currentTransform;
    v.extent = caps.currentExtent;
    if (v.extent.width == UINT32_MAX) {
        v.extent.width = std::clamp((uint32_t)ANativeWindow_getWidth(v.app->window), caps.minImageExtent.width, caps.maxImageExtent.width);
        v.extent.height = std::clamp((uint32_t)ANativeWindow_getHeight(v.app->window), caps.minImageExtent.height, caps.maxImageExtent.height);
    }
    uint32_t imageCount = std::max(caps.minImageCount + 1, 2u);
    if (caps.maxImageCount && imageCount > caps.maxImageCount) imageCount = caps.maxImageCount;
    VkSwapchainCreateInfoKHR sw{VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR};
    sw.surface = v.surface; sw.minImageCount = imageCount; sw.imageFormat = chosen.format;
    sw.imageColorSpace = chosen.colorSpace; sw.imageExtent = v.extent; sw.imageArrayLayers = 1;
    sw.imageUsage = VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT; sw.imageSharingMode = VK_SHARING_MODE_EXCLUSIVE;
    sw.preTransform = v.transform; sw.compositeAlpha = VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR;
    sw.presentMode = VK_PRESENT_MODE_FIFO_KHR; sw.clipped = VK_TRUE;
    if (vkCreateSwapchainKHR(v.device, &sw, nullptr, &v.swapchain) != VK_SUCCESS) return false;
    vkGetSwapchainImagesKHR(v.device, v.swapchain, &imageCount, nullptr);
    std::vector<VkImage> images(imageCount);
    vkGetSwapchainImagesKHR(v.device, v.swapchain, &imageCount, images.data());

    VkAttachmentDescription colorAttachment{};
    colorAttachment.format = v.format;
    colorAttachment.samples = VK_SAMPLE_COUNT_1_BIT;
    colorAttachment.loadOp = VK_ATTACHMENT_LOAD_OP_CLEAR;
    colorAttachment.storeOp = VK_ATTACHMENT_STORE_OP_STORE;
    colorAttachment.stencilLoadOp = VK_ATTACHMENT_LOAD_OP_DONT_CARE;
    colorAttachment.stencilStoreOp = VK_ATTACHMENT_STORE_OP_DONT_CARE;
    colorAttachment.initialLayout = VK_IMAGE_LAYOUT_UNDEFINED;
    colorAttachment.finalLayout = VK_IMAGE_LAYOUT_PRESENT_SRC_KHR;
    VkAttachmentReference colorReference{0, VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL};
    VkSubpassDescription subpass{};
    subpass.pipelineBindPoint = VK_PIPELINE_BIND_POINT_GRAPHICS;
    subpass.colorAttachmentCount = 1;
    subpass.pColorAttachments = &colorReference;
    VkSubpassDependency dependency{};
    dependency.srcSubpass = VK_SUBPASS_EXTERNAL;
    dependency.dstSubpass = 0;
    dependency.srcStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    dependency.dstStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    dependency.dstAccessMask = VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT;
    VkRenderPassCreateInfo renderPassInfo{VK_STRUCTURE_TYPE_RENDER_PASS_CREATE_INFO};
    renderPassInfo.attachmentCount = 1;
    renderPassInfo.pAttachments = &colorAttachment;
    renderPassInfo.subpassCount = 1;
    renderPassInfo.pSubpasses = &subpass;
    renderPassInfo.dependencyCount = 1;
    renderPassInfo.pDependencies = &dependency;
    if (vkCreateRenderPass(v.device, &renderPassInfo, nullptr, &v.renderPass) != VK_SUCCESS) return false;
    v.imageViews.resize(imageCount);
    v.framebuffers.resize(imageCount);
    for (uint32_t i = 0; i < imageCount; ++i) {
        VkImageViewCreateInfo viewInfo{VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
        viewInfo.image = images[i];
        viewInfo.viewType = VK_IMAGE_VIEW_TYPE_2D;
        viewInfo.format = v.format;
        viewInfo.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
        if (vkCreateImageView(v.device, &viewInfo, nullptr, &v.imageViews[i]) != VK_SUCCESS) return false;
        VkFramebufferCreateInfo framebufferInfo{VK_STRUCTURE_TYPE_FRAMEBUFFER_CREATE_INFO};
        framebufferInfo.renderPass = v.renderPass;
        framebufferInfo.attachmentCount = 1;
        framebufferInfo.pAttachments = &v.imageViews[i];
        framebufferInfo.width = v.extent.width;
        framebufferInfo.height = v.extent.height;
        framebufferInfo.layers = 1;
        if (vkCreateFramebuffer(v.device, &framebufferInfo, nullptr, &v.framebuffers[i]) != VK_SUCCESS) return false;
    }

    VkCommandPoolCreateInfo pci{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
    pci.flags = VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT; pci.queueFamilyIndex = v.queueFamily;
    if (vkCreateCommandPool(v.device, &pci, nullptr, &v.commandPool) != VK_SUCCESS) return false;
    VkCommandBufferAllocateInfo ai{VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
    ai.commandPool = v.commandPool; ai.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY; ai.commandBufferCount = imageCount;
    v.commands.resize(imageCount);
    if (vkAllocateCommandBuffers(v.device, &ai, v.commands.data()) != VK_SUCCESS) return false;
    VkSemaphoreCreateInfo sem{VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
    if (vkCreateSemaphore(v.device, &sem, nullptr, &v.acquired) != VK_SUCCESS || vkCreateSemaphore(v.device, &sem, nullptr, &v.rendered) != VK_SUCCESS) return false;

    for (uint32_t i=0; i<imageCount; ++i) {
        VkCommandBufferBeginInfo bi{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
        bi.flags = VK_COMMAND_BUFFER_USAGE_SIMULTANEOUS_USE_BIT;
        if (vkBeginCommandBuffer(v.commands[i], &bi) != VK_SUCCESS) return false;
        VkClearValue background{};
        background.color.float32[3] = 1.0f;
        VkRenderPassBeginInfo pass{VK_STRUCTURE_TYPE_RENDER_PASS_BEGIN_INFO};
        pass.renderPass = v.renderPass;
        pass.framebuffer = v.framebuffers[i];
        pass.renderArea.extent = v.extent;
        pass.clearValueCount = 1;
        pass.pClearValues = &background;
        vkCmdBeginRenderPass(v.commands[i], &pass, VK_SUBPASS_CONTENTS_INLINE);

        vkCmdEndRenderPass(v.commands[i]);
        if (vkEndCommandBuffer(v.commands[i]) != VK_SUCCESS) return false;
    }
    return true;
}

void Draw(VulkanApp& v) {
    uint32_t index = 0;
    VkResult result = vkAcquireNextImageKHR(v.device, v.swapchain, UINT64_MAX, v.acquired, VK_NULL_HANDLE, &index);
    if (result != VK_SUCCESS && result != VK_SUBOPTIMAL_KHR) return;
    VkPipelineStageFlags stage = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    VkSubmitInfo submit{VK_STRUCTURE_TYPE_SUBMIT_INFO};
    submit.waitSemaphoreCount = 1; submit.pWaitSemaphores = &v.acquired; submit.pWaitDstStageMask = &stage;
    submit.commandBufferCount = 1; submit.pCommandBuffers = &v.commands[index];
    submit.signalSemaphoreCount = 1; submit.pSignalSemaphores = &v.rendered;
    if (vkQueueSubmit(v.queue, 1, &submit, VK_NULL_HANDLE) != VK_SUCCESS) return;
    VkPresentInfoKHR present{VK_STRUCTURE_TYPE_PRESENT_INFO_KHR};
    present.waitSemaphoreCount = 1; present.pWaitSemaphores = &v.rendered;
    present.swapchainCount = 1; present.pSwapchains = &v.swapchain; present.pImageIndices = &index;
    vkQueuePresentKHR(v.queue, &present);
}
}
