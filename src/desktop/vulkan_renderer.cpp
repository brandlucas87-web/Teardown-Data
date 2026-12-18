#include "vulkan_renderer.hpp"
#include <cstdio>
#include <cstring>
#include <vector>

namespace DesktopVulkan {
static VkInstance g_instance = VK_NULL_HANDLE;
static VkSurfaceKHR g_surface = VK_NULL_HANDLE;
static HWND g_window = nullptr;

void Cleanup() {
    if (g_instance && g_surface) vkDestroySurfaceKHR(g_instance, g_surface, nullptr);
    if (g_instance) vkDestroyInstance(g_instance, nullptr);
    g_surface = VK_NULL_HANDLE;
    g_instance = VK_NULL_HANDLE;
}

bool InitVulkan(HWND hwnd) {
    uint32_t layerCount = 0;
    vkEnumerateInstanceLayerProperties(&layerCount, nullptr);
    std::vector<VkLayerProperties> layers(layerCount);
    if (layerCount) vkEnumerateInstanceLayerProperties(&layerCount, layers.data());
    bool validationAvailable = false;
    for (const auto& layer : layers)
        if (strcmp(layer.layerName, "VK_LAYER_KHRONOS_validation") == 0) validationAvailable = true;

    const char* extensions[] = { VK_KHR_SURFACE_EXTENSION_NAME, VK_KHR_WIN32_SURFACE_EXTENSION_NAME };
    const char* validationLayer = "VK_LAYER_KHRONOS_validation";
    VkApplicationInfo app{ VK_STRUCTURE_TYPE_APPLICATION_INFO };
    app.pApplicationName = "Teardown";
    app.applicationVersion = VK_MAKE_VERSION(1, 0, 0);
    app.pEngineName = "Teardown";
    app.engineVersion = VK_MAKE_VERSION(1, 0, 0);
    app.apiVersion = VK_API_VERSION_1_0;
    VkInstanceCreateInfo create{ VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO };
    create.pApplicationInfo = &app;
    create.enabledExtensionCount = 2;
    create.ppEnabledExtensionNames = extensions;
    if (validationAvailable) { create.enabledLayerCount = 1; create.ppEnabledLayerNames = &validationLayer; }
    if (vkCreateInstance(&create, nullptr, &g_instance) != VK_SUCCESS) return false;

    VkWin32SurfaceCreateInfoKHR surface{ VK_STRUCTURE_TYPE_WIN32_SURFACE_CREATE_INFO_KHR };
    surface.hwnd = hwnd;
    surface.hinstance = GetModuleHandleW(nullptr);
    if (vkCreateWin32SurfaceKHR(g_instance, &surface, nullptr, &g_surface) != VK_SUCCESS) {
        Cleanup();
        return false;
    }
    return true;
}

}
