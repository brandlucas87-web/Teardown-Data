#include "app.hpp"
#include "vulkan_renderer.hpp"
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

namespace DesktopApp {
static HWND g_window = nullptr;

static LRESULT CALLBACK WindowProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_PAINT: {
            PAINTSTRUCT ps;
            HDC dc = BeginPaint(hwnd, &ps);
            RECT rect; GetClientRect(hwnd, &rect);
            HBRUSH brush = CreateSolidBrush(RGB(0, 0, 0));
            FillRect(dc, &rect, brush);
            DeleteObject(brush);
            EndPaint(hwnd, &ps);
            return 0;
        }
        case WM_ERASEBKGND: return 1;
        case WM_CLOSE: DestroyWindow(hwnd); return 0;
        case WM_DESTROY: PostQuitMessage(0); return 0;
    }
    return DefWindowProcW(hwnd, msg, wParam, lParam);
}

int Run(HINSTANCE instance, int show) {
    const wchar_t* className = L"TeardownVulkanWindow";
    WNDCLASSEXW wc{ sizeof(wc) };
    wc.style = CS_HREDRAW | CS_VREDRAW;
    wc.lpfnWndProc = WindowProc;
    wc.hInstance = instance;
    wc.hIcon = LoadIconW(instance, MAKEINTRESOURCEW(1));
    wc.hIconSm = wc.hIcon;
    wc.hCursor = LoadCursorW(nullptr, MAKEINTRESOURCEW(32512));
    wc.hbrBackground = nullptr;
    wc.lpszClassName = className;
    if (!RegisterClassExW(&wc)) return 1;
    g_window = CreateWindowExW(0, className, L"Teardown", WS_OVERLAPPEDWINDOW,
        CW_USEDEFAULT, CW_USEDEFAULT, 960, 600, nullptr, nullptr, instance, nullptr);
    if (!g_window) return 1;
    if (!DesktopVulkan::InitVulkan(g_window)) {
        MessageBoxW(g_window, L"Could not initialize Vulkan or create the window surface.", L"Teardown", MB_ICONERROR | MB_OK);
        DestroyWindow(g_window);
        DesktopVulkan::Cleanup();
        return 1;
    }
    ShowWindow(g_window, show);
    UpdateWindow(g_window);
    MSG msg{};
    while (GetMessageW(&msg, nullptr, 0, 0) > 0) { TranslateMessage(&msg); DispatchMessageW(&msg); }
    DesktopVulkan::Cleanup();
    return static_cast<int>(msg.wParam);
}
}
