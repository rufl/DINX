#!/bin/sh
# SPDX-FileCopyrightText: © 2026 Seafoam Labs
# SPDX-License-Identifier: GPL-3.0-only

dinx_apply_software_gl_override() {
  # dinx.software-gl=1 (live GRUB entry) forces Mesa software GL regardless
  # of profile: hardware GL on some legacy GPUs (r600/SUMO2) kills the
  # compositor shortly after start. RediWM requires GLES2, so llvmpipe GL
  # is the software path, not pixman.
  if grep -Eq '(^|[[:space:]])dinx\.software-gl=1([[:space:]]|$)' /proc/cmdline 2>/dev/null; then
    export LIBGL_ALWAYS_SOFTWARE=1
    export WLR_RENDERER_ALLOW_SOFTWARE=1
  fi
}

dinx_apply_graphics_environment() {
  dinx_apply_software_gl_override
  case "${1:-}" in
    cpu)
      export WLR_RENDERER=pixman
      unset GSK_RENDERER
      ;;
    # Pre-GCN AMD (Terascale) and virtual GL both have working OpenGL but no
    # Vulkan-capable hardware path, so both use the GLES2 wlroots renderer.
    # Requesting Vulkan here would silently drop to llvmpipe on the CPU.
    virtual-gl|legacy-gl)
      export WLR_RENDERER=gles2
      unset GSK_RENDERER
      ;;
    vulkan)
      export WLR_RENDERER=vulkan
      unset GSK_RENDERER
      ;;
    hardware)
      ;;
    *)
      printf 'dinx-graphics-environment: unknown graphics profile: %s\n' "${1:-}" >&2
      return 1
      ;;
  esac
}
