#!/bin/sh
# SPDX-FileCopyrightText: © 2026 Seafoam Labs
# SPDX-License-Identifier: GPL-3.0-only

dinx_apply_graphics_environment() {
  # dinx.software-gl=1 (live GRUB entry) forces Mesa software GL regardless
  # of profile: hardware GL on some legacy GPUs (r600/SUMO2) kills the
  # compositor shortly after start. RediWM requires GLES2, so llvmpipe GL
  # is the software path, not pixman.
  if [ -r /proc/cmdline ] && grep -q 'dinx\.software-gl=1' /proc/cmdline 2>/dev/null; then
    export LIBGL_ALWAYS_SOFTWARE=1
  fi
  case "${1:-}" in
    cpu|vmsvga)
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

# The render node exists with some 2D VMSVGA configurations, too. Verify that
# Mesa opens the guest SVGA3D driver before letting RediWM use it for the desktop.
dinx_vmsvga_gl_node() {
  for node in "${2:-/dev/dri}"/renderD*; do
    [ -r "$node" ] && [ -w "$node" ] || continue
    driver=$(readlink "${1:-/sys/class/drm}/${node##*/}/device/driver" 2>/dev/null) || continue
    [ "${driver##*/}" = vmwgfx ] || continue
    if timeout 3s /usr/local/libexec/dinx-vmsvga-gl "$node"; then
      printf '%s\n' "$node"
      return 0
    fi
  done
  return 1
}

dinx_apply_rediwm_graphics_environment() {
  dinx_apply_graphics_environment "$1" || return
  # RediWM's scene renderer does not support Pixman; keep Cairo for GTK4
  # clients so they don't depend on working VM DMABUF imports.
  export WLR_RENDERER=gles2
  export GSK_RENDERER="${GSK_RENDERER:-cairo}"
  if [ "$1" = legacy-gl ]; then
    export WLR_RENDERER_ALLOW_SOFTWARE=1 WLR_NO_HARDWARE_CURSORS=1
  elif [ "$1" = vmsvga ] || [ "$1" = cpu ] || [ "$1" = virtual-gl ]; then
    export WLR_RENDERER_ALLOW_SOFTWARE=1 WLR_NO_HARDWARE_CURSORS=1
    export XWAYLAND_NO_GLAMOR=1 WEBKIT_DISABLE_DMABUF_RENDERER=1
    if [ "$1" = vmsvga ] && [ "${LIBGL_ALWAYS_SOFTWARE:-}" != 1 ] \
      && node=$(dinx_vmsvga_gl_node "${2:-}" "${3:-}"); then
      export WLR_RENDER_DRM_DEVICE="$node"
      printf 'RediWM: VMSVGA hardware GLES2 on %s\n' "$node" >&2
    else
      export LIBGL_ALWAYS_SOFTWARE=1
      printf 'RediWM: software GLES2 (%s profile)\n' "$1" >&2
    fi
  fi
}
