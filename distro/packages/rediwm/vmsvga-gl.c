// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
#define _POSIX_C_SOURCE 200809L
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES2/gl2.h>
#include <fcntl.h>
#include <gbm.h>
#include <stdbool.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv)
{
    if (argc != 2)
        return 2;

    int fd = open(argv[1], O_RDWR | O_CLOEXEC);
    if (fd < 0)
        return 1;
    struct gbm_device *gbm = gbm_create_device(fd);
    if (!gbm) {
        close(fd);
        return 1;
    }

    bool accelerated = false;
    EGLDisplay display = eglGetPlatformDisplay(EGL_PLATFORM_GBM_KHR, gbm, NULL);
    if (display != EGL_NO_DISPLAY && eglInitialize(display, NULL, NULL)) {
        const EGLint config_attrs[] = {
            EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
            EGL_SURFACE_TYPE, EGL_PBUFFER_BIT,
            EGL_NONE,
        };
        EGLConfig config;
        EGLint count;
        if (eglBindAPI(EGL_OPENGL_ES_API) &&
            eglChooseConfig(display, config_attrs, &config, 1, &count) && count > 0) {
            const EGLint context_attrs[] = { EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE };
            EGLContext context = eglCreateContext(display, config, EGL_NO_CONTEXT, context_attrs);
            if (context != EGL_NO_CONTEXT) {
                if (eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, context)) {
                    const char *renderer = (const char *)glGetString(GL_RENDERER);
                    // A render node can also initialize Mesa's CPU driver.
                    // Only the guest SVGA renderer makes the fast path usable.
                    accelerated = renderer && strncmp(renderer, "SVGA3D", 6) == 0;
                    eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
                }
                eglDestroyContext(display, context);
            }
        }
        eglTerminate(display);
    }
    gbm_device_destroy(gbm);
    close(fd);
    return accelerated ? 0 : 1;
}
