#!/usr/bin/env bash
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

iso_path=${1:-}
timeout_seconds=${DINX_INSTALL_TIMEOUT:-180}
memory_mb=${DINX_INSTALL_MEMORY:-2048}
disk_size=${DINX_INSTALL_DISK_SIZE:-16G}
output_dir=${DINX_INSTALL_OUTPUT_DIR:-}
firmware_mode=${DINX_INSTALL_FIRMWARE:-bios}

fail() {
  printf 'smoke-install: %s\n' "$*" >&2
  exit 1
}
case "$firmware_mode" in
  bios|uefi) ;;
  *) fail 'DINX_INSTALL_FIRMWARE must be bios or uefi' ;;
esac

[[ -n "$iso_path" ]] || fail "usage: $0 ISO"
[[ -f "$iso_path" ]] || fail "ISO does not exist: $iso_path"
[[ "$timeout_seconds" =~ ^[1-9][0-9]*$ ]] || fail 'DINX_INSTALL_TIMEOUT must be a positive integer'
[[ "$memory_mb" =~ ^[1-9][0-9]*$ ]] || fail 'DINX_INSTALL_MEMORY must be a positive integer'
[[ "$disk_size" =~ ^[1-9][0-9]*[KMGTP]$ ]] || fail 'DINX_INSTALL_DISK_SIZE must be an integer with K, M, G, T or P suffix'

for command in xorriso rsync losetup sfdisk mkfs.ext4 blkid mount umount chroot qemu-system-x86_64 socat timeout truncate tesseract e2fsck; do
  command -v "$command" >/dev/null 2>&1 || fail "required command not found: $command"
done
if [[ "$firmware_mode" == uefi ]]; then
  command -v mkfs.fat >/dev/null 2>&1 || fail 'required command not found: mkfs.fat'
  ovmf_code=${DINX_INSTALL_OVMF_CODE:-}
  ovmf_vars_template=${DINX_INSTALL_OVMF_VARS:-}
  if [[ -z "$ovmf_code" ]]; then
    for candidate in \
      /usr/share/OVMF/OVMF_CODE_4M.fd \
      /usr/share/OVMF/OVMF_CODE.fd \
      /usr/share/edk2/x64/OVMF_CODE.4m.fd; do
      if [[ -r "$candidate" ]]; then ovmf_code=$candidate; break; fi
    done
  fi
  if [[ -z "$ovmf_vars_template" ]]; then
    for candidate in \
      /usr/share/OVMF/OVMF_VARS_4M.fd \
      /usr/share/OVMF/OVMF_VARS.fd \
      /usr/share/edk2/x64/OVMF_VARS.4m.fd; do
      if [[ -r "$candidate" ]]; then ovmf_vars_template=$candidate; break; fi
    done
  fi
  [[ -r "$ovmf_code" ]] || fail 'OVMF code firmware is missing; install OVMF or set DINX_INSTALL_OVMF_CODE'
  [[ -r "$ovmf_vars_template" ]] || fail 'OVMF variables template is missing; install OVMF or set DINX_INSTALL_OVMF_VARS'
fi

if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || fail 'root or passwordless sudo is required'
  exec sudo --preserve-env=DINX_INSTALL_FIRMWARE,DINX_INSTALL_TIMEOUT,DINX_INSTALL_MEMORY,DINX_INSTALL_DISK_SIZE,DINX_INSTALL_OUTPUT_DIR,DINX_INSTALL_OVMF_CODE,DINX_INSTALL_OVMF_VARS \
    "$0" "$@"
fi

if [[ -z "$output_dir" ]]; then
  output_dir=$(dirname "$iso_path")
fi
mkdir -p "$output_dir"
output_dir=$(cd "$output_dir" && pwd -P)

work_dir=$(mktemp -d)
rootfs_image="$work_dir/rootfs.img"
source_mount="$work_dir/rootfs-source"
disk_image="$work_dir/dinx-installed.img"
output_suffix=
if [[ "$firmware_mode" == uefi ]]; then
  output_suffix=-uefi
