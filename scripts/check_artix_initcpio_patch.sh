#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
patcher="$repo_root/scripts/patch-artix-initcpio.sh"
[[ -x "$patcher" ]] || { printf 'initramfs patcher is not executable\n' >&2; exit 1; }

tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT

config="$tmp_dir/mkinitcpio-default.conf"
cat > "$config" <<'EOF'
MODULES=(loop dm-snapshot sdhci-pci)
HOOKS=(base udev artix_shutdown artix artix_loop_mnt artix_kms
        modconf block filesystems keyboard keymap)
BINARIES=(/usr/bin/existing-tool)
FILES=(/etc/existing.conf
       /etc/second.conf)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(--ultra -22)
EOF
"$patcher" --ensure-boot-support "$config"
cat > "$tmp_dir/expected.conf" <<'EOF'
MODULES=(loop dm-snapshot sdhci-pci vmwgfx vboxvideo mmc_block sdhci_acpi)
HOOKS=(base udev plymouth artix_shutdown artix artix_loop_mnt artix_kms modconf block filesystems keyboard keymap)
BINARIES=(/usr/bin/existing-tool /usr/bin/plymouthd /usr/bin/plymouth /usr/lib/plymouth/script.so)
FILES=(/etc/existing.conf /etc/second.conf /etc/plymouth/plymouthd.conf /usr/share/plymouth/plymouthd.defaults /usr/share/plymouth/themes/dinx/dinx.plymouth /usr/share/plymouth/themes/dinx/dinx.script /usr/share/plymouth/themes/dinx/logo.png)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(--ultra -22)
EOF
if ! cmp -s "$tmp_dir/expected.conf" "$config"; then
  diff -u "$tmp_dir/expected.conf" "$config" >&2 || true
  printf 'initramfs patch did not add graphics, eMMC and Plymouth support\n' >&2
  exit 1
fi

"$patcher" --ensure-boot-support "$config"
cmp -s "$tmp_dir/expected.conf" "$config" || {
  printf 'initramfs patch is not idempotent\n' >&2
  exit 1
}
empty_config="$tmp_dir/mkinitcpio-no-payload-arrays.conf"
cat > "$empty_config" <<'EOF'
MODULES=()
HOOKS=(base udev filesystems)
EOF
"$patcher" --ensure-boot-support "$empty_config"
grep -Fqx 'BINARIES=(/usr/bin/plymouthd /usr/bin/plymouth /usr/lib/plymouth/script.so)' "$empty_config" \
  || { printf 'initramfs patch did not create BINARIES when absent\n' >&2; exit 1; }
grep -Fqx 'FILES=(/etc/plymouth/plymouthd.conf /usr/share/plymouth/plymouthd.defaults /usr/share/plymouth/themes/dinx/dinx.plymouth /usr/share/plymouth/themes/dinx/dinx.script /usr/share/plymouth/themes/dinx/logo.png)' "$empty_config" \
  || { printf 'initramfs patch did not create FILES when absent\n' >&2; exit 1; }
cp -- "$empty_config" "$tmp_dir/expected-no-payload-arrays.conf"
"$patcher" --ensure-boot-support "$empty_config"
cmp -s "$tmp_dir/expected-no-payload-arrays.conf" "$empty_config" || {
  printf 'initramfs patch is not idempotent when BINARIES and FILES are absent\n' >&2
  exit 1
}

helper="$tmp_dir/initcpio.sh"
cat > "$helper" <<'EOF'
prepare_initramfs_mkinitcpio() {
    artix-chroot "$mnt" mkinitcpio -k "$k" \
        -c /etc/"$mkinitcpio_conf" \
        -g /boot/initramfs.img
}
EOF
"$patcher" --patch-artix-helper "$helper"
if ! awk '
  /"\$DINX_INITRAMFS_PATCHER" --ensure-boot-support "\$mnt\/etc\/\$mkinitcpio_conf"/ { patch_line = NR }
  /artix-chroot "\$mnt" mkinitcpio -k "\$k"/ { build_line = NR }
  END { exit !(patch_line && build_line == patch_line + 1) }
' "$helper"; then
  printf 'Artix helper does not patch the bootfs config immediately before mkinitcpio\n' >&2
  exit 1
fi

unsupported_helper="$tmp_dir/unsupported-initcpio.sh"
printf '%s\n' 'prepare_initramfs_mkinitcpio() { true; }' > "$unsupported_helper"
if "$patcher" --patch-artix-helper "$unsupported_helper" >/dev/null 2>&1; then
  printf 'unsupported Artix helper layout was accepted\n' >&2
  exit 1
fi

if [[ ${1:-} == --check-installed ]]; then
  buildiso_path=$(command -v buildiso) \
    || { printf 'Artix buildiso is not installed\n' >&2; exit 1; }
  artools_paths=$(awk -F"'" '
    /^LIBDIR=/ { libdir = $2; libdir_count++ }
    /^DATADIR=/ { datadir = $2; datadir_count++ }
    END {
      if (libdir_count != 1 || datadir_count != 1 || libdir == "" || datadir == "") exit 1
      print libdir
      print datadir
    }
  ' "$buildiso_path") || { printf 'cannot resolve Artix buildiso directories\n' >&2; exit 1; }
  mapfile -t artools_paths <<< "$artools_paths"
  [[ ${#artools_paths[@]} -eq 2 ]] \
    || { printf 'invalid Artix buildiso directories\n' >&2; exit 1; }
  artix_lib_dir=${artools_paths[0]}
  artix_data_dir=${artools_paths[1]}
  case "$artix_lib_dir" in
    "$artix_data_dir"/*) ;;
    *) printf 'Artix library directory is outside its data directory: %s\n' "$artix_lib_dir" >&2; exit 1 ;;
  esac
  artix_helper="$artix_lib_dir/iso/initcpio.sh"
  [[ -r "$artix_helper" ]] \
    || { printf 'Artix initramfs helper is missing: %s\n' "$artix_helper" >&2; exit 1; }
  cp -- "$artix_helper" "$tmp_dir/installed-initcpio.sh"
  "$patcher" --patch-artix-helper "$tmp_dir/installed-initcpio.sh"
  printf 'Installed Artix helper contract passed: %s\n' "$artix_helper"
elif [[ $# -ne 0 ]]; then
  printf 'usage: %s [--check-installed]\n' "${BASH_SOURCE[0]}" >&2
  exit 1
fi

printf 'Artix initramfs patch contract passed.\n'
