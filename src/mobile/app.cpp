#include "app.hpp"
#include "vulkan_renderer.hpp"
#include <android/native_window.h>
#include <android/window.h>
#include <jni.h>

namespace MobileApp {
static void SetImmersive(android_app* app) {
    ANativeActivity_setWindowFlags(app->activity, AWINDOW_FLAG_FULLSCREEN, AWINDOW_FLAG_FULLSCREEN);
    JNIEnv* env = nullptr;
    bool attached = false;
    jint status = app->activity->vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6);
    if (status == JNI_EDETACHED) {
        if (app->activity->vm->AttachCurrentThread(&env, nullptr) != JNI_OK) return;
        attached = true;
    } else if (status != JNI_OK) {
        return;
    }

    jobject activity = app->activity->clazz;
    jclass activityClass = env->GetObjectClass(activity);
    jmethodID getWindow = env->GetMethodID(activityClass, "getWindow", "()Landroid/view/Window;");
    jobject window = getWindow ? env->CallObjectMethod(activity, getWindow) : nullptr;
    jclass windowClass = window ? env->GetObjectClass(window) : nullptr;
    jmethodID getDecorView = windowClass ? env->GetMethodID(windowClass, "getDecorView", "()Landroid/view/View;") : nullptr;
    jobject decor = getDecorView ? env->CallObjectMethod(window, getDecorView) : nullptr;
    jclass viewClass = decor ? env->GetObjectClass(decor) : nullptr;
    jmethodID setUi = viewClass ? env->GetMethodID(viewClass, "setSystemUiVisibility", "(I)V") : nullptr;
    constexpr jint immersiveSticky = 0x0002 | 0x0004 | 0x0100 | 0x0200 | 0x0400 | 0x1000;
    if (setUi) env->CallVoidMethod(decor, setUi, immersiveSticky);
    if (env->ExceptionCheck()) env->ExceptionClear();
    if (viewClass) env->DeleteLocalRef(viewClass);
    if (decor) env->DeleteLocalRef(decor);
    if (windowClass) env->DeleteLocalRef(windowClass);
    if (window) env->DeleteLocalRef(window);
    if (activityClass) env->DeleteLocalRef(activityClass);
    if (attached) app->activity->vm->DetachCurrentThread();
}

static void OnCommand(android_app* app, int32_t cmd) {
    auto* v = static_cast<MobileVulkan::VulkanApp*>(app->userData);
    if (cmd == APP_CMD_START || cmd == APP_CMD_GAINED_FOCUS) {
        SetImmersive(app);
    }
    if (cmd == APP_CMD_INIT_WINDOW && app->window && !v->instance) {
        SetImmersive(app);
        if (!MobileVulkan::Initialize(*v)) app->destroyRequested = 1;
    } else if (cmd == APP_CMD_TERM_WINDOW && v->instance) MobileVulkan::Shutdown(*v);
}

void Run(android_app* app) {
    MobileVulkan::VulkanApp v{}; v.app = app;
    app->userData = &v; app->onAppCmd = OnCommand;
    while (!app->destroyRequested) {
        android_poll_source* source = nullptr;
        while (ALooper_pollAll(v.device ? 0 : -1, nullptr, nullptr, (void**)&source) >= 0) {
            if (source) source->process(app, source);
            if (app->destroyRequested) break;
        }
        if (v.device) MobileVulkan::Draw(v);
    }
    MobileVulkan::Shutdown(v);
}
}
