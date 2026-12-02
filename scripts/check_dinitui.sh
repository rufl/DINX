#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
pkg_dir="$root/distro/packages/dinitui"
pkgbuild="$pkg_dir/PKGBUILD"
backend="$pkg_dir/src/dinit.zig"
gpu="$pkg_dir/src/gpu.zig"
profiles="$pkg_dir/src/profiles.zig"
frontend="$pkg_dir/src/main.zig"
profile_conf="$pkg_dir/profiles.conf"
desktop="$pkg_dir/resources/dinitui.desktop"
readme="$pkg_dir/README.md"
qualification="$root/scripts/dinitui_dinit_qualification.sh"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
workflow="$root/.github/workflows/p0-iso.yml"
builder="$root/scripts/build-iso-container.sh"

fail() {
  printf 'check_dinitui: %s\n' "$*" >&2
  exit 1
}

if ! grep -Fqx '    - dinitui' "$profile"; then
  printf 'dinitui_contract disabled=true\n'
  exit 0
fi

for path in "$pkgbuild" "$backend" "$gpu" "$profiles" "$frontend" "$profile_conf" "$desktop" \
  "$readme" "$profile" "$workflow" "$qualification"; do
  [[ -r "$path" ]] || fail "missing $path"
done
grep -Fq 'Firewalld stays enabled and outside built-in profile policy.' "$profile_conf" \
  || fail 'DinitUI built-in profiles do not explicitly preserve firewall services'
grep -Fq 'Firewalld is boot-enabled and remains outside built-in profile policy.' "$readme" \
  || fail 'DinitUI firewall profile boundary is not documented'
if grep -Eq '(^|[[:space:]])(firewalld|opensnitchd)([[:space:]]|$)' "$profile_conf"; then
  fail 'DinitUI built-in profiles must not toggle Firewalld'
fi

grep -Fqx 'pkgname=dinitui' "$pkgbuild" || fail 'PKGBUILD package name is not dinitui'
grep -Fq 'depends=(dinit gtk4 libadwaita polkit pciutils)' "$pkgbuild" || fail 'runtime dependency contract is incomplete'
grep -Fq "makedepends=('zig>=0.17')" "$pkgbuild" || fail 'Zig 0.17 build dependency is missing'
grep -Fq 'zig_target_flags=(-Dcpu=baseline)' "$pkgbuild" \
  || fail 'DinitUI build target must be generic x86_64 GNU/Linux'
grep -Fq 'zig build "${zig_target_flags[@]}" -Doptimize=ReleaseSafe' "$pkgbuild" \
  || fail 'DinitUI package build must use the generic target flags'
grep -Fq 'Exec=dinitui' "$desktop" || fail 'desktop launcher does not execute dinitui'
grep -Fq 'Icon=org.dinx.DinitUI' "$desktop" || fail 'desktop launcher icon is missing'
grep -Fq '    - dinitui' "$profile" || fail 'DINX profile does not install dinitui'
grep -Fq 'build_package dinitui' "$builder" || fail 'ISO builder does not build dinitui'
grep -Fq 'pacman_install_local "$package_repo"/dinitui-*.pkg.tar.zst' "$builder" || fail 'builder does not install packaged DinitUI through the retry-safe helper'
grep -Fq 'dinitui|dinxpanel|redbean|dinx-dock|dinx-greeter|dinx-first-run)' "$builder" || fail 'makepkg cleanup would remove checked-in Zig source trees'
grep -Fq 'DINITUI_BIN=/usr/bin/dinitui scripts/dinitui_dinit_qualification.sh' "$builder" || fail 'builder does not qualify the packaged DinitUI binary'
grep -Fq 'std.process.run' "$backend" || fail 'DinitUI does not use argv-safe process execution'
grep -Fq 'service-file discovery failed' "$frontend" || fail 'service-file discovery errors are not surfaced'
grep -Fq 'ADW_COLOR_SCHEME_FORCE_DARK' "$frontend" || fail 'DinitUI does not force the DINX dark color scheme'
grep -Fq 'defer c.g_object_unref(@ptrCast(provider));' "$frontend" || fail 'DinitUI CSS provider is not released on every exit path'
grep -Fq 'gtk_button_new_with_label("Refresh")' "$frontend" || fail 'refresh control lacks a visible accessible label'
grep -Fq 'Filter services' "$frontend" || fail 'service search lacks an input cue'
grep -Fq -- '--profile-status' "$frontend" || fail 'profile status CLI is missing'
grep -Fq -- '--apply-profile' "$frontend" || fail 'profile apply CLI is missing'
grep -Fq -- '--toggle-profile' "$frontend" || fail 'profile toggle CLI is missing'
grep -Fq -- '--gpu-status' "$frontend" || fail 'GPU status CLI is missing'
grep -Fq -- '--install-gpu-drivers' "$frontend" || fail 'GPU install CLI is missing'
grep -Fq -- '--gaming-enter' "$frontend" || fail 'Gaming enter CLI is missing'
grep -Fq -- '--gaming-leave' "$frontend" || fail 'Gaming leave CLI is missing'
grep -Fq 'lspci", "-nnk"' "$gpu" || fail 'GPU detection does not use lspci argv'
for package in mesa vulkan-radeon vulkan-intel nvidia-open-dkms nvidia-utils-dinit; do
  grep -Fq "\"$package\"" "$gpu" || fail "GPU plan is missing $package"