fi
serial_log="$output_dir/dinx-installed${output_suffix}.qemu.log"
screen_path="$output_dir/dinx-installed${output_suffix}-screen.ppm"
recovery_screen_path="$output_dir/dinx-recovery${output_suffix}-screen.ppm"
for output in "$serial_log" "$screen_path" "$recovery_screen_path"; do
  [[ ! -e "$output" && ! -L "$output" ]] \
    || fail "refusing to overwrite existing qualification output: $output"
done
loop_device=
root_device=
efi_device=
target_dir="$work_dir/target"
mounted_source=false
mounted_target=false
mounted_efi=false
mounted_dev=false
mounted_proc=false
mounted_sys=false
mounted_run=false
qemu_pid=
monitor_dir=

cleanup() {
  set +e
  if [[ -n "$qemu_pid" ]]; then
    kill "$qemu_pid" 2>/dev/null || true
    wait "$qemu_pid" 2>/dev/null || true
  fi
  if [[ -n "$monitor_dir" ]]; then rm -rf "$monitor_dir"; fi
  if [[ "$mounted_source" == true ]]; then umount "$source_mount" 2>/dev/null || true; fi
  if [[ "$mounted_run" == true ]]; then umount -R "$target_dir/run" 2>/dev/null || umount "$target_dir/run" 2>/dev/null || true; fi
  if [[ "$mounted_sys" == true ]]; then umount -R "$target_dir/sys" 2>/dev/null || umount "$target_dir/sys" 2>/dev/null || true; fi
  if [[ "$mounted_proc" == true ]]; then umount -R "$target_dir/proc" 2>/dev/null || umount "$target_dir/proc" 2>/dev/null || true; fi
  if [[ "$mounted_dev" == true ]]; then umount -R "$target_dir/dev" 2>/dev/null || umount "$target_dir/dev" 2>/dev/null || true; fi
  if [[ "$mounted_efi" == true ]]; then umount "$target_dir/boot/efi" 2>/dev/null || true; fi
  if [[ "$mounted_target" == true ]]; then umount "$target_dir" 2>/dev/null || true; fi
  if [[ -n "$loop_device" ]]; then losetup -d "$loop_device" 2>/dev/null || true; fi
  rm -rf "$work_dir"
}
trap cleanup EXIT

printf 'smoke-install: extracting rootfs from ISO\n'
xorriso -osirrox on -indev "$iso_path" -extract /LiveOS/rootfs.img "$rootfs_image" >/dev/null
mkdir -p "$source_mount"
mount -t squashfs -o loop,ro "$rootfs_image" "$source_mount"
mounted_source=true

printf 'smoke-install: creating disposable %s %s disk\n' "$disk_size" "$firmware_mode"
truncate -s "$disk_size" "$disk_image"
if [[ "$firmware_mode" == bios ]]; then
  printf 'label: dos\n, , 83, *\n' | sfdisk --wipe always "$disk_image" >/dev/null
else
  printf 'label: gpt\n, 512M, U\n, , L\n' | sfdisk --wipe always "$disk_image" >/dev/null
fi
loop_device=$(losetup --find --show --partscan "$disk_image")
if [[ "$firmware_mode" == bios ]]; then
  root_device="${loop_device}p1"
else
  efi_device="${loop_device}p1"
  root_device="${loop_device}p2"
fi
for _ in {1..20}; do
  [[ -b "$root_device" ]] && break
  udevadm settle 2>/dev/null || true
  sleep 1
done
[[ -b "$root_device" ]] || fail "partition device did not appear: $root_device"
if [[ "$firmware_mode" == uefi ]]; then
  [[ -b "$efi_device" ]] || fail "EFI partition device did not appear: $efi_device"
  mkfs.fat -F 32 -n DINX_EFI "$efi_device" >/dev/null
fi
mkfs.ext4 -F -L DINX_ROOT "$root_device" >/dev/null
mkdir -p "$target_dir"
mount "$root_device" "$target_dir"
mounted_target=true

