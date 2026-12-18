# Teardown Data

Small cross-platform Vulkan window sample with Windows desktop and Android builds.

## Source layout

- `src/main.cpp` selects the platform entry point.
- `src/desktop/` contains the Windows app and Vulkan surface setup.
- `src/mobile/` contains the Android NativeActivity and Vulkan renderer.
- `src/platform.hpp` selects the platform app interface.

The app currently opens a black window without text.

## Build requirements

- Windows: MinGW-w64, Vulkan SDK, and `windres`.
- Android: Android SDK build tools and NDK with `aarch64-linux-android` support.

The Android package is ARM64 (`arm64-v8a`). Generated binaries, APKs, and the local APK signing key are excluded from Git.

## Windows build

From the repository root in PowerShell, with `VULKAN_SDK` set:

```powershell
Push-Location build
windres app.rc -O coff -o app.res
Pop-Location
g++ -std=c++17 -O2 -mwindows -municode -I "$env:VULKAN_SDK/Include" `
  src/main.cpp src/desktop/app.cpp src/desktop/vulkan_renderer.cpp build/app.res `
  -L "$env:VULKAN_SDK/Lib" -lvulkan-1 -lgdi32 -o release/Teardown.exe
```

## Android build

The Android manifest and launcher icons are in `build/android/`. Build the native library with the NDK for `arm64-v8a`, package it with Android build tools, then sign the APK with a local key. Do not commit the signing key.