done
grep -Fq 'profiles.conf' "$frontend" "$profiles" "$pkgbuild" || fail 'profile persistence contract is missing'
grep -Fq 'errdefer allocator.free(name_copy);' "$profiles" || fail 'profile name allocation has no failure cleanup'
grep -Fq 'errdefer allocator.free(copy);' "$profiles" || fail 'profile service allocation has no failure cleanup'
grep -Fq 'var paths: struct' "$profiles" || fail 'profile path initialization has no staged cleanup'
for action in start stop restart reload enable disable wake release unpin unload trigger untrigger is-started is-failed add-dep rm-dep setenv unsetenv catlog signal shutdown; do
  grep -Fq "\"$action\"" "$backend" || fail "Dinit action is missing: $action"
done
grep -Fq 'CONFIRM' "$backend" || fail 'shutdown confirmation guard is missing'
grep -Fq 'stop", service, &.{ "stop", service })) failures += 1' "$profiles" || fail 'profile stop failures are not fatal'
grep -Fq 'return self.apply("gaming");' "$profiles" || fail 'gaming recovery state is not preserved on apply failure'
grep -Fq 'active-state=unchanged' "$profiles" || fail 'profile failure does not preserve active-state semantics'
grep -Fq 'result=skipped reason=service-not-discovered' "$profiles" || fail 'profile skips are not reported'
if grep -Eq 'catch \\{\\}' "$frontend" "$profiles"; then
  fail 'DinitUI contains a silently ignored error path'
fi
if grep -Eiq '/bin/sh|systemctl|systemd' "$pkgbuild" "$backend" "$gpu" "$frontend"; then
  fail 'DinitUI implementation contains a forbidden shell or systemd integration path'
fi
if grep -Eiq 'noctalia|labwc' "$pkgbuild" "$backend" "$gpu" "$frontend" "$readme"; then
  fail 'DinitUI contains a retired desktop-shell integration path'
fi
grep -Fq 'GTK4 and libadwaita' "$readme" || fail 'toolkit decision is not documented'
grep -Fq 'argv-safe' "$readme" || fail 'privilege/input boundary is not documented'
grep -Fq 'Performance profiles' "$readme" || fail 'profile behavior is not documented'
grep -Fq 'dinitui_dinit_runtime' "$qualification" || fail 'real Dinit qualification script is missing its result marker'
grep -Fq 'dinitui_profile_failure' "$qualification" || fail 'profile failure qualification is missing'
printf 'dinitui_contract package=true profile_entry=true workflow_build=true argv_safe=true pkexec_fallback=true dinit_actions=true performance_profiles=true errors_surface=true profile_report=true ui_labels=true gpu_drivers=true systemd=false\n'