printf 'smoke-install: copying rootfs with Calamares unpackfs rsync flags\n'
if rsync -aHAXSr '--filter=-x trusted.overlay.*' "$source_mount/" "$target_dir/"; then
  :
else
  rsync_status=$?
  printf 'smoke-install: destination space at rsync failure\n' >&2
  df -h "$target_dir" >&2 || true
  df -i "$target_dir" >&2 || true
  fail "Calamares-compatible rootfs rsync failed with exit status $rsync_status"
fi
umount "$source_mount"
mounted_source=false
if [[ "$firmware_mode" == uefi ]]; then
  mkdir -p "$target_dir/boot/efi"
  mount "$efi_device" "$target_dir/boot/efi"
  mounted_efi=true
fi

for mount_name in dev proc sys run; do
  mkdir -p "$target_dir/$mount_name"
done
mount --rbind /dev "$target_dir/dev"
mount --make-rslave "$target_dir/dev"
mounted_dev=true
mount -t proc proc "$target_dir/proc"
mounted_proc=true
mount --rbind /sys "$target_dir/sys"
mount --make-rslave "$target_dir/sys"
mounted_sys=true
# Do not expose host service sockets, saved GRUB state or runtime mounts to the target.
mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$target_dir/run"
mounted_run=true

printf 'smoke-install: applying Calamares package removal contract\n'
chroot "$target_dir" /usr/bin/pacman -R --noconfirm \
  artix-live-base artix-live-dinit calamares calamares-extensions squashfs-tools >/dev/null
if chroot "$target_dir" /usr/bin/pacman -Q squashfs-tools >/dev/null 2>&1; then
  fail 'Calamares-only squashfs-tools dependency remains in installed package database'
fi
[[ ! -e "$target_dir/usr/bin/unsquashfs" ]] \
  || fail 'Calamares-only unsquashfs executable remains in installed system'
printf 'smoke-install: applying Calamares Dinit service enablement\n'
calamares_services_config="$target_dir/etc/calamares/modules/services-artix.conf"
[[ -r "$calamares_services_config" ]] || fail 'Calamares Dinit service configuration is missing'
calamares_service_command=$(
  awk '/^[[:space:]]*command:[[:space:]]+/ { print $2; exit }' "$calamares_services_config"
)
[[ "$calamares_service_command" =~ ^[[:alnum:]_-]+$ ]] \
  || fail "invalid Calamares service command: $calamares_service_command"
