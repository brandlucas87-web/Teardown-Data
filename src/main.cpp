#include "platform.hpp"

#if defined(__ANDROID__)
void android_main(android_app* app) { MobileApp::Run(app); }
#else
int WINAPI wWinMain(HINSTANCE instance, HINSTANCE, PWSTR, int show) {
    return DesktopApp::Run(instance, show);
}
#endif