mapfile -t calamares_enabled_services < <(
  awk '
    /^[[:space:]]*-[[:space:]]+name:[[:space:]]*"/ {
      service = $0
      sub(/^[[:space:]]*-[[:space:]]+name:[[:space:]]*"/, "", service)
      sub(/".*$/, "", service)
      next
    }
    /^[[:space:]]*action:[[:space:]]*"enable"[[:space:]]*$/ && service != "" {
      print service
      service = ""
    }
  ' "$calamares_services_config"
)
((${#calamares_enabled_services[@]} > 0)) \
  || fail 'Calamares Dinit service configuration enables no services'
for calamares_service in "${calamares_enabled_services[@]}"; do
  [[ "$calamares_service" =~ ^[[:alnum:]@._-]+$ ]] \
    || fail "invalid Calamares Dinit service name: $calamares_service"
  printf 'smoke-install: enabling Calamares Dinit service %s\n' "$calamares_service"
  chroot "$target_dir" "$calamares_service_command" enable "$calamares_service" >/dev/null \
    || fail "Calamares Dinit service enablement failed: $calamares_service"
  [[ -L "$target_dir/etc/dinit.d/boot.d/$calamares_service" ]] \
    || fail "Calamares Dinit service link is missing: $calamares_service"
  chroot "$target_dir" /usr/bin/test -e "/etc/dinit.d/boot.d/$calamares_service" \
    || fail "Calamares Dinit service link is unresolved: $calamares_service"
done

printf 'smoke-install: running system-user provisioning before Calamares user creation\n'
chroot "$target_dir" /usr/bin/esysusers
printf 'smoke-install: creating the Calamares user and persistent fstab\n'
chroot "$target_dir" /usr/bin/useradd --create-home --user-group --shell /bin/fish \
  --groups users,audio,video,network,storage,wheel dinx
printf 'dinx:dinx\n' | chroot "$target_dir" /usr/bin/chpasswd
root_uuid=$(blkid -s UUID -o value "$root_device")
printf 'UUID=%s / ext4 defaults 0 1\n' "$root_uuid" > "$target_dir/etc/fstab"
if [[ "$firmware_mode" == uefi ]]; then
  efi_uuid=$(blkid -s UUID -o value "$efi_device")
  printf 'UUID=%s /boot/efi vfat umask=0077 0 2\n' "$efi_uuid" >> "$target_dir/etc/fstab"
fi
printf 'dinx-install-smoke\n' > "$target_dir/etc/hostname"
printf 'smoke-install: root UUID=%s\n' "$root_uuid"

printf 'smoke-install: checking installed runtime payload before boot\n'
mkdir -p "$target_dir/var/lib/dinx"
[[ -d "$target_dir/var/lib/pacman/local" ]] || fail 'installed pacman database is missing'
tessel_profile=false
if chroot "$target_dir" /usr/bin/pacman -Q tessel-desktop >/dev/null 2>&1; then
  tessel_profile=true
fi
if [[ "$tessel_profile" == true ]]; then
  chroot "$target_dir" /usr/bin/pacman -Q dinit tessel-desktop dinx-greeter dinx-first-run octopi tuxmanager \
    >/dev/null 2>&1 || fail 'installed core packages are missing'
else
  chroot "$target_dir" /usr/bin/pacman -Q dinit rediwm dinx-greeter dinx-first-run octopi tuxmanager \
    >/dev/null 2>&1 || fail 'installed core packages are missing'
fi
for retired in morghulis pcmanfm mission-center; do
  if chroot "$target_dir" /usr/bin/pacman -Q "$retired" >/dev/null 2>&1; then
    fail "retired desktop package remains installed: $retired"
  fi
done
printf 'smoke-install: checking installed runtime libraries\n'
if [[ "$tessel_profile" == true ]]; then
  runtime_binaries=(/usr/bin/tessel-wc /usr/bin/dinx-greeter /usr/bin/tux-manager /usr/bin/dinx-first-run /usr/bin/octopi)
else
  runtime_binaries=(/usr/local/bin/rediwm /usr/bin/dinx-greeter /usr/bin/tux-manager /usr/bin/dinx-first-run /usr/bin/octopi)
fi
for binary in "${runtime_binaries[@]}"; do
  [[ -x "$target_dir$binary" ]] || fail "installed binary is missing: ${binary##*/}"
  ldd_output=$(chroot "$target_dir" /usr/bin/ldd "$binary" 2>&1) \
    || fail "installed library check failed: ${binary##*/}"
  if grep -Fq 'not found' <<<"$ldd_output"; then
    fail "installed library is missing: ${binary##*/}"
  fi
done
if [[ "$tessel_profile" == true ]]; then
  [[ -x "$target_dir/usr/bin/tessel-wc" ]] || fail 'installed Tessel compositor binary is missing'
  [[ -x "$target_dir/usr/bin/tessel-session-launch" ]] || fail 'installed Tessel session launcher is missing'
  [[ -r "$target_dir/usr/share/wayland-sessions/dinx-tessel.desktop" ]] \
    || fail 'installed Tessel session desktop entry is missing'
else
  [[ -x "$target_dir/usr/local/bin/rediwm" ]] || fail 'installed RediWM binary is missing'
  [[ -r "$target_dir/usr/share/wayland-sessions/dinx-rediwm.desktop" ]] \
    || fail 'installed RediWM session desktop entry is missing'
fi
if chroot "$target_dir" /usr/bin/pacman -Q wizp >/dev/null 2>&1 \
  || chroot "$target_dir" /usr/bin/pacman -Q wizp-lean >/dev/null 2>&1 \
  || chroot "$target_dir" /usr/bin/pacman -Q cups-dinit >/dev/null 2>&1; then
  fail 'optional package leaked into the base ISO'
fi

printf '\nMODULES=(virtio virtio_pci virtio_blk ata_generic ata_piix ext4)\n' >> "$target_dir/etc/mkinitcpio.conf"
printf '\nGRUB_CMDLINE_LINUX="console=tty0 console=ttyS0"\nGRUB_DEFAULT=0\nGRUB_SAVEDEFAULT=false\nGRUB_DISABLE_OS_PROBER=true\nGRUB_TIMEOUT=1\nGRUB_TIMEOUT_STYLE=hidden\n' >> "$target_dir/etc/default/grub"
mkdir -p "$target_dir/etc/default/grub.d"
printf '# Keep the smoke test independent of host disks exposed through /dev.\nGRUB_DISABLE_OS_PROBER=true\n' \
  > "$target_dir/etc/default/grub.d/99-dinx-smoke-isolation.cfg"
printf 'smoke-install: generating the installed initramfs\n'
chroot "$target_dir" /usr/bin/mkinitcpio -P >/dev/null

if [[ "$firmware_mode" == bios ]]; then
  printf 'smoke-install: installing BIOS GRUB into the disposable disk\n'
  chroot "$target_dir" /usr/bin/grub-install \
    --target=i386-pc --no-floppy --recheck --disk-module=biosdisk \
    --boot-directory=/boot "$loop_device" >/dev/null
else
  printf 'smoke-install: installing UEFI GRUB into the disposable disk\n'
  chroot "$target_dir" /usr/bin/grub-install \
    --target=x86_64-efi --efi-directory=/boot/efi --boot-directory=/boot --bootloader-id=DINX \
    --no-nvram --removable --recheck >/dev/null
fi
chroot "$target_dir" /usr/bin/grub-mkconfig -o /boot/grub/grub.cfg >/dev/null
if [[ "$firmware_mode" == uefi ]]; then
  mkdir -p "$target_dir/boot/efi/EFI/BOOT" "$target_dir/boot/efi/EFI/DINX"
  cat > "$target_dir/boot/efi/EFI/BOOT/grub.cfg" <<EOF
set timeout_style=hidden
set timeout=1
set root=(hd0,gpt2)
insmod ext2
insmod linux
menuentry 'DINX installed smoke' {
    linux /boot/vmlinuz-linux root=UUID=$root_uuid rw console=tty0 console=ttyS0 loglevel=3
    initrd /boot/intel-ucode.img /boot/amd-ucode.img /boot/initramfs-linux.img
}
EOF
  cp "$target_dir/boot/efi/EFI/BOOT/grub.cfg" \
    "$target_dir/boot/efi/EFI/DINX/grub.cfg"
  chroot "$target_dir" /usr/bin/grub-mkimage \
    -O x86_64-efi -d /usr/lib/grub/x86_64-efi \
    -p '(hd0,gpt1)/EFI/BOOT' \
    -o /boot/efi/EFI/BOOT/BOOTX64.EFI \
    part_gpt fat ext2 normal configfile linux
fi
# A missing target entry is a real installation failure, not a reason to replace
# the generated configuration with a fixture that hides broken GRUB scripts.
"$script_dir/check-installed-grub.sh" "$target_dir/boot/grub/grub.cfg" "$root_uuid"
if [[ "$firmware_mode" == bios ]]; then
  cat > "$target_dir/tmp/dinx-grub-early.cfg" <<EOF
search.fs_uuid $root_uuid root
set prefix=(\$root)/boot/grub
EOF
  chroot "$target_dir" /usr/bin/grub-mkimage \
    -O i386-pc -d /usr/lib/grub/i386-pc -p '(hd0,msdos1)/boot/grub' \
    -c /tmp/dinx-grub-early.cfg -o /boot/grub/i386-pc/core.img \
    biosdisk part_msdos ext2 search search_fs_uuid normal configfile linux
  chroot "$target_dir" /usr/bin/grub-bios-setup \
    --directory=/boot/grub/i386-pc \
    --boot-image=boot.img \
    --core-image=core.img \
    --skip-fs-probe "$loop_device" >/dev/null
fi
if [[ "$firmware_mode" == uefi ]]; then
  [[ -s "$target_dir/boot/efi/EFI/BOOT/BOOTX64.EFI" ]] || fail 'UEFI fallback bootloader is missing'
fi
printf 'smoke-install: target mkinitcpio configuration\n'
grep -E '^(MODULES|HOOKS)=' "$target_dir/etc/mkinitcpio.conf" || true
printf 'smoke-install: installed initramfs storage modules\n'
LC_ALL=C chroot "$target_dir" /usr/bin/lsinitcpio -n -l /boot/initramfs-linux.img \
  | grep -E '(^|/)(virtio(_pci|_blk)?|ata(_generic|_piix)?|ext4)(\.ko|/)' || true
if [[ "$firmware_mode" == bios ]]; then
  printf 'smoke-install: target BIOS GRUB modules\n'
  find "$target_dir/boot/grub/i386-pc" -maxdepth 1 -type f \
    \( -name 'biosdisk.mod' -o -name 'normal.mod' \
    -o -name 'part_msdos.mod' -o -name 'ext2.mod' -o -name 'search*.mod' -o -name 'linux.mod' \) \
    -printf '%f\n' | sort
else
  printf 'smoke-install: target UEFI bootloader\n'
  find "$target_dir/boot/efi/EFI" -type f -printf '%P\n' | sort
  [[ -s "$target_dir/boot/efi/EFI/BOOT/BOOTX64.EFI" ]] || fail 'UEFI fallback bootloader is missing'
fi
printf 'smoke-install: generated GRUB configuration\n'
wc -c "$target_dir/boot/grub/grub.cfg"
grep -E '^[[:space:]]*(set timeout|linux|linuxefi|search|set root)' \
  "$target_dir/boot/grub/grub.cfg" || true

[[ -s "$target_dir/boot/grub/grub.cfg" ]] || fail 'installed GRUB configuration is missing'
# The guest must start from the installed disk, not the live ISO.
umount -R "$target_dir/run"
mounted_run=false
umount -R "$target_dir/sys"
mounted_sys=false
umount -R "$target_dir/proc"
mounted_proc=false
umount -R "$target_dir/dev"
mounted_dev=false
if [[ "$mounted_efi" == true ]]; then
  umount "$target_dir/boot/efi"
  mounted_efi=false
fi
umount "$target_dir"
mounted_target=false
losetup -d "$loop_device"
loop_device=

printf 'smoke-install: booting installed %s disk\n' "$firmware_mode"
if [[ -r /dev/kvm ]]; then
  accel=(-accel kvm)
else
  accel=(-accel tcg,thread=multi)
fi
monitor_dir=$(mktemp -d)
monitor_path="$monitor_dir/qemu.monitor"
qemu_args=(
  "${accel[@]}"
  -m "$memory_mb"
  -drive "file=$disk_image,format=raw,if=ide"
  -display none
  -monitor "unix:$monitor_path,server=on,wait=off"
  -serial "file:$serial_log"
  -netdev user,id=net0
  -device virtio-net-pci,netdev=net0
  -no-reboot
  -no-shutdown
)
if [[ "$firmware_mode" == uefi ]]; then
  ovmf_code=${DINX_INSTALL_OVMF_CODE:-}
  ovmf_vars_template=${DINX_INSTALL_OVMF_VARS:-}
  if [[ -z "$ovmf_code" ]]; then
    for candidate in \
      /usr/share/OVMF/OVMF_CODE_4M.fd \
      /usr/share/OVMF/OVMF_CODE.fd \
      /usr/share/edk2/x64/OVMF_CODE.4m.fd; do
      if [[ -r "$candidate" ]]; then
        ovmf_code=$candidate
        break
      fi
    done
  fi
  if [[ -z "$ovmf_vars_template" ]]; then
    for candidate in \
      /usr/share/OVMF/OVMF_VARS_4M.fd \
      /usr/share/OVMF/OVMF_VARS.fd \
      /usr/share/edk2/x64/OVMF_VARS.4m.fd; do
      if [[ -r "$candidate" ]]; then
        ovmf_vars_template=$candidate
        break
      fi
    done
  fi
  [[ -r "$ovmf_code" ]] || fail 'OVMF code firmware is missing'
  [[ -r "$ovmf_vars_template" ]] || fail 'OVMF variables template is missing'
  ovmf_vars="$work_dir/OVMF_VARS.fd"
  cp "$ovmf_vars_template" "$ovmf_vars"
  qemu_args+=(
    -drive "if=pflash,format=raw,readonly=on,file=$ovmf_code"
    -drive "if=pflash,format=raw,file=$ovmf_vars"
  )
fi
set +e
qemu_started=$SECONDS
timeout --kill-after=10s "${timeout_seconds}s" \
  qemu-system-x86_64 "${qemu_args[@]}" &
qemu_pid=$!
monitor_ready=false
for _ in {1..30}; do
  if [[ -S "$monitor_path" ]]; then
    monitor_ready=true
    break
  fi
  sleep 1
done
qemu_quit_requested=false
if [[ "$monitor_ready" == true ]]; then
  sleep 30
  greeter_ready=false
  greeter_output='QEMU did not capture a frame'
  greeter_deadline=$((qemu_started + timeout_seconds - 10))
  while ((SECONDS < greeter_deadline)); do
    if printf 'screendump "%s"\n' "$screen_path" \
      | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1; then
      if greeter_output=$("$script_dir/check_dinx_qemu_session.sh" "$screen_path" greeter 2>&1); then
        greeter_ready=true
        printf 'smoke-install: %s\n' "$greeter_output"
        break
      fi
    else
      greeter_output='QEMU could not capture the installed greeter screen'
    fi
    kill -0 "$qemu_pid" 2>/dev/null || break
    sleep 2
  done
  if [[ "$greeter_ready" != true ]]; then
    [[ -s "$serial_log" ]] && cat "$serial_log" >&2 || true
    fail "installed tuigreet did not start before the QEMU timeout: ${greeter_output}"
  fi
  [[ -s "$screen_path" ]] || fail "installed greeter screenshot was not created: $screen_path"
  desktop_screen_path="$output_dir/dinx-installed${output_suffix}-desktop-screen.ppm"
  rm -f -- "$desktop_screen_path"
  for key in d i n x ret; do
    printf 'sendkey %s\n' "$key" \
      | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1 \
      || fail "QEMU could not send login key ($key) to dinx-greeter"
    sleep 0.2
  done
  installed_desktop_ready=false
  for _ in $(seq 1 10); do
    sleep 2
    printf 'screendump "%s"\n' "$desktop_screen_path" \
      | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1 \
      || continue
    if [[ -s "$desktop_screen_path" ]] \
      && "$script_dir/check_dinx_qemu_session.sh" "$desktop_screen_path" >/dev/null 2>&1; then
      installed_desktop_ready=true
      printf 'smoke-install: installed desktop session ready screenshot=%s\n' "$desktop_screen_path"
      break
    fi
  done
  [[ "$installed_desktop_ready" == true ]] \
    || fail "installed graphical desktop session did not become ready after greeter login: $desktop_screen_path"
  for _ in 1 2 3; do
    printf 'sendkey ctrl-alt-f2\n' \
      | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1 \
      || fail 'QEMU could not switch to recovery TTY 2'
    sleep 3
    printf 'screendump "%s"\n' "$recovery_screen_path" \
      | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1 \
      || fail "QEMU could not capture recovery TTY 2: $recovery_screen_path"
    if [[ -s "$recovery_screen_path" ]] \
      && tesseract "$recovery_screen_path" stdout -l "${DINX_QEMU_OCR_LANG:-eng}" --psm 6 2>/dev/null \
        | grep -Eiq '(^|[^[:alnum:]_])login([^[:alnum:]_]|$)'; then
      break
    fi
  done
  [[ -s "$recovery_screen_path" ]] || fail "recovery TTY screenshot was not created: $recovery_screen_path"
  for ((attempt = 0; attempt < timeout_seconds; attempt++)); do
    if grep -Fq '[  OK  ] NetworkManager' "$serial_log" \
      && grep -Fq '[  OK  ] elogind' "$serial_log" \
      && grep -Fq '[  OK  ] local.target' "$serial_log" \
      && grep -Fq '[  OK  ] dinx-keyring-populate' "$serial_log"; then
      sleep 3
      if printf 'quit\n' | socat - "UNIX-CONNECT:$monitor_path" >/dev/null 2>&1; then
        qemu_quit_requested=true
        printf 'smoke-install: requested QEMU shutdown after first-boot checks\n'
      fi
      break
    fi
    sleep 1
  done
else
  [[ -s "$serial_log" ]] && cat "$serial_log" >&2 || true
  fail 'installed disk QEMU monitor did not become ready'
fi
wait "$qemu_pid"
qemu_status=$?
qemu_pid=
set -e
rm -rf "$monitor_dir"
monitor_dir=
if [[ "$qemu_status" -ne 124 && ( "$qemu_status" -ne 0 || "$qemu_quit_requested" != true ) ]]; then
  [[ -s "$serial_log" ]] && cat "$serial_log" >&2 || true
  fail "installed disk QEMU exited before the ${timeout_seconds}s boot window (status $qemu_status)"
fi
[[ -s "$screen_path" ]] || fail "installed disk screenshot is missing: $screen_path"
[[ -s "$recovery_screen_path" ]] || fail "recovery TTY screenshot is missing: $recovery_screen_path"
for image in "$screen_path" "$recovery_screen_path"; do
  IFS= read -r magic < "$image" || true
  [[ "$magic" == P6 ]] || fail "invalid QEMU PPM screenshot: $image"
done
"$script_dir/check_dinx_qemu_session.sh" "$screen_path" greeter
for service in NetworkManager elogind local.target; do
  if ! grep -Fq "[  OK  ] $service" "$serial_log"; then
    [[ -s "$serial_log" ]] && cat "$serial_log" >&2 || true
    fail "installed Dinit service did not start: $service"
  fi
done
recovery_text=$(tesseract "$recovery_screen_path" stdout -l "${DINX_QEMU_OCR_LANG:-eng}" --psm 6 2>/dev/null) \
  || fail "Tesseract could not inspect recovery TTY 2: $recovery_screen_path"
grep -Eiq '(^|[^[:alnum:]_])login([^[:alnum:]_]|$)' <<<"$recovery_text" \
  || fail "installed recovery TTY 2 did not show a login prompt: $recovery_screen_path"

loop_device=$(losetup --find --show --partscan "$disk_image")
if [[ "$firmware_mode" == bios ]]; then
  root_device="${loop_device}p1"
else
  root_device="${loop_device}p2"
fi
for _ in {1..20}; do
  [[ -b "$root_device" ]] && break
  udevadm settle 2>/dev/null || true
  sleep 1
done
[[ -b "$root_device" ]] || fail "installed partition device did not reappear: $root_device"
e2fsck -p "$root_device" 2>/dev/null || true
mkdir -p "$target_dir"
mount "$root_device" "$target_dir"
mounted_target=true
keyring_fingerprint=D8F294B7367BD0DAF626E4DCD411E36494CB9CEB
if ! keyring_output=$(chroot "$target_dir" /usr/bin/pacman-key --finger "$keyring_fingerprint" 2>&1); then
  printf '%s\n' "$keyring_output" >&2
  fail 'booted installed pacman keyring is not readable'
fi
keyring_output_compact=$(tr -d '[:space:]' <<<"$keyring_output")
[[ "$keyring_output_compact" == *"$keyring_fingerprint"* ]] \
  || fail 'booted DINX package signing key was not populated during installed first boot'
printf 'smoke-install: installed package payload and booted disk checks passed; this is not a Calamares end-to-end installation (GUI/user/storage modules are not exercised)\n'
