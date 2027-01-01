#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'check-iso-content: %s\n' "$*" >&2
  exit 1
}

assert_desktop_entry() {
  local path=$1 contents=$2 english=$3 portuguese=$4 command=$5
  grep -Fqx "Name=$english" <<<"$contents" || fail "$path has the wrong English launcher name"
  grep -Fqx "Name[pt_BR]=$portuguese" <<<"$contents" || fail "$path has the wrong Portuguese launcher name"
  grep -Fqx "$command" <<<"$contents" || fail "$path has the wrong launch command"
}

iso_path=${1:-}
[[ -n "$iso_path" ]] || fail "usage: $0 ISO"
[[ -f "$iso_path" ]] || fail "ISO not found: $iso_path"
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
source "$script_dir/lib/iso-content-manifest.sh"
iso_profile="$script_dir/../distro/iso/iso-profiles/dinx/profile.yaml"
profile_has_package() { grep -Fqx "    - $1" "$iso_profile"; }

for command in jq mktemp rm xorriso unsquashfs grep cmp python3; do
  command -v "$command" >/dev/null 2>&1 || fail "required command not found: $command"
done

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

xorriso -osirrox on \
  -indev "$iso_path" \
  -extract /boot/initramfs-x86_64.img "$tmp_dir/initramfs.img" \
  >/dev/null

initramfs_manifest=$(PYTHONDONTWRITEBYTECODE=1 python3 "$script_dir/initramfs_manifest.py" "$tmp_dir/initramfs.img")
for boot_module in vmwgfx vboxvideo mmc_block sdhci-acpi sdhci-pci; do
  grep -Eq "/${boot_module}\\.ko(\\.(zst|xz|gz))?$" <<<"$initramfs_manifest" \
    || fail "live initramfs omits a required boot module: $boot_module"
done

for plymouth_path in \
  etc/plymouth/plymouthd.conf \
  usr/bin/plymouth \
  usr/bin/plymouthd \
  usr/lib/plymouth/script.so \
  usr/share/plymouth/themes/dinx/dinx.plymouth \
  usr/share/plymouth/themes/dinx/dinx.script \
  usr/share/plymouth/themes/dinx/logo.png; do
  grep -Fq "$plymouth_path" <<<"$initramfs_manifest" \
    || fail "live initramfs omits the DINX Plymouth runtime or theme: $plymouth_path"
done

xorriso -osirrox on \
  -indev "$iso_path" \
  -extract /LiveOS/rootfs.img "$tmp_dir/rootfs.img" \
  >/dev/null

xorriso -osirrox on \
  -indev "$iso_path" \
  -extract /LiveOS/livefs.img "$tmp_dir/livefs.img" \
  >/dev/null

for squashfs in "$tmp_dir/rootfs.img" "$tmp_dir/livefs.img"; do
  squashfs_stats=$(unsquashfs -no-xattrs -no-progress -s "$squashfs")
  grep -Eq 'Compression[[:space:]]+xz([[:space:]]|$)' <<<"$squashfs_stats" \
    || fail "SquashFS image is not xz-compressed: $squashfs"
  grep -Eq 'Block size[[:space:]]+1048576([[:space:]]|$)' <<<"$squashfs_stats" \
    || fail "SquashFS image does not use 1 MiB blocks: $squashfs"
done

manifest=$(unsquashfs -no-xattrs -no-progress -lls "$tmp_dir/rootfs.img")
livefs_manifest=$(unsquashfs -no-xattrs -no-progress -lls "$tmp_dir/livefs.img")

# The live overlay inherits these files from rootfs.img; Calamares installs rootfs.img.
for index in {1..10}; do
  wallpaper_path="usr/local/share/rediwm/wallpapers/wallp${index}.jpg"
  grep -Fq "squashfs-root/$wallpaper_path" <<<"$manifest" \
    || fail "live and installed RediWM wallpaper is missing: $wallpaper_path"
done
if grep -Fq 'squashfs-root/usr/local/share/rediwm/wallpapers/default.png' <<<"$manifest"; then
  fail 'RediWM default wallpaper remains in the rootfs'
fi

if grep -Fq 'squashfs-root/usr/share/applications/artix-installer.desktop' <<<"$manifest"; then
  fail 'live ISO ships an Artix installer desktop shortcut'
fi
for live_path in \
  etc/artools/live.conf \
  etc/dinit.d/dinx-live-autologin \
  etc/dinit.d/dinx-keyring-populate \
  etc/dinit.d/boot.d/rediwm-dm \
  etc/dinit.d/boot.d/dinx-live-autologin \
  etc/dinit.d/root-ro \
  etc/dinit.d/early-root-rw.target \
  usr/local/libexec/dinx-live-autologin \
  usr/local/libexec/dinx-live-session \
  etc/polkit-1/rules.d/00-dinx-live-passwordless.rules \
  "etc/skel/Desktop/Install DINX.desktop" \
  usr/share/applications/dinx-installer.desktop \
  usr/lib/librewolf/browser/defaults/preferences/dinx-live.js \
  etc/issue; do
  grep -Fq "squashfs-root/$live_path" <<<"$livefs_manifest" \
    || fail "missing livefs path: $live_path"
done
live_cli_issue=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/issue)
grep -Fq 'DINX Linux' <<<"$live_cli_issue" || fail 'live CLI login banner is not branded as DINX Linux'
if grep -Eiq 'Artix' <<<"$live_cli_issue"; then
  fail 'live CLI login banner still identifies Artix'
fi
# The livefs is an overlay; rediwm-dm's service file is inherited from rootfs.
grep -Fq 'squashfs-root/etc/dinit.d/boot.d/rediwm-dm -> /etc/dinit.d/rediwm-dm' <<<"$livefs_manifest" \
  || fail 'livefs rediwm-dm boot link does not target the inherited rootfs service'

if grep -Fq '/etc/dinit.d/root-ro' <<<"$manifest" \
  || grep -Fq '/etc/dinit.d/early-root-rw.target' <<<"$manifest"; then
  fail 'live-only root remount overrides leaked into the installed rootfs'
fi
# These catalogs must reach the actual ISO; launcher labels are not UI translations.
for language in pt_BR pt es; do
  for application in krita inkscape; do
    catalog="usr/share/locale/$language/LC_MESSAGES/$application.mo"
    grep -Fq "squashfs-root/$catalog" <<<"$manifest" \
      || fail "missing runtime translation catalog: $catalog"
  done
done
# man-db/man-pages/texinfo are builder-only; their payloads are stripped from
# the final images (see scripts/iso-tools/mksquashfs strip_documentation).
for stripped_path in \
  usr/share/man \
  usr/share/gtk-doc \
  usr/share/help \
  usr/share/info; do
  if grep -Fq "squashfs-root/$stripped_path/" <<<"$manifest" \
    || grep -Fq "squashfs-root/$stripped_path/" <<<"$livefs_manifest"; then
    fail "documentation payload survived the final squashfs: $stripped_path"
  fi
done
if grep -F 'squashfs-root/usr/share/doc/' <<<"$manifest" \
  | grep -E '^-' \
  | grep -Ev '/SOURCE$' \
  | grep -Eiv '/(COPYING|LICEN[CS]E|copyright|licencia)[^/]*$' \
  | grep -q .; then
  fail 'non-license files survived under usr/share/doc in the rootfs'
fi
live_policy_path=etc/polkit-1/rules.d/00-dinx-live-passwordless.rules
if grep -Fq "squashfs-root/$live_policy_path" <<<"$manifest"; then
  fail 'live-only Polkit authorization leaked into the installed rootfs'
fi
live_policy=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" "$live_policy_path")
grep -Fq 'subject.user === "dinx"' <<<"$live_policy" \
  || fail 'live Polkit rule is not scoped to the dinx live user'
if grep -Eq 'subject\.(active|local)' <<<"$live_policy"; then
  fail 'live Polkit rule still requires elogind session state'
fi
grep -Fq 'return polkit.Result.YES;' <<<"$live_policy" \
  || fail 'live Polkit rule does not authorize without credentials'
if grep -Eq 'auth_(admin|self)' <<<"$live_policy"; then
  fail 'live Polkit rule still requires authentication'
fi
for target in root-ro early-root-rw.target; do
  live_root_mount=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" "etc/dinit.d/$target")
  grep -Fqx 'command = /bin/true' <<<"$live_root_mount" \
    || fail "livefs does not bypass the overlay remount in $target"
done
live_conf=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/artools/live.conf)
grep -Eq '^AUTOLOGIN=true$' <<<"$live_conf" \
  || fail 'livefs does not enable DINX autologin'
live_autologin=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/local/libexec/dinx-live-autologin)
grep -Fq 'install -d -o dinx -g dinx -m 0700 /run/dinx-session' <<<"$live_autologin" \
  || fail 'livefs autologin does not provision the private session runtime dir'
live_dm_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/rediwm/dm.conf)
grep -Fqx 'autologin_user = dinx' <<<"$live_dm_config" || fail 'live rediwm-dm does not autologin the live user'
grep -Fqx 'autologin_session = dinx-rediwm' <<<"$live_dm_config" \
  || fail 'live rediwm-dm autologin does not select the DINX RediWM session'
grep -Fqx 'greeter_user = rediwm-greeter' <<<"$live_dm_config" || fail 'live rediwm-dm does not use the greeter account'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' <<<"$live_dm_config" \
  || fail 'live rediwm-dm does not launch the RediWM greeter after logout'
live_rediwm=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/wayland-sessions/dinx-rediwm.desktop)
grep -Fqx 'Exec=/usr/local/libexec/dinx-live-session' <<<"$live_rediwm" \
  || fail 'live RediWM session does not launch through the live wrapper'
live_dm_unit=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/dinit.d/rediwm-dm)
grep -Fqx 'type             = process' <<<"$live_dm_unit" || fail 'live dinit does not supervise rediwm-dm'
grep -Fqx 'command          = /usr/local/bin/rediwm-dm' <<<"$live_dm_unit" || fail 'live rediwm-dm service is not active'
! grep -Fq '/usr/bin/pacman-key' <<<"$live_autologin" \
  || fail 'live greeter setup runs keyring operations before rediwm-dm'
live_autologin_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/dinit.d/dinx-live-autologin)
grep -Fq 'command = /usr/local/libexec/dinx-live-autologin' <<<"$live_autologin_service" \
  || fail 'livefs autologin service command is incorrect'
grep -Fqx 'depends-on = local.target' <<<"$live_autologin_service" \
  || fail 'livefs autologin service does not depend on local.target'
grep -Fqx 'depends-on = artix-live' <<<"$live_autologin_service" \
  || fail 'livefs autologin service does not depend on artix-live'
! grep -Fqx 'depends-on = pacman-init' <<<"$live_autologin_service" \
  || fail 'live greeter setup must not depend on keyring population'
! grep -Fqx 'depends-on = local.target artix-live' <<<"$live_autologin_service" \
  || fail 'livefs autologin service combines dependencies into one unresolved service name'
! grep -Fqx 'waits-for = firewalld' <<<"$live_autologin_service" \
  || fail 'live autologin must not block the desktop on Firewalld startup'
live_session_launcher=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/local/libexec/dinx-live-session)
! grep -Fq '/usr/local/libexec/dinx-live-autologin' <<<"$live_session_launcher" \
  || fail 'live preparation must not be called from the River launcher'
! grep -Fq '/usr/local/libexec/dinx-plymouth-quit' <<<"$live_session_launcher" \
  || fail 'Plymouth handoff must not be called from the River launcher'
grep -Fq 'dinx-session-bus /usr/local/libexec/dinx-rediwm-session' <<<"$live_session_launcher" \
  || fail 'live session launcher does not start the RediWM session'
root_dm_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/rediwm-dm)
grep -Eq '^command[[:space:]]*=[[:space:]]*/usr/local/bin/rediwm-dm$' <<<"$root_dm_service" \
  || fail 'installed rediwm-dm service command is incorrect'
grep -Eq '^smooth-recovery[[:space:]]*=[[:space:]]*true$' <<<"$root_dm_service" \
  || fail 'installed rediwm-dm service does not preserve smooth recovery'
grep -Eq '^restart-delay[[:space:]]*=[[:space:]]*7$' <<<"$root_dm_service" \
  || fail 'installed rediwm-dm service does not wait for greeter teardown'
grep -Eq '^depends-on[[:space:]]*=[[:space:]]*login\.target$' <<<"$root_dm_service" \
  || fail 'installed rediwm-dm service does not use the login target'
if grep -Fq 'dinx-live-autologin' <<<"$root_dm_service"; then
  fail 'live-only autologin dependency leaked into the installed rediwm-dm service'
fi
root_seatd_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/seatd)
grep -Fqx 'command = /usr/bin/seatd -g seat -n 3' <<<"$root_seatd_service" \
  || fail 'installed seatd service is missing or does not restrict clients to the seat group'
root_services_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/modules/services-artix.conf)
grep -Fqx '  - name: "seatd"' <<<"$root_services_config" \
  || fail 'Calamares does not enable seatd on installed systems (rediwm greeter has no seat backend)'
root_polkit_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/polkit)
grep -Fqx 'command = /usr/lib/polkit-1/polkitd --no-debug' <<<"$root_polkit_service" \
  || fail 'installed polkit dinit service is missing (polkitd never reaches the system bus; Atlas reports polkit missing)'
grep -Fqx 'depends-on = dbus' <<<"$root_polkit_service" \
  || fail 'installed polkit service does not wait for the system bus (polkitd exits 1 before dbus starts)'
grep -Fqx '  - name: "polkit"' <<<"$root_services_config" \
  || fail 'Calamares does not enable polkit on installed systems'
keyring_bootstrap_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/dinx-keyring-bootstrap)
grep -Fqx 'command = /usr/local/libexec/dinx-keyring-bootstrap' <<<"$keyring_bootstrap_service" \
  || fail 'installed DINX keyring bootstrap command is incorrect'
! grep -Fq 'stop-command =' <<<"$keyring_bootstrap_service" \
  || fail 'installed DINX keyring bootstrap still discards its persistent keyring during shutdown'
grep -Fqx 'depends-on = local.target' <<<"$keyring_bootstrap_service" \
  || fail 'installed DINX keyring bootstrap does not wait for local.target'
keyring_populate_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/dinx-keyring-populate)
grep -Fqx 'command = /usr/local/libexec/dinx-keyring-populate' <<<"$keyring_populate_service" \
  || fail 'installed DINX keyring population command is incorrect'
grep -Fqx 'depends-on = dinx-keyring-bootstrap' <<<"$keyring_populate_service" \
  || fail 'installed DINX keyring population does not wait for its keyring bootstrap'
live_keyring_populate_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/dinit.d/dinx-keyring-populate)
grep -Fqx 'command = /usr/local/libexec/dinx-keyring-populate' <<<"$live_keyring_populate_service" \
  || fail 'live DINX keyring population command is incorrect'
grep -Fqx 'depends-on = pacman-init' <<<"$live_keyring_populate_service" \
  || fail 'live DINX keyring population does not wait for pacman-init'


required_paths=(
  etc/calamares/branding/dinx/branding.desc
  etc/calamares/branding/dinx/show.qml
  etc/calamares/branding/dinx/DinxSlide.qml
  etc/calamares/branding/dinx/notesqml.qml
  etc/calamares/branding/dinx/stylesheet.qss
  etc/calamares/branding/dinx/lang/calamares-dinx_pt_BR.qm
  etc/calamares/branding/dinx/lang/calamares-dinx_pt_PT.qm
  etc/calamares/branding/dinx/lang/calamares-dinx_es.qm
  etc/calamares/modules/notesqml.conf
  etc/calamares/modules/packages.conf
  etc/calamares/modules/mount.conf
  etc/calamares/modules/bootloader.conf
  usr/local/libexec/dinx-grub-install
  etc/calamares/modules/postcfg.conf
  etc/calamares/modules/finished.conf
  etc/mkinitcpio.conf.d/20-dinx-plymouth.conf
  etc/calamares/modules/services-artix.conf
  etc/calamares/modules/unpackfs.conf
  etc/calamares/modules/users.conf
  etc/calamares/modules/welcome.conf
  etc/calamares/settings.conf
  etc/mkinitcpio.conf.d/20-dinx-emmc.conf
  etc/default/grub.d/40-dinx-windows.cfg
  etc/dinit.d/rediwm-dm
  etc/rediwm/dm.conf
  etc/pam.d/rediwm-dm
  etc/pam.d/rediwm-dm-autologin
  etc/pam.d/rediwm-greeter
  usr/local/bin/rediwm-dm
  usr/local/bin/rediwm
  usr/share/xkeyboard-config-2/rules/evdev
  usr/local/libexec/rediwm-greeter-launch
  etc/dinit.d/dinx-plymouth-quit
  etc/dinit.d/boot.d/dinx-plymouth-quit
  etc/dinit.d/dinx-keyring-bootstrap
  etc/dinit.d/dinx-keyring-populate
  etc/dinit.d/boot.d/dinx-keyring-populate
  usr/local/libexec/dinx-keyring-bootstrap
  usr/local/libexec/dinx-keyring-populate
  usr/share/pacman/keyrings/dinx.gpg
  usr/share/pacman/keyrings/dinx-trusted
  usr/share/pacman/keyrings/dinx-revoked
  etc/pacman.d/dinx-mirrorlist
  etc/plymouth/plymouthd.conf
  usr/bin/plymouth
  usr/bin/plymouthd
  usr/lib/plymouth/script.so
  usr/local/libexec/dinx-plymouth-quit
  usr/share/plymouth/themes/dinx/dinx.plymouth
  usr/share/plymouth/themes/dinx/dinx.script
  usr/share/plymouth/themes/dinx/logo.png
  usr/bin/unsquashfs
  usr/local/libexec/dinx-graphics-environment.sh
  usr/bin/reboot
  usr/bin/poweroff
  usr/share/applications/dinx-lock.desktop
  usr/local/libexec/dinx-gaming
  usr/bin/setsid
  usr/local/bin/dinx-alpha7-hardware-report
  usr/local/bin/dinx-doctor
  usr/share/wayland-sessions/dinx-gaming.desktop
  usr/bin/flatpak
  usr/local/bin/haruna
  usr/share/color-schemes/DINXDark.colors
  usr/share/dbus-1/system-services/org.bluez.service
  usr/share/dbus-1/system-services/org.fedoraproject.FirewallD1.service
  etc/dinit.d/dinx-firewall
  etc/dinit.d/dinx-zram
  usr/local/libexec/dinx-nft-firewall
  usr/local/libexec/dinx-zram-setup
  etc/nftables.d/dinx.nft
  usr/local/libexec/dinx-audio-activate
  usr/local/libexec/dinx-session-bus
  etc/dinit.d/user/pipewire
  etc/dinit.d/user/pipewire-pulse
  etc/dinit.d/user/wireplumber
  usr/local/bin/rediwm
  usr/bin/dinx-first-run
  usr/libexec/dinx-first-run/apply-rediwm-bar
  usr/share/applications/dinx-first-run.desktop
  usr/local/libexec/dinx-desktop-first-run
  usr/local/libexec/dinx-qt6ct-palette-seed
  etc/profile.d/dinx.sh
  etc/default/useradd
  etc/fish/config.fish
  etc/skel/.bash_profile
  etc/skel/.config/gtk-3.0/settings.ini
  etc/skel/.config/gtk-4.0/settings.ini
  etc/skel/.config/qt6ct/qt6ct.conf
  etc/skel/.config/qt6ct/colors/DINX.conf
  etc/skel/.bashrc
  usr/bin/qt6ct
  usr/share/themes/adw-gtk3/gtk-3.0/gtk.css
  usr/share/themes/adw-gtk3/gtk-4.0/gtk.css
  usr/share/themes/adw-gtk3-dark/gtk-3.0/gtk.css
  usr/share/themes/adw-gtk3-dark/gtk-4.0/gtk.css
  usr/lib/libKF6BreezeIcons.so.6
  usr/share/icons/MoreWaita/index.theme
  usr/share/icons/Adwaita/index.theme
  usr/share/icons/Adwaita/cursors/left_ptr
  usr/share/icons/AdwaitaLegacy/index.theme
  usr/share/icons/hicolor/index.theme
  usr/share/icons/default/index.theme
  usr/bin/xdg-user-dirs-update
  usr/local/libexec/dinx-sync-session-theme
  usr/local/libexec/dinx-set-theme
  usr/local/libexec/dinx-graphics-profile
  usr/lib/dri/virtio_gpu_dri.so
  usr/lib/dri/vmwgfx_dri.so
  usr/lib/dri/r600_dri.so
  usr/lib/dri/r600_drv_video.so
  usr/lib/dri/iris_dri.so
  usr/bin/beemodel
  usr/bin/qemu-x86_64
  opt/beemodel/beemodel
  usr/share/icons/hicolor/scalable/apps/beemodel.svg
  usr/share/dinx/theme/DINX.json
  usr/bin/octopi
  usr/lib/octopi/octphelper
  usr/share/applications/octopi.desktop
  usr/bin/pori
  usr/local/libexec/pori-mount-service
  usr/bin/7z
  usr/bin/7za
  usr/bin/7zr
  usr/bin/7zipl
  usr/local/bin/7zipl
  usr/lib/7zip/7z.so
  usr/share/applications/org.sevenzipl.SevenZipL.desktop
  usr/bin/atrium
  usr/share/applications/atrium.desktop
  usr/share/icons/hicolor/128x128/apps/atrium.png
  usr/share/icons/hicolor/scalable/apps/org.sevenzipl.SevenZipL.svg
  usr/share/metainfo/org.sevenzipl.SevenZipL.metainfo.xml
  usr/share/applications/io.github.diegopvlk.Cine.desktop
  usr/bin/gparted
  usr/share/polkit-1/actions/org.gnome.gparted.policy
  usr/bin/fish
  usr/bin/nano
  usr/bin/ffmpeg
  usr/bin/btop
  usr/bin/dialog
  usr/bin/fzf
  usr/bin/sftp
  usr/bin/sqlite3
  usr/bin/tmux
  usr/bin/watch
  usr/bin/whiptail
  usr/lib/ssh/sftp-server
  usr/bin/nvtop
  usr/bin/pavucontrol-qt
  usr/bin/blueman-manager
  usr/bin/bluetoothctl
  usr/bin/upower
  usr/bin/inxi
  usr/bin/lspci
  usr/bin/lsusb
  usr/bin/git
  usr/bin/curl
  usr/bin/less
  usr/bin/jq
  usr/bin/rsync
  usr/bin/nm-connection-editor
 usr/bin/paru
  usr/bin/checkupdates
  usr/lib/firmware/amdgpu/cyan_skillfish2_pfp.bin.zst
  usr/share/vulkan/icd.d/intel_icd.json
  usr/lib/libvulkan_intel.so
  usr/share/vulkan/icd.d/radeon_icd.json
  usr/share/vulkan/icd.d/lvp_icd.json
  usr/lib/libvulkan_lvp.so
  usr/lib/qt6/qml/QtQuick/Controls/Fusion/qmldir
  usr/lib/qt6/qml/QtQuick/Controls/Fusion/libqtquickcontrols2fusionstyleplugin.so
  etc/xdg/kdenliverc
  usr/share/dinx/flatpak-apps.json
  usr/bin/vulkaninfo
  usr/lib/dri/virtio_gpu_dri.so
  usr/lib/dri/vmwgfx_dri.so
  etc/paru.conf
  usr/share/flatpak/remotes.d/flathub.flatpakrepo
  usr/bin/localsend-gtk
  usr/share/applications/localsend-gtk.desktop
  usr/bin/hoptodesk
  usr/share/applications/hoptodesk.desktop
  usr/lib/hoptodesk/dinx-theme-default
  usr/bin/dinx-dock
  usr/bin/dinx-dockctl
  usr/bin/formportal
  usr/share/applications/FormPortal.desktop
  usr/bin/artcraft-launcher
  usr/share/applications/ai.storyteller.artcraft-launcher.desktop
  usr/bin/splay
  usr/bin/splayctl
  usr/share/applications/com.penberg.splay.ui.desktop
  usr/share/icons/hicolor/scalable/apps/com.penberg.splay.ui.svg
  usr/share/licenses/splay/LICENSE.md
  usr/bin/faderframe
  usr/lib/faderframe/faderframe
  usr/lib/faderframe/bin/faderframe
  usr/lib/faderframe/lib/libgtk-4.so.1
  usr/lib/faderframe/lib/gstreamer/libgstreamer-1.0.so.0
  usr/lib/faderframe/lib/gstreamer-1.0/libgstcoreelements.so
  usr/lib/faderframe/share/glib-2.0/schemas/gschemas.compiled
  usr/share/applications/io.github.BurningTreeC.FaderFrame.desktop
  usr/share/icons/hicolor/scalable/apps/io.github.BurningTreeC.FaderFrame.svg
  usr/share/metainfo/io.github.BurningTreeC.FaderFrame.metainfo.xml
  usr/share/mime/packages/io.github.BurningTreeC.FaderFrame.xml
  usr/share/licenses/faderframe/LICENSE
  usr/share/licenses/faderframe/THIRD_PARTY_LICENSES.md
  usr/local/bin/rediwm-files
  usr/local/share/applications/rediwm-files.desktop
  usr/local/bin/rediwm-clock
  usr/local/bin/rediwm-video-thumbnail
  usr/local/bin/rediwm-terminal
  usr/local/share/applications/rediwm-terminal.desktop
  usr/bin/librewolf
  usr/lib/librewolf/librewolf
  usr/lib/librewolf/distribution/policies.json
  usr/share/applications/librewolf.desktop
  usr/share/glib-2.0/schemas/gschemas.compiled
  usr/bin/firewall-cmd
  usr/bin/firewall-offline-cmd
  usr/bin/firewalld
  usr/bin/firewall-config
  usr/share/applications/firewall-config.desktop
  usr/share/polkit-1/actions/org.fedoraproject.FirewallD1.desktop.policy.choice
  usr/bin/wl-copy
  usr/bin/wl-paste
  usr/lib/bluetooth/bluetoothd
  usr/share/applications/pavucontrol-qt.desktop
  usr/bin/calamares
  usr/share/polkit-1/actions/io.calamares.calamares.policy
  usr/bin/dconf
  usr/share/glib-2.0/schemas/org.gnome.desktop.interface.gschema.xml
  etc/dconf/profile/user
  etc/dconf/db/local
  etc/dconf/db/local.d/99-dinx-dark
  usr/share/wayland-sessions/dinx-rediwm.desktop
  usr/local/libexec/dinx-rediwm-session
  usr/local/libexec/dinx-vmsvga-gl
  etc/dinit.d/user/dbus
  etc/skel/.config/fastfetch/config.jsonc
  usr/bin/fastfetch
  etc/skel/.config/PaintDali/PaintDali.conf
  opt/ibis-office/usr/bin/ibisOffice
  usr/local/bin/ibis-office
  usr/share/applications/ibis-office.desktop
  usr/bin/vengi-voxedit
  opt/vengi-voxedit/AppRun
  usr/local/libexec/dinx-app-env
  usr/local/bin/krita
  usr/local/bin/kdenlive
  usr/local/share/applications/org.kde.kdenlive.desktop
  usr/local/bin/inkscape
  etc/skel/.config/inkscape/preferences.xml
  usr/local/bin/beemodel
  usr/local/bin/Arandu
  usr/local/bin/vengi-voxedit
  usr/local/bin/altered-audio-editor
  usr/local/bin/oxybrush
  usr/bin/atrium
  usr/local/bin/atrium
  usr/bin/greycard
  usr/bin/greycard-ui
  usr/share/applications/greycard.desktop
  usr/bin/OpenAudioEditor
  usr/share/applications/open-audio-editor.desktop
  usr/share/applications/atrium.desktop
  usr/share/icons/hicolor/128x128/apps/atrium.png
  usr/local/share/applications/beemodel.desktop
  usr/bin/beemodel
  usr/bin/qemu-x86_64
  opt/beemodel/beemodel
  usr/share/icons/hicolor/scalable/apps/beemodel.svg
  etc/xdg/kdenliverc
  usr/local/libexec/dinx-grub-install
  usr/local/libexec/dinx-rediwm-session-ready
  etc/mkinitcpio.conf.d/20-dinx-emmc.conf
  usr/local/share/applications/oxybrush.desktop
  etc/locale.gen
  usr/lib/locale/pt_BR.UTF-8/LC_IDENTIFICATION
  usr/lib/locale/de_DE.UTF-8/LC_IDENTIFICATION
  usr/lib/locale/en_US.UTF-8/LC_IDENTIFICATION
  usr/local/libexec/dinx-lock
  usr/bin/dbus-send
  usr/bin/lxqt-policykit-agent
  usr/bin/pkexec
  usr/bin/zenity
  usr/bin/pgrep
  usr/bin/timeout
  usr/local/libexec/dinx-installer
  usr/local/libexec/dinx-gparted
  usr/local/libexec/dinx-approve-desktop-launcher
  usr/bin/python3
  usr/bin/ps
  usr/share/applications/calamares.desktop
  usr/bin/brightnessctl
  usr/share/applications/com.pori.app.desktop
  usr/local/share/applications/gparted.desktop
  usr/local/share/applications/blueman-manager.desktop
  usr/local/libexec/dinx-bluetooth-manager
  usr/local/share/applications/nm-connection-editor.desktop
  usr/local/share/applications/pavucontrol-qt.desktop
  usr/local/share/applications/btop.desktop
  usr/local/share/applications/nvtop.desktop
  usr/local/share/applications/mimeinfo.cache
  usr/share/applications/gparted.desktop
  usr/share/grub/themes/artix/theme.txt
  etc/calamares/branding/dinx/dinx.svg
  etc/calamares/branding/dinx/dinx-ray-mark.svg
  etc/calamares/branding/dinx/dinx-emblem.png
  usr/lib/calamares/modules/services-artix/main.py
  usr/lib/calamares/modules/services-artix/module.desc
  usr/lib/calamares/modules/postcfg/main.py
  usr/lib/calamares/modules/postcfg/module.desc
  usr/share/dinx/branding/dinx-ray-mark.txt
  usr/share/dinx/branding/dinx-ray-mark.svg
  usr/share/dinx/branding/dinx-emblem.png
  usr/share/fonts/dinx-noto-latin/NotoSans-Regular.ttf
  usr/share/fonts/dinx-noto-latin/NotoSans-Bold.ttf
  usr/share/fonts/dinx-noto-latin/NotoSans-Italic.ttf
  usr/share/fonts/dinx-noto-latin/NotoSans-BoldItalic.ttf
  usr/share/fonts/dinx-noto-latin/NotoSansMono-Regular.ttf
  usr/share/grub/themes/artix/logo.png
)

for path in "${required_paths[@]}"; do
  iso_manifest_contains_path "$path" <<<"$manifest" \
    || fail "missing ISO path (exact path required): $path"
done
if profile_has_package mydia; then
  for path in usr/bin/mydia usr/share/applications/mydia.desktop; do
    iso_manifest_contains_path "$path" <<<"$manifest" \
      || fail "missing ISO path (exact path required): $path"
  done
fi
if profile_has_package rufin; then
  for path in usr/bin/rufin usr/share/applications/app.rufin.rufin.desktop; do
    iso_manifest_contains_path "$path" <<<"$manifest" \
      || fail "missing ISO path (exact path required): $path"
  done
fi
for image_manifest in "$manifest" "$livefs_manifest"; do
  for shadow_wrapper in usr/local/bin/gparted usr/local/bin/firewall-config; do
    if iso_manifest_contains_path "$shadow_wrapper" <<<"$image_manifest"; then
      fail "local wrapper shadows an upstream Polkit-aware application: $shadow_wrapper"
    fi
  done
  for unused_path in \
    etc/skel/.config/dinx/theme.json \
    usr/share/dinx/branding/dinx-linux-logo.svg; do
    if grep -Fq "/$unused_path" <<<"$image_manifest"; then
      fail "unreferenced branding/config payload remains in the ISO: $unused_path"
    fi
  done
  unused_calamares_matches=$(
    grep -E 'squashfs-root/(etc/calamares-config-switcher\.conf|usr/bin/calamares-config-switcher|usr/share/applications/calamares-config-switcher\.desktop|usr/lib/calamares/modules/basestrap/[^/[:space:]]+|usr/share/calamares/modules/basestrap\.conf|usr/share/calamares/branding/(artix|artix-next)/[^/[:space:]]+)' \
      <<<"$image_manifest" | grep -v '^d' || true
  )
  if [[ -n "$unused_calamares_matches" ]]; then
    printf '%s\n' "$unused_calamares_matches" >&2
    fail 'unused Artix Calamares branding, switcher or basestrap payload remains in the ISO'
  fi
done
grep -Eq '/var/lib/pacman/local/dinx-noto-latin-[^/]*/' <<<"$manifest" \
  || fail 'DINX Noto Latin provider package metadata is missing from the installed rootfs'
iso_profile_roster="$script_dir/../distro/iso/iso-profiles/dinx/profile.yaml"
[[ -r "$iso_profile_roster" ]] || fail 'DINX ISO profile roster is not readable'
for roster_package in rediwm dinx-first-run; do
  grep -Eq "^[[:space:]]+- ${roster_package}([[:space:]]|$)" "$iso_profile_roster" \
    || fail "the RediWM session roster entry is missing from the ISO profile: $roster_package"
done
for retired_roster_package in aqueous pearl dinx-pearl-themes matugen river kwm kwim greetd greetd-agreety dinx-greeter; do
  if grep -Eq "^[[:space:]]+- ${retired_roster_package}([[:space:]]|$)" "$iso_profile_roster"; then
    printf '%s\n' "retired roster entry: $retired_roster_package" >&2
    fail "retired Aqueous/Pearl package remains in the ISO profile roster: $retired_roster_package"
  fi
done
for excluded_roster_package in audacity tauridium localsend glass tenacity waveedit obs-studio tailremote ducksdrive rclone trayscale tailscale tailscale-dinit ktailctl pi nodejs; do
  if grep -Eq "^[[:space:]]+- ${excluded_roster_package}([[:space:]]|$)" "$iso_profile_roster"; then
    fail "excluded application or dependency remains in the ISO profile roster: $excluded_roster_package"
  fi
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  for excluded_package in audacity tauridium localsend glass tenacity waveedit obs-studio tailremote ducksdrive rclone trayscale tailscale tailscale-dinit ktailctl pi nodejs; do
    if iso_manifest_contains_package "$excluded_package" <<<"$image_manifest"; then
      fail "excluded application or dependency remains in the ISO: $excluded_package"
    fi
  done
  for excluded_path in \
    usr/bin/audacity \
    opt/audacity \
    usr/share/applications/audacity.desktop \
    usr/bin/tauridium \
    usr/local/bin/tauridium \
    usr/lib/tauridium \
    usr/share/applications/Tauridium.desktop \
    opt/localsend \
    usr/bin/localsend \
    usr/share/applications/localsend.desktop \
    usr/bin/glass \
    usr/share/glass \
    usr/share/applications/glass.desktop \
    usr/bin/tenacity \
    usr/share/applications/org.tenacityaudio.Tenacity.desktop \
    usr/bin/waveedit \
    usr/local/bin/waveedit \
    opt/waveedit \
    usr/share/applications/waveedit.desktop \
    usr/bin/obs \
    usr/local/bin/obs \
    usr/share/applications/com.obsproject.Studio.desktop \
    usr/bin/tailremote \
    usr/local/bin/tailremote \
    usr/share/tailremote \
    usr/bin/pi \
    usr/local/bin/pi \
    opt/pi \
    usr/bin/node \
    usr/bin/npm \
    usr/share/applications/tailremote.desktop \
    usr/share/applications/7zip.desktop \
    usr/bin/ducksdrive \
    usr/local/bin/ducksdrive \
    usr/bin/rclone \
    usr/bin/trayscale \
    usr/bin/ktailctl \
    usr/bin/tailscale \
    usr/sbin/tailscaled \
    usr/bin/tailscaled \
    usr/share/applications/ducksdrive.desktop \
    usr/share/applications/trayscale.desktop; do
    if iso_manifest_contains_path "$excluded_path" <<<"$image_manifest"; then
      fail "excluded application or dependency payload remains in the ISO: $excluded_path"
    fi
  done
  if iso_manifest_contains_package flameshot <<<"$image_manifest" \
    || iso_manifest_contains_path usr/bin/flameshot <<<"$image_manifest" \
    || iso_manifest_contains_path opt/flameshot/AppRun <<<"$image_manifest" \
    || iso_manifest_contains_path usr/share/applications/flameshot.desktop <<<"$image_manifest"; then
    fail 'disabled Flameshot payload remains in the ISO'
  fi
  if grep -Eq '/var/lib/pacman/local/sane-[^/]*/' <<<"$image_manifest"; then
    fail 'disabled NEXT SANE package metadata remains in the ISO'
  fi
  if grep -Eq '(^|[[:space:]])usr/bin/scanimage([[:space:]]|$)' <<<"$image_manifest"; then
    fail 'disabled NEXT SANE scanimage payload remains in the ISO'
  fi
  if iso_manifest_contains_package mission-center <<<"$image_manifest"; then
    fail 'disabled NEXT Mission Center package metadata remains in the ISO'
  fi
done
if iso_manifest_contains_path opt/flameshot/Flameshot.AppImage <<<"$manifest"; then
  fail 'nested Flameshot AppImage remains in rootfs after repack'
fi
if iso_manifest_contains_path opt/pragtical/user/README.md <<<"$manifest"; then
  fail 'Pragtical portable user directory would override per-user XDG settings'
fi
for image_manifest in "$manifest" "$livefs_manifest"; do
  if grep -Eq '/var/lib/pacman/local/noto-fonts-[0-9][^/]*/' <<<"$image_manifest"; then
    fail 'full upstream Noto package metadata is present despite the DINX subset provider'
  fi
done
for package in 7zip 7zip-gui amberol atlas-pm atrium cine flatpak ibis-office formportal pragtical craft-launcher splay faderframe hoptodesk fastfetch pig kdenlive localsend-gtk greycard open-audio-editor lxqt-policykit polkit rediwm sessions dinx-first-run dinx-dock video-trimmer vengi-voxedit; do
  grep -Eq "/var/lib/pacman/local/${package}-[^/]*/" <<<"$manifest" \
    || fail "required desktop application is not installed in rootfs: $package"
done
# Reject stale cached packages even when their names and executable paths match.
assert_current_iso_package() (
  local package=$1 version_key=$2 package_dir pkgrel version
  package_dir="$script_dir/../distro/packages/$package"
  . "$package_dir/source.env"
  version=${!version_key}
  pkgrel=$(awk -F= '$1 == "pkgrel" { print $2; exit }' "$package_dir/PKGBUILD")
  [[ "$pkgrel" =~ ^[1-9][0-9]*$ ]] || fail "$package has an invalid pkgrel"
  iso_manifest_contains_path "var/lib/pacman/local/$package-$version-$pkgrel/desc" <<<"$manifest" \
    || fail "stale $package package in the ISO: expected $version-$pkgrel"
)
assert_current_iso_package pori PORI_VERSION
assert_current_iso_package atlas-pm ATLAS_PM_VERSION
assert_current_iso_package rediwm REDIWM_VERSION
assert_current_iso_package 7zip SEVENZIP_VERSION
assert_current_iso_package 7zip-gui SEVENZIP_GUI_VERSION
assert_current_iso_package atrium ATRIUM_VERSION
assert_current_iso_package greycard GREYCARD_VERSION
assert_current_iso_package hoptodesk HOPTODESK_VERSION
assert_current_iso_package formportal FORMPORTAL_VERSION
assert_current_iso_package craft-launcher CRAFT_LAUNCHER_VERSION
assert_current_iso_package splay SPLAY_VERSION
assert_current_iso_package faderframe FADERFRAME_VERSION
assert_current_iso_package pig PIG_VERSION
assert_current_iso_package open-audio-editor OPEN_AUDIO_EDITOR_VERSION

for package in mydia rufin; do
  if profile_has_package "$package"; then
    grep -Eq "/var/lib/pacman/local/${package}-[^/]*/" <<<"$manifest" \
      || fail "required desktop application is not installed in rootfs: $package"
  fi
done
for retired_app in wordcraft gridcraft pdfcraft onlyoffice zrythm impasto blockbench transit qps sane seafoam-settings phyto dome morghulis pcmanfm qtfm ptyxis mission-center river kwm kwim greetd dinx-greeter shikane redbean dintor losslesscut swaylock phinger-cursors papirus-icon-theme lxqt-archiver faro shelly top-player freedownloadmanager; do
  if iso_manifest_contains_package "$retired_app" <<<"$manifest"; then
    fail "retired desktop package metadata remains in rootfs: $retired_app"
  fi
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  for retired_shell_path in \
    usr/bin/morghulis \
    usr/bin/pcmanfm \
    usr/share/applications/pcmanfm.desktop \
    usr/local/share/applications/pcmanfm.desktop \
    usr/share/wayland-sessions/dinx-river-kwm-morghulis.desktop \
    usr/share/glib-2.0/schemas/com.arkye.morghulis.gschema.xml; do
    if iso_manifest_contains_path "$retired_shell_path" <<<"$image_manifest"; then
      fail "retired shell or file-manager payload remains in the ISO: $retired_shell_path"
    fi
  done
done
grep -Eq '/var/lib/pacman/local/morewaita-icon-theme-[^/]*/' <<<"$manifest" \
  || fail 'MoreWaita icon theme package metadata is missing from the ISO rootfs'
grep -Eq '/var/lib/pacman/local/adwaita-icon-theme-[^/]*/' <<<"$manifest" \
  || fail 'Adwaita icon theme package metadata is missing from the ISO rootfs'
# KParts -> KIO -> KIconThemes retains breeze-icons and its embedded icon
# resources for Calamares. MoreWaita with Adwaita fallback is the desktop default;
# duplicate filesystem Breeze themes are removed, not the runtime library.
for package in kparts kio kiconthemes breeze-icons; do
  grep -Eq "/var/lib/pacman/local/${package}-[^/]*/" <<<"$manifest" \
    || fail "Calamares dependency chain package is missing from ISO rootfs: $package"
done
source "$script_dir/../distro/packages/calamares/source.env"
calamares_pkgrel=$(awk -F= '$1 == "pkgrel" { print $2; exit }' \
  "$script_dir/../distro/packages/calamares/PKGBUILD")
[[ "$calamares_pkgrel" =~ ^[1-9][0-9]*$ ]] || fail 'DINX Calamares pkgrel is invalid'
calamares_package_version="$CALAMARES_VERSION-$calamares_pkgrel"
calamares_db_dir="var/lib/pacman/local/calamares-$calamares_package_version"
iso_manifest_contains_path "$calamares_db_dir/desc" <<<"$manifest" \
  || fail "DINX Calamares package is missing from the ISO rootfs: $calamares_package_version"
calamares_db_version=$(unsquashfs -no-xattrs -no-progress -cat \
  "$tmp_dir/rootfs.img" "$calamares_db_dir/desc" \
  | awk 'previous == "%VERSION%" { print; exit } { previous = $0 }')
[[ "$calamares_db_version" == "$calamares_package_version" ]] \
  || fail "DINX Calamares package version mismatch: $calamares_db_version"
calamares_depends=$(
  unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" "$calamares_db_dir/desc" \
    | awk '$0 == "%DEPENDS%" { in_depends = 1; next } /^%/ { in_depends = 0 } in_depends'
)
if grep -Eq '^plasma-integration([<=>].*)?$' <<<"$calamares_depends"; then
  fail 'DINX Calamares package still declares the unused plasma-integration dependency'
fi
inkscape_prefs=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/skel/.config/inkscape/preferences.xml)
grep -Fq 'id="boot" mode="0" showsplash="0" showwelcome="0"' <<<"$inkscape_prefs" \
  || fail 'Inkscape still opens the splash or multi-page welcome on first launch'
cli_issue=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/issue)
grep -Fq 'DINX Linux' <<<"$cli_issue" || fail 'CLI login banner is not branded as DINX Linux'
if grep -Eiq 'Artix' <<<"$cli_issue"; then
  fail 'CLI login banner still identifies Artix'
fi
grep -Eq '/var/lib/pacman/local/adw-gtk-theme-[^/]*/' <<<"$manifest" \
  || fail 'stock adw-gtk-theme package metadata is missing from the ISO rootfs'
for image_manifest in "$manifest" "$livefs_manifest"; do
  if iso_manifest_contains_package dinx-gtk-themes <<<"$image_manifest"; then
    fail 'optional DINX GTK theme package metadata remains in the ISO'
  fi
  if grep -Eq 'squashfs-root/usr/share/themes/(Orchis[^/]*|Skeuos[^/]*|Fluent[^/]*|Jasper[^/]*)(/|[[:space:]]|$)' <<<"$image_manifest"; then
    fail 'optional DINX GTK theme assets remain in the ISO'
  fi
  for unused_asset in \
    usr/share/icons/breeze \
    usr/share/icons/breeze-dark \
    usr/share/imlib2/data/fonts/cinema.ttf \
    usr/share/imlib2/data/fonts/grunge.ttf \
    usr/share/imlib2/data/fonts/morpheus.ttf; do
    if iso_manifest_contains_path "$unused_asset" <<<"$image_manifest"; then
      fail "duplicate icon theme or unused sample font remains in the ISO: $unused_asset"
    fi
  done
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  # breeze-icons is a Calamares/KIconThemes runtime dependency, not a selected
  # DINX icon theme; Breeze defaults must remain absent.
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(breeze-[0-9]|breeze-cursors-|plasma-integration-|plasma-workspace-|qogir-icon-theme-|qqc2-breeze-style-|xdg-desktop-portal-kde-|zathura-|zathura-pdf-mupdf-|libmupdf-)[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'retired Qogir/Breeze style/cursor, Plasma, Zathura or MuPDF packages remain in the ISO'
  fi
  if forbidden_matches=$(grep -E "/var/lib/pacman/local/(ex-vi-compat|vim|vim-runtime)-[^/]*" <<<"$image_manifest"); then
    printf "%s\n" "$forbidden_matches" >&2
    fail "build-only Vim qualification packages remain in the ISO"
  fi
  for build_only_path in \
    usr/bin/ex \
    usr/bin/vedit \
    usr/bin/vi \
    usr/bin/view \
    usr/bin/vim; do
    if iso_manifest_contains_path "$build_only_path" <<<"$image_manifest"; then
      fail "build-only qualification or retired Vim executable remains in the ISO: $build_only_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(vlc|vlc-[^/]+|libvlc)-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'retired VLC package metadata remains in the ISO'
  fi
  for retired_media_path in \
    usr/bin/vlc \
    usr/bin/qvlc \
    usr/share/applications/vlc.desktop \
    usr/local/share/applications/vlc.desktop; do
    if grep -Fq "/$retired_media_path" <<<"$image_manifest"; then
      fail "retired VLC payload remains in the ISO: $retired_media_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/transit-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'disabled Transit package metadata remains in the ISO'
  fi
  for retired_transit_path in \
    usr/bin/transit \
    opt/transit \
    usr/share/applications/transit.desktop; do
    if grep -Fq "/$retired_transit_path" <<<"$image_manifest"; then
      fail "disabled Transit payload remains in the ISO: $retired_transit_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(qps|dome)-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'disabled Qps or Dome package metadata remains in the ISO'
  fi
  for retired_desktop_path in \
    usr/bin/qps \
    usr/bin/dome \
    usr/share/applications/qps.desktop \
    usr/local/share/applications/qps.desktop \
    usr/share/applications/org.aqueous.Dome.desktop; do
    if grep -Fq "/$retired_desktop_path" <<<"$image_manifest"; then
      fail "disabled Qps or Dome payload remains in the ISO: $retired_desktop_path"
    fi
  done
  for retired_pdf_path in \
    usr/bin/zathura \
    usr/lib/zathura/libpdf-mupdf.so \
    usr/share/applications/org.pwmt.zathura.desktop \
    usr/share/applications/org.pwmt.zathura-pdf-mupdf.desktop \
    usr/local/share/applications/org.pwmt.zathura.desktop; do
    if grep -Fq "/$retired_pdf_path" <<<"$image_manifest"; then
      fail "retired Zathura/MuPDF payload remains in the ISO: $retired_pdf_path"
    fi
  done
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  for strawberry_path in usr/bin/strawberry usr/share/applications/org.strawberrymusicplayer.strawberry.desktop; do
    if grep -Fq "/$strawberry_path" <<<"$image_manifest"; then
      fail "retired Strawberry payload remains in the ISO: $strawberry_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/strawberry-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'retired Strawberry package metadata remains in the ISO'
  fi
  for kolourpaint_path in \
    usr/bin/kolourpaint \
    usr/share/applications/org.kde.kolourpaint.desktop \
    usr/local/share/applications/org.kde.kolourpaint.desktop; do
    if grep -Fq "/$kolourpaint_path" <<<"$image_manifest"; then
      fail "retired KolourPaint payload remains in the ISO: $kolourpaint_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/kolourpaint-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'retired KolourPaint package metadata remains in the ISO'
  fi
  for bc250_path in \
    usr/bin/cyan-skillfish-governor-smu \
    usr/bin/bc250-control-center \
    usr/bin/bc250-control-center-cli \
    usr/bin/bc250-control-centerd \
    etc/cyan-skillfish-governor-smu/config.toml \
    etc/dinit.d/cyan-skillfish-governor-smu \
    etc/dinit.d/boot.d/cyan-skillfish-governor-smu \
    usr/local/libexec/dinx-cyan-skillfish-governor \
    usr/libexec/bc250-control-center/bc250-package-maintenance \
    usr/share/bc250-control-center/VERSION \
    usr/share/applications/io.github.movacx.bc250-control-center.desktop \
    usr/share/metainfo/io.github.movacx.bc250-control-center.metainfo.xml \
    usr/share/polkit-1/actions/io.github.movacx.bc250-control-center.policy \
    usr/share/icons/hicolor/256x256/apps/bc250-control-center.png \
    usr/share/pixmaps/bc250-control-center.png \
    usr/share/licenses/bc250-control-center/LICENSE; do
    if grep -Fq "/$bc250_path" <<<"$image_manifest"; then
      fail "BC-250-specific payload is present in the generic ISO: $bc250_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(bc250-control-center|cyan-skillfish-governor-smu(-dinit)?)-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'BC-250 package metadata is present in the generic ISO'
  fi
  for gaming_path in \
    usr/bin/gamescope \
    usr/bin/gamemoderun \
    usr/bin/mangohud \
    usr/bin/steam \
    usr/share/applications/steam.desktop; do
    if grep -Fq "/$gaming_path" <<<"$image_manifest"; then
      fail "optional gaming payload is present in the generic ISO: $gaming_path"
    fi
  done
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(gamescope|gamemode|mangohud|steam(-devices)?|lib32-(gamemode|mesa|vulkan-radeon|vulkan-mesa-layers))-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'optional gaming package metadata is present in the generic ISO'
  fi
  terminal_binary_matches=$(grep -E '/squashfs-root/(usr/bin|usr/local/bin)/(ptyxis|foot|ghostty|kitty|alacritty|konsole|xterm|xfce4-terminal|gnome-terminal|wezterm|tilix)([[:space:]]|$)' <<<"$image_manifest" || true)
  if [[ -n "$terminal_binary_matches" ]]; then
    printf '%s\n' "$terminal_binary_matches" >&2
    fail 'an alternative terminal emulator executable is present in the ISO'
  fi
  terminal_desktop_matches=$(grep -E '/squashfs-root/usr/share/applications/[^[:space:]]*(ptyxis|foot|ghostty|kitty|alacritty|konsole|xterm|xfce4-terminal|gnome-terminal|wezterm|tilix)[^[:space:]]*\.desktop([[:space:]]|$)' <<<"$image_manifest" || true)
  if [[ -n "$terminal_desktop_matches" ]]; then
    printf '%s\n' "$terminal_desktop_matches" >&2
    fail 'an alternative terminal emulator desktop launcher is present in the ISO'
  fi
  terminal_package_matches=$(grep -E '/var/lib/pacman/local/(ptyxis|foot|ghostty|kitty|alacritty|konsole|xterm|xfce4-terminal|gnome-terminal|wezterm|tilix)-[0-9][^/]*/' <<<"$image_manifest" || true)
  if [[ -n "$terminal_package_matches" ]]; then
    printf '%s\n' "$terminal_package_matches" >&2
    fail 'an alternative terminal emulator package is installed in the ISO'
  fi
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  if grep -Eq '/var/lib/pacman/local/(linux-headers|pahole)-[^/]*/' <<<"$image_manifest"; then
    fail 'build-only linux-headers or pahole package metadata is present in a final ISO filesystem'
  fi
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(clang-[0-9]|clang-libs-[0-9]|llvm-[0-9]|openshadinglanguage-[0-9])[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'builder-only compiler or disabled Cycles OSL package metadata is present in a final ISO filesystem'
  fi
  for compiler_path in usr/bin/clang usr/bin/clang++ usr/bin/clangd usr/bin/llvm-config usr/bin/oslc; do
    if iso_manifest_contains_path "$compiler_path" <<<"$image_manifest"; then
      fail "builder-only compiler or disabled Cycles OSL executable is present in the ISO: $compiler_path"
    fi
  done
done
terminal_desktops=$(grep -oE 'squashfs-root/usr/(local/)?share/applications/[^[:space:]]+\.desktop' <<<"$manifest" | sort -u || true)
while IFS= read -r desktop_path; do
  [[ -n "$desktop_path" ]] || continue
  desktop_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" "${desktop_path#squashfs-root/}")
  if grep -Eq '^Categories=.*TerminalEmulator(;|$)' <<<"$desktop_config" \
    && ! grep -Eq '^(Exec|TryExec)=(rediwm-terminal|/usr/local/bin/rediwm-terminal)([[:space:]]|$)' <<<"$desktop_config"; then
    fail "terminal-emulator desktop entry does not launch an approved terminal: ${desktop_path#squashfs-root/}"
  fi
done <<<"$terminal_desktops"
if grep -Fq '/var/lib/pacman/local/deetty-' <<<"$manifest"; then
  fail 'Deetty is disabled; its package metadata must not be present in the installed rootfs'
fi
grep -Fq '/var/lib/pacman/local/squashfs-tools-' <<<"$manifest" \
  || fail 'SquashFS runtime package metadata is missing from the ISO rootfs'
if grep -Eq '/var/lib/pacman/local/(deetty|qhostty|qterminal|ghostty|ptyxis|qtfm)-[^/]*/' <<<"$manifest"; then
  fail 'a retired terminal or file-manager package is present in the installed rootfs'
fi
dinit_tmpfiles=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/tmpfiles.d/dinx-dinit.conf)
grep -Fqx 'd /var/log/dinit 0755 root root -' <<<"$dinit_tmpfiles" \
  || fail 'ISO does not recreate the Dinit service log directory at boot'
grep -Fq 'usr/share/dinx/pacman-sync/dinx.db' <<<"$manifest" \
  || fail 'ISO rootfs is missing the seeded DINX sync database'
doctor=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/bin/dinx-doctor)
grep -Fq 'schema dinx-doctor/v1' <<<"$doctor" || fail 'DINX doctor schema is missing'
grep -Fq 'mode read-only' <<<"$doctor" || fail 'DINX doctor is not read-only'
if grep -Eq '(^|[[:space:]])(systemctl|sudo|pkexec|curl|wget)([[:space:]]|$)|pacman[[:space:]]+-S([[:space:]]|$)|dinitctl[[:space:]]+(start|stop|restart)([[:space:]]|$)' <<<"$doctor"; then
  fail 'DINX doctor contains a mutating, privileged or network command'
fi
gaming_launcher=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-gaming)
grep -Fq 'dinitui --gaming-enter' <<<"$gaming_launcher" || fail 'DINX gaming launcher does not enter the Gaming profile'
grep -Fq 'gamescope --backend drm --steam --fullscreen -- steam -tenfoot' <<<"$gaming_launcher" || fail 'DINX gaming launcher command is incorrect'
grep -Fq 'dinitui --gaming-leave' <<<"$gaming_launcher" || fail 'DINX gaming launcher does not restore the previous profile'
if grep -Eq 'systemctl|/bin/sh -c|dbus-daemon' <<<"$gaming_launcher"; then
  fail 'DINX gaming launcher contains a forbidden init or shell indirection'
fi
gaming_session=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/wayland-sessions/dinx-gaming.desktop)
grep -Fq 'Exec=dbus-run-session /usr/local/libexec/dinx-gaming' <<<"$gaming_session" || fail 'DINX gaming session command is incorrect'
grep -Fq 'Hidden=true' <<<"$gaming_session" || fail 'DINX gaming session is not hidden'
grep -Fq 'NoDisplay=true' <<<"$gaming_session" || fail 'DINX gaming session remains selectable'
rediwm_session_entry=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/wayland-sessions/dinx-rediwm.desktop)
grep -Fq 'Name=RediWM (DINX)' <<<"$rediwm_session_entry" || fail 'DINX RediWM session name is incorrect'
grep -Fq 'Exec=/usr/local/libexec/dinx-session-bus /usr/local/libexec/dinx-rediwm-session' <<<"$rediwm_session_entry" || fail 'DINX RediWM session command is incorrect'
grep -Fq 'TryExec=/usr/local/libexec/dinx-rediwm-session' <<<"$rediwm_session_entry" || fail 'DINX RediWM session TryExec is missing'
grep -Fq 'DesktopNames=rediwm' <<<"$rediwm_session_entry" || fail 'DINX RediWM session does not advertise its desktop name'
rediwm_session=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-rediwm-session)
grep -Fq 'wallpaper = "wallp1.jpg"' <<<"$rediwm_session" \
  || fail 'live and installed RediWM sessions do not select the DINX wallpaper'
graphics_helper=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-graphics-profile)
graphics_environment=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-graphics-environment.sh)
grep -Fq 'export WLR_RENDERER=gles2' <<<"$graphics_environment" || fail 'DINX GLES2 renderer policy is missing'
grep -Fq 'export WLR_RENDERER=pixman' <<<"$graphics_environment" || fail 'DINX CPU compatibility renderer policy is missing'
grep -Fq 'unset GSK_RENDERER' <<<"$graphics_environment" || fail 'DINX virtual graphics profiles do not leave GTK4 renderer selection automatic'
for graphics_module in virtio-gpu vmwgfx; do
  grep -Eq "/usr/lib/modules/[^[:space:]]*/kernel/drivers/gpu/drm/.*/${graphics_module}\\.ko(\\.(zst|xz|gz))?([[:space:]]|$)" <<<"$manifest" \
    || fail "ISO kernel DRM module is missing for VM compatibility: $graphics_module"
done
for hardware_module in i915 snd-hda-intel dwmac-motorcomm motorcomm radeon; do
  grep -Eq "/usr/lib/modules/[^[:space:]]*/kernel/.*/${hardware_module}\\.ko(\\.(zst|xz|gz))?([[:space:]]|$)" <<<"$manifest" \
    || fail "ISO kernel module missing for M2 Air or HP dm1 hardware: $hardware_module"
done
iso_manifest_contains_path usr/lib/dri/iHD_drv_video.so <<<"$manifest" || fail 'Intel VA-API driver is missing'
theme_sync=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-sync-session-theme)
grep -Fq 'gtk_theme=adw-gtk3-dark' <<<"$theme_sync" || fail 'stock dark GTK theme default is missing'
grep -Fq 'set_ini_default' <<<"$theme_sync" || fail 'existing user toolkit settings are not preserved'
grep -Fq 'gtk-application-prefer-dark-theme' <<<"$theme_sync" || fail 'GTK dark preference is not seeded'
grep -Fq 'custom_palette' <<<"$theme_sync" || fail 'Qt6ct DINX palette default is not seeded'
if grep -Eq 'appearance\.json|DINX_THEME_VARIANT|Orchis|Skeuos|Fluent|Jasper' <<<"$theme_sync"; then
  fail 'theme synchronizer still selects optional GTK families or variants'
fi
first_run=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-desktop-first-run)
grep -Fq 'desktop-first-run-complete' <<<"$first_run" || fail 'DINX first-run marker is missing'
if grep -Eiq 'systemd|systemctl|uwsm|loginctl' <<<"$rediwm_session$theme_sync$first_run"; then
  fail 'DINX RediWM session contains a forbidden systemd or uwsm integration'
fi


session_entries=$(grep -oE '/usr/share/(wayland-sessions|xsessions)/[^[:space:]]+\.desktop' <<<"$manifest" | sort -u || true)
while IFS= read -r session_path; do
  [[ -n "$session_path" ]] || continue
  case "$session_path" in
    /usr/share/wayland-sessions/dinx-rediwm.desktop)
      session_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" "${session_path#/}")
      grep -Fq 'Exec=/usr/local/libexec/dinx-session-bus /usr/local/libexec/dinx-rediwm-session' <<<"$session_config" \
        || fail "RediWM session command is incorrect: $session_path"
      ;;
    /usr/share/wayland-sessions/dinx-gaming.desktop) ;;
    *) fail "unsupported user session remains: $session_path" ;;
  esac
done <<<"$session_entries"


grub_theme=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/grub/themes/artix/theme.txt)
grep -Fq 'DINX GRUB theme override.' <<<"$grub_theme" || fail 'DINX GRUB theme override is missing'
if grep -Eq '^[[:space:]]*(menu_pixmap_style|selected_item_pixmap_style)[[:space:]]*=' <<<"$grub_theme"; then
  fail 'DINX GRUB theme still enables opaque menu textures'
fi
grep -Fq 'desktop-color: "#0b0d12"' <<<"$grub_theme" || fail 'DINX GRUB background color is missing'
grep -Fq 'selected_item_color = "#8fb8ff"' <<<"$grub_theme" || fail 'DINX GRUB accent color is missing'
grep -Fq 'file = "logo.png"' <<<"$grub_theme" || fail 'GRUB theme does not display its DINX logo'
grub_defaults=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/default/grub.d/10-dinx-branding.cfg)
grep -Fq 'GRUB_DISTRIBUTOR="DINX"' <<<"$grub_defaults" || fail 'GRUB menu distributor is not DINX'
grep -Fq 'GRUB_THEME="/usr/share/grub/themes/artix/theme.txt"' <<<"$grub_defaults" || fail 'GRUB does not activate the DINX theme'
if grep -Eiq 'artix' <<<"$grub_theme"; then
  fail 'DINX GRUB theme retains Artix branding'
fi
live_grub_defaults=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/default/grub)
grep -Fq 'GRUB_DISTRIBUTOR="DINX"' <<<"$live_grub_defaults" \
  || fail 'live ISO GRUB distributor is not DINX'
grep -Fq 'GRUB_THEME="/usr/share/grub/themes/artix/theme.txt"' <<<"$live_grub_defaults" \
  || fail 'live ISO GRUB does not select the DINX theme'
live_grub_theme=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/grub/themes/artix/theme.txt)
grep -Fq 'DINX GRUB theme override.' <<<"$live_grub_theme" \
  || fail 'live ISO GRUB theme override is missing'
if grep -Eiq 'artix' <<<"$live_grub_theme"; then
  fail 'live ISO GRUB theme retains Artix branding'
fi

xorriso -osirrox on \
  -indev "$iso_path" \
  -extract /boot/grub/themes/artix/theme.txt "$tmp_dir/iso-grub-theme.txt" \
  -extract /boot/grub/themes/artix/logo.png "$tmp_dir/iso-grub-logo.png" \
  -extract /boot/grub/grub.cfg "$tmp_dir/iso-grub.cfg" \
  -extract /boot/grub/kernels.cfg "$tmp_dir/iso-grub-kernels.cfg" \
  -extract /boot/grub/variable.cfg "$tmp_dir/iso-grub-variable.cfg" \
  >/dev/null
[[ -s "$tmp_dir/iso-grub-theme.txt" && -s "$tmp_dir/iso-grub-logo.png" ]] \
  || fail 'built ISO omits its DINX GRUB theme or boot mark'
[[ -s "$tmp_dir/iso-grub.cfg" && -s "$tmp_dir/iso-grub-kernels.cfg" && -s "$tmp_dir/iso-grub-variable.cfg" ]] \
  || fail 'built ISO omits the DINX live/firmware GRUB boot menu'
grep -Fq 'set default=0' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB does not select the live boot option by default'
grep -Fq 'set timeout=6' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB timeout is not six seconds'
grep -Fq 'set timeout_style=menu' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB does not display its timed boot menu'
grep -Fq 'source /boot/grub/kernels.cfg' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB does not load its live boot choices'
grep -Fq 'set kopts="quiet splash"' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO boot menu does not enable Plymouth and silent boot'
grep -Eq 'label=DINX_[0-9]{6}([[:space:]]|$)' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX ISO GRUB kernel parameters do not use the DINX volume label'
if grep -Eq 'label=ARTIX_[0-9]{6}([[:space:]]|$)' "$tmp_dir/iso-grub-kernels.cfg"; then
  fail 'DINX ISO GRUB kernel parameters retain the stale Artix volume label'
fi
[[ $(grep -Fc 'menuentry ' "$tmp_dir/iso-grub-kernels.cfg") -eq 5 ]] \
  || fail 'DINX ISO GRUB does not contain exactly the default, compatibility, software-GL, safe-graphics and verbose live boot choices'
grep -Fq 'menuentry "Start DINX Linux"' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX default live boot choice is missing'
grep -Fq 'menuentry "Start DINX Linux (compatibility)"' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX compatibility live boot choice is missing'
grep -Fq 'menuentry "Start DINX Linux (software GL)"' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX software-GL live boot choice is missing'
grep -Fq 'menuentry "Start DINX Linux (safe graphics)"' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX safe-graphics live boot choice is missing'
grep -Fq 'menuentry "Start DINX Linux (verbose boot)"' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX verbose live boot choice is missing'
grep -Fqx '        linux /boot/vmlinuz-$2' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX default live boot choice does not boot the stock kernel parameters'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX compatibility live boot choice does not pass the legacy interrupt parameters'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll dinx.software-gl=1' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX software-GL live boot choice does not pass the software-GL kernel parameter'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll nomodeset plymouth.enable=0' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX safe-graphics live boot choice does not disable the GPU modeset and splash'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll ignore_loglevel loglevel=8 plymouth.enable=0 vt.default_utf8=0' "$tmp_dir/iso-grub-kernels.cfg" \
  || fail 'DINX verbose live boot choice does not expose the full kernel console'
[[ $(grep -Fc 'menuentry ' "$tmp_dir/iso-grub.cfg") -eq 1 ]] \
  || fail 'DINX ISO GRUB does not contain exactly one firmware choice'
grep -Fq 'if [ "$grub_platform" = "efi" ]; then' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB firmware choice is not limited to UEFI'
grep -Fq 'menuentry "Boot to the Firmware/BIOS"' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB firmware choice is missing'
grep -Fq 'fwsetup' "$tmp_dir/iso-grub.cfg" \
  || fail 'DINX ISO GRUB firmware choice does not invoke fwsetup'
grep -Fq 'DINX GRUB theme override.' "$tmp_dir/iso-grub-theme.txt" \
  || fail 'built ISO GRUB theme is not DINX-branded'
if grep -Eiq 'artix' "$tmp_dir/iso-grub-theme.txt"; then
  fail 'built ISO GRUB theme retains Artix branding'
fi
unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/grub/themes/artix/theme.txt \
  > "$tmp_dir/livefs-grub-theme.txt"
cmp -s "$tmp_dir/livefs-grub-theme.txt" "$tmp_dir/iso-grub-theme.txt" \
  || fail 'ISO boot GRUB theme differs from the DINX livefs theme'


unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/grub/themes/artix/logo.png \
  > "$tmp_dir/rootfs-grub-logo.png"
unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/grub/themes/artix/logo.png \
  > "$tmp_dir/livefs-grub-logo.png"
cmp -s "$tmp_dir/rootfs-grub-logo.png" "$tmp_dir/livefs-grub-logo.png" \
  || fail 'livefs GRUB logo differs from the installed DINX boot mark'
cmp -s "$tmp_dir/rootfs-grub-logo.png" "$tmp_dir/iso-grub-logo.png" \
  || fail 'ISO boot GRUB logo differs from the DINX boot mark'
plymouthd_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/plymouth/plymouthd.conf)
grep -Fqx 'Theme=dinx' <<<"$plymouthd_config" || fail 'Plymouth does not select the DINX splash theme'
plymouth_theme=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/plymouth/themes/dinx/dinx.plymouth)
grep -Fqx 'ModuleName=script' <<<"$plymouth_theme" || fail 'DINX Plymouth theme does not use the script plugin'
grep -Fqx 'ScriptFile=/usr/share/plymouth/themes/dinx/dinx.script' <<<"$plymouth_theme" \
  || fail 'DINX Plymouth theme script path is incorrect'
plymouth_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/dinit.d/dinx-plymouth-quit)
grep -Fqx 'command = /usr/local/libexec/dinx-plymouth-quit' <<<"$plymouth_service" \
  || fail 'Dinit Plymouth handoff service command is incorrect'
grep -Fqx 'after = rediwm-dm' <<<"$plymouth_service" \
  || fail 'Dinit Plymouth handoff does not wait for rediwm-dm'
plymouth_quit=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-plymouth-quit)
grep -Fq '/usr/bin/plymouth --ping' <<<"$plymouth_quit" || fail 'Dinit Plymouth handoff does not check the daemon'
grep -Fq 'exec /usr/bin/plymouth quit' <<<"$plymouth_quit" || fail 'Dinit Plymouth handoff does not quit the splash'
unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/plymouth/themes/dinx/logo.png \
  > "$tmp_dir/rootfs-plymouth-logo.png"
cmp -s "$tmp_dir/rootfs-grub-logo.png" "$tmp_dir/rootfs-plymouth-logo.png" \
  || fail 'DINX Plymouth logo differs from the canonical GRUB boot mark'
vconsole_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/vconsole.conf)
grep -Fqx 'FONT=ter-124n' <<<"$vconsole_config" || fail 'rootfs console font is not configured to Terminus 12x24'
grep -Fq 'squashfs-root/usr/share/kbd/consolefonts/ter-124n.psf.gz' <<<"$manifest" \
  || fail 'rootfs omits the configured Terminus console font'
for gpu_firmware_dir in i915 xe; do
  grep -Eq "squashfs-root/usr/lib/firmware/${gpu_firmware_dir}/[^[:space:]]" <<<"$manifest" \
    || fail "rootfs omits Intel GPU firmware files: $gpu_firmware_dir"
done
# The Radeon HD 6310 (PCI 1002:9802) is PALM: its command processor uses
# PALM ME/PFP and SUMO RLC; its H.264 decoder uses SUMO UVD firmware.
for radeon_firmware in PALM_me PALM_pfp SUMO_rlc SUMO_uvd SUMO2_me SUMO2_pfp; do
  grep -Eq "squashfs-root/usr/lib/firmware/radeon/${radeon_firmware}\.bin(\.(zst|xz|gz))?([[:space:]]|$)" <<<"$manifest" \
    || fail "rootfs omits legacy Radeon firmware: $radeon_firmware"
done

# Wi-Fi firmware must ship in the live rootfs: without it the kernel loads
# the wireless driver but firmware requests fail and no interface appears
# (observed on the Intel N4000 mini PC: audio/GPU fine, Wi-Fi absent).
# ath10k (Qualcomm) and mediatek firmware are intentionally not shipped:
# no target machine (dm1, M2 Air, BC-250) uses them, and the ISO size
# budget does not allow every firmware family.
for wifi_firmware_dir in intel/iwlwifi brcm rtw88; do
  grep -Eq "squashfs-root/usr/lib/firmware/${wifi_firmware_dir}/[^[:space:]]" <<<"$manifest" \
    || fail "rootfs omits Wi-Fi firmware files: $wifi_firmware_dir"
done
# TP-Link Archer T2U Nano (USB 2357:011e, Realtek RTL8811AU) binds to the
# mainline rtw88_8821au module and needs rtw8821a firmware: pin both files
# so an Artix kernel/firmware update cannot silently drop the adapter.
grep -Eq 'kernel/drivers/net/wireless/realtek/rtw88/rtw88_8821au\.ko' <<<"$manifest" \
  || fail 'rootfs omits the rtw88_8821au module (TP-Link Archer T2U Nano 2357:011e)'
grep -Fq 'usr/lib/firmware/rtw88/rtw8821a_fw.bin' <<<"$manifest" \
  || fail 'rootfs omits rtw8821a firmware (TP-Link Archer T2U Nano 2357:011e)'
grep -Fq 'squashfs-root/usr/share/vulkan/icd.d/intel_icd.json' <<<"$manifest" \
  || fail 'rootfs omits the Intel Vulkan ICD (vulkan-intel)'


root_dm_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/rediwm/dm.conf)
grep -Fqx 'vt = 7' <<<"$root_dm_config" \
  || fail 'installed rediwm-dm does not use the dedicated VT, separate from tty1 getty'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' <<<"$root_dm_config" \
  || fail 'installed rediwm-dm does not launch the RediWM greeter'
grep -Fqx 'greeter_user = rediwm-greeter' <<<"$root_dm_config" \
  || fail 'installed rediwm-dm does not use the greeter account'
if grep -Fq 'autologin_user' <<<"$root_dm_config"; then
  fail 'installed rediwm-dm unexpectedly enables live autologin'
fi
if grep -Eiq 'systemd|systemctl' <<<"$root_dm_config"; then
  fail 'installed rediwm-dm config contains a systemd integration'
fi
root_dm_greeter_pam=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/pam.d/rediwm-greeter)
grep -Fq 'pam_permit.so' <<<"$root_dm_greeter_pam" \
  || fail 'installed greeter PAM does not admit the greeter account subject to pam_succeed_if'
grep -Fq 'user = rediwm-greeter' <<<"$root_dm_greeter_pam" \
  || fail 'installed greeter PAM does not pin the greeter user'

if profile_has_package mydia; then
  grep -Fq 'mydia.desktop' <<<"$manifest" || fail 'Mydia desktop entry is not in the ISO payload'
fi
if profile_has_package rufin; then
  grep -Fq 'app.rufin.rufin.desktop' <<<"$manifest" || fail 'Rufin desktop entry is not in the ISO payload'
fi

flatpak_roster=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/dinx/flatpak-apps.json)
grep -Fq '"apps": []' <<<"$flatpak_roster" \
  || fail 'Flatpak roster still contains preinstalled applications'
grep -Fq 'octopi.desktop' <<<"$manifest" || fail 'Octopi desktop entry is not in the ISO payload'
grep -Fq 'atlas-pm.desktop' <<<"$manifest" || fail 'Atlas desktop entry is not in the ISO payload'
grep -Fq 'squashfs-root/usr/bin/atlas' <<<"$manifest" || fail 'Atlas wheel entry point is not in the ISO payload'
grep -Fq 'squashfs-root/usr/local/bin/atlas-pm' <<<"$manifest" || fail 'Atlas locale wrapper is not in the ISO payload'
for component in view appimage arch flatpak snap web debian; do
  for locale in pt_br pt_pt es; do
    if [[ "$component" == view ]]; then
      catalog="/atlas/view/resources/locale/$locale"
    else
      catalog="/atlas/gems/$component/resources/locale/$locale"
    fi
    grep -Fq "$catalog" <<<"$manifest" \
      || fail "Atlas $component/$locale translation is missing from the ISO payload"
  done
done
atlas_desktop=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/applications/atlas-pm.desktop)
grep -Fqx 'Exec=/usr/local/bin/atlas-pm' <<<"$atlas_desktop" || fail 'Atlas desktop entry bypasses its locale wrapper'
! grep -Fq 'squashfs-root/usr/bin/deskvncviewer' <<<"$manifest" || fail 'DeskVNCViewer binary must not be present in the ISO payload'
! grep -Fq 'DeskVNCViewer.desktop' <<<"$manifest" || fail 'DeskVNCViewer desktop entry must not be present in the ISO payload'
grep -Fq 'squashfs-root/usr/bin/tinycorder' <<<"$manifest" || fail 'Tinycorder binary is not in the ISO payload'
grep -Fq 'squashfs-root/usr/share/applications/io.github._25Dark25.Tinycorder.desktop' <<<"$manifest" \
  || fail 'Tinycorder desktop entry is not in the ISO payload'
gtk3_settings=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/skel/.config/gtk-3.0/settings.ini)
gtk4_settings=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/skel/.config/gtk-4.0/settings.ini)

theme_json=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/dinx/theme/DINX.json)
grep -Fq '"mSurface": "#0b0d12"' <<<"$theme_json" || fail 'DINX surface palette is missing'
grep -Fq '"mPrimary": "#8fb8ff"' <<<"$theme_json" || fail 'DINX primary palette is missing'
grep -Fq 'gtk-theme-name=adw-gtk3-dark' <<<"$gtk3_settings" || fail 'GTK3 default theme is not stock adw-gtk3-dark'
grep -Fq 'gtk-font-name=Noto Sans 10' <<<"$gtk3_settings" || fail 'GTK3 Noto Sans font contract is missing'
grep -Fq 'gtk-icon-theme-name=MoreWaita' <<<"$gtk3_settings" || fail 'GTK3 default icon theme is not MoreWaita'
! grep -Fq 'gtk-icon-theme-name=Breeze' <<<"$gtk3_settings" || fail 'GTK3 still selects the Breeze icon theme'
grep -Fq 'gtk-theme-name=adw-gtk3-dark' <<<"$gtk4_settings" || fail 'GTK4 default theme is not stock adw-gtk3-dark'
grep -Fq 'gtk-font-name=Noto Sans 10' <<<"$gtk4_settings" || fail 'GTK4 Noto Sans font contract is missing'
grep -Fq 'gtk-icon-theme-name=MoreWaita' <<<"$gtk4_settings" || fail 'GTK4 default icon theme is not MoreWaita'
! grep -Fq 'gtk-icon-theme-name=Breeze' <<<"$gtk4_settings" || fail 'GTK4 still selects the Breeze icon theme'
if printf '%s\n' "$manifest" | grep -Fq 'p2p-kiwi'; then
  fail 'disabled p2p-kiwi package is present in the ISO payload'
fi
calamares_stylesheet=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/branding/dinx/stylesheet.qss)
grep -Fq 'font-family: Noto Sans;' <<<"$calamares_stylesheet" || fail 'Calamares font family is missing'
grep -Fq 'font-size: 10pt;' <<<"$calamares_stylesheet" || fail 'Calamares font size is missing'
grep -Fq 'border-radius: 0' <<<"$calamares_stylesheet" || fail 'Calamares geometry contract is missing'
# The partition-choice radio indicators are intentionally round; all other
# Calamares controls keep square corners.
if ! awk '
  /^[[:space:]]*QRadioButton::indicator:unchecked,[[:space:]]*$/ { radio_selector = 1; next }
  radio_selector && /^[[:space:]]*QRadioButton::indicator:checked[[:space:]]*\{/ {
    radio_block = 1
    radio_selector = 0
    next
  }
  radio_block && /^[[:space:]]*\}/ { radio_block = 0; next }
  /border-radius:[[:space:]]*[1-9]/ {
    if (!radio_block || $0 !~ /^[[:space:]]*border-radius:[[:space:]]*11px;[[:space:]]*$/) exit 1
  }
  /#(31415d|151923|2859a8)/ { exit 1 }
' <<<"$calamares_stylesheet"; then
  fail 'Calamares contains an out-of-contract geometry or color'
fi
qt6ct_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/skel/.config/qt6ct/qt6ct.conf)
grep -Fq 'color_scheme_path=~/.config/qt6ct/colors/DINX.conf' <<<"$qt6ct_config" || fail 'Qt6ct DINX color path is missing'
grep -Fq 'icon_theme=MoreWaita' <<<"$qt6ct_config" || fail 'Qt6ct default icon theme is not MoreWaita'
! grep -Fq 'icon_theme=Breeze' <<<"$qt6ct_config" || fail 'Qt6ct still selects the Breeze icon theme'
grep -Fq 'general="Noto Sans,10' <<<"$qt6ct_config" || fail 'Qt6ct Noto Sans font contract is missing'
qt6ct_palette=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/skel/.config/qt6ct/colors/DINX.conf)
grep -Fq 'active_colors=#ffd7dde8, #ff11151d' <<<"$qt6ct_palette" || fail 'Qt6ct DINX palette has an incorrect QPalette role order'

gtk3_system_settings=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/xdg/gtk-3.0/settings.ini)
grep -Fq 'gtk-theme-name=adw-gtk3-dark' <<<"$gtk3_system_settings" || fail 'System GTK3 theme default is not stock adw-gtk3-dark'
grep -Fq 'gtk-icon-theme-name=MoreWaita' <<<"$gtk3_system_settings" || fail 'System GTK3 icon default is not MoreWaita'
! grep -Fq 'gtk-icon-theme-name=Breeze' <<<"$gtk3_system_settings" || fail 'System GTK3 still selects the Breeze icon theme'
grep -Fq 'gtk-application-prefer-dark-theme=1' <<<"$gtk3_system_settings" || fail 'System GTK3 dark preference is missing'
gtk4_system_settings=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/xdg/gtk-4.0/settings.ini)
grep -Fq 'gtk-theme-name=adw-gtk3-dark' <<<"$gtk4_system_settings" || fail 'System GTK4 theme default is not stock adw-gtk3-dark'
grep -Fq 'gtk-application-prefer-dark-theme=1' <<<"$gtk4_system_settings" || fail 'System GTK4 dark preference is missing'
grep -Fq 'gtk-icon-theme-name=MoreWaita' <<<"$gtk4_system_settings" || fail 'GTK4 system icon default is not MoreWaita'
! grep -Fq 'gtk-icon-theme-name=Breeze' <<<"$gtk4_system_settings" || fail 'GTK4 system still selects the Breeze icon theme'
for boot_link_manifest in "$manifest" "$livefs_manifest"; do
  grep -Fq 'squashfs-root/etc/dinit.d/boot.d/dinx-firewall -> ../dinx-firewall' <<<"$boot_link_manifest" \
    || fail 'DINX nftables firewall service is not enabled for both installed rootfs and livefs'
  grep -Fq 'squashfs-root/etc/dinit.d/boot.d/dinx-zram -> ../dinx-zram' <<<"$boot_link_manifest" \
    || fail 'DINX zram swap service is not enabled for both installed rootfs and livefs'
  if grep -Fq 'squashfs-root/etc/dinit.d/boot.d/firewalld' <<<"$boot_link_manifest"; then
    fail 'Firewalld daemon must not be boot-enabled; the nftables service covers idle periods'
  fi
  if grep -Fq 'squashfs-root/etc/dinit.d/boot.d/bluetoothd' <<<"$boot_link_manifest"; then
    fail 'bluetoothd must not be boot-enabled; D-Bus activation starts it on demand'
  fi
done
for firewall_package in firewalld firewall-config dinx-boot-services; do
  grep -Eq "/var/lib/pacman/local/${firewall_package}-[^/]*/" <<<"$manifest" \
    || fail "Firewall package is missing from installed rootfs: $firewall_package"
done
for required_package in rediwm librewolf; do
  grep -Eq "/var/lib/pacman/local/${required_package}-[^/]*/" <<<"$manifest" \
    || fail "required package metadata is missing from installed rootfs: $required_package"
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  for retired_path in \
    usr/bin/portmaster \
    usr/lib/portmaster/portmaster \
    usr/lib/portmaster/portmaster-core \
    usr/lib/portmaster/portmaster.zip \
    usr/lib/portmaster/assets.zip \
    usr/local/libexec/dinx-portmaster-core-service \
    etc/dinit.d/portmaster \
    etc/dinit.d/boot.d/portmaster \
    usr/share/applications/portmaster.desktop \
    usr/share/licenses/portmaster/LICENSE \
    usr/bin/ufw \
    usr/bin/gufw \
    usr/bin/gufw-pkexec \
    etc/ufw/ufw.conf \
    etc/dinit.d/ufw \
    usr/share/applications/gufw.desktop \
    usr/local/share/applications/gufw.desktop \
    usr/local/libexec/dinx-gufw \
    usr/bin/opensnitchd \
    usr/bin/opensnitch-ui \
    etc/opensnitchd/default-config.json \
    usr/share/applications/opensnitch_ui.desktop \
    etc/dinit.d/opensnitchd \
    etc/dinit.d/boot.d/opensnitchd \
    etc/xdg/autostart/opensnitch-ui.desktop \
    usr/share/icons/hicolor/scalable/apps/opensnitch-ui.svg; do
    if grep -Fq "$retired_path" <<<"$image_manifest"; then
      fail "retired firewall payload remains in the ISO: $retired_path"
    fi
  done
  # Artix iproute2 requires libxtables; iptables may provide it transitively.
  for retired_package in portmaster; do
    if iso_manifest_contains_package "$retired_package" <<<"$image_manifest"; then
      fail "retired package remains in a final ISO filesystem: $retired_package"
    fi
  done
  for retired_package_metadata in floorp onlyoffice impasto zrythm topgrade mission-center shelly; do
    if grep -Eq "/var/lib/pacman/local/${retired_package_metadata}-[^/]*/" <<<"$image_manifest"; then
      fail "retired desktop package metadata remains in a final ISO filesystem: $retired_package_metadata"
    fi
  done
done

if grep -Eq 'GTK_THEME=' <<<"$rediwm_session"; then
  fail 'RediWM session forces a fixed GTK theme instead of honoring user selections'
fi
grep -Fq 'export QT_QPA_PLATFORMTHEME=qt6ct' <<<"$rediwm_session" || fail 'Live GUI session does not force Qt6ct'
grep -Fq 'qt6ct/qt6ct.conf' <<<"$rediwm_session" || fail 'Live and installed sessions do not seed Qt6ct for existing users'
grep -Fq 'qt6ct/colors/DINX.conf' <<<"$rediwm_session" || fail 'Live and installed sessions do not seed the DINX Qt palette'
first_run_helper=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-desktop-first-run)
grep -Fq '/usr/bin/dinx-first-run' <<<"$first_run_helper" \
  || fail 'installed first-run helper does not launch the GTK4 wizard'
shell_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/profile.d/dinx.sh)
grep -Fq 'export TERMINAL="${TERMINAL:-rediwm-terminal}"' <<<"$shell_config" || fail 'DINX shell does not default to RediTerm'
grep -Fq 'EDITOR=' <<<"$shell_config" || fail 'DINX shell editor default is missing'
grep -Fq 'QT_QPA_PLATFORMTHEME=' <<<"$shell_config" || fail 'Qt6ct session integration is missing'
grep -Fq 'DINX_COLOR_SCHEME=' <<<"$shell_config" || fail 'DINX color scheme session integration is missing'
grep -Fq 'export SHELL=/bin/fish' <<<"$shell_config" || fail 'DINX POSIX shell default is not Fish'
fish_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/fish/config.fish)
grep -Fq 'set -gx SHELL /bin/fish' <<<"$fish_config" || fail 'DINX Fish shell default is missing'
grep -Fq 'set -gx TERMINAL rediwm-terminal' <<<"$fish_config" || fail 'DINX Fish does not default to RediTerm'
useradd_defaults=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/default/useradd)
grep -Fq 'SHELL=/bin/fish' <<<"$useradd_defaults" || fail 'new-user shell default is not Fish'
users_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/modules/users.conf)
grep -Fq 'shell: /bin/fish' <<<"$users_config" || fail 'Calamares user shell is not Fish'
grep -Fq '    - render' <<<"$users_config" || fail 'Calamares users are missing DRM render-node access'
mimeapps_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/xdg/mimeapps.list)
grep -Fq 'inode/directory=rediwm-files.desktop;' <<<"$mimeapps_config" || fail 'RediWM Files is not the default directory handler'
grep -Fq 'text/html=librewolf.desktop;' <<<"$mimeapps_config" || fail 'LibreWolf is not the default HTML handler'
grep -Fq 'application/xhtml+xml=librewolf.desktop;' <<<"$mimeapps_config" || fail 'LibreWolf is not the default XHTML handler'
grep -Fq 'x-scheme-handler/http=librewolf.desktop;' <<<"$mimeapps_config" || fail 'LibreWolf is not the default HTTP handler'
grep -Fq 'x-scheme-handler/https=librewolf.desktop;' <<<"$mimeapps_config" || fail 'LibreWolf is not the default HTTPS handler'
grep -Fq 'application/pdf=librewolf.desktop;' <<<"$mimeapps_config" || fail 'LibreWolf is not the default PDF handler'
if grep -Fq 'application/epub+zip=' <<<"$mimeapps_config"; then
  fail 'orphan EPUB handler remains after Zathura removal'
fi
if profile_has_package mydia; then
  for video_mime in video/mp4 video/mpeg video/webm video/x-matroska; do
    grep -Fq "$video_mime=mydia.desktop;" <<<"$mimeapps_config" \
      || fail "Mydia is not the default video handler for $video_mime"
  done
fi
if profile_has_package rufin; then
  for audio_mime in audio/mpeg audio/x-mpeg audio/x-mp3 audio/ogg audio/x-vorbis audio/x-vorbis+ogg audio/x-opus+ogg audio/flac audio/x-flac audio/wav audio/x-wav; do
    grep -Fq "$audio_mime=app.rufin.rufin.desktop;" <<<"$mimeapps_config" \
      || fail "Rufin is not the default audio handler for $audio_mime"
  done
fi
if grep -Fq 'org.dinx.Dintor.desktop' <<<"$mimeapps_config"; then
  fail 'retired Dintor text handler remains in the ISO'
fi
if grep -Fq 'strawberry' <<<"$mimeapps_config"; then
  fail 'retired Strawberry handlers remain in the ISO'
fi
for archive_mime in application/zip application/x-7z-compressed application/vnd.rar application/x-rar application/x-tar application/gzip application/x-gzip application/x-bzip2 application/x-xz application/zstd; do
  grep -Fq "$archive_mime=org.sevenzipl.SevenZipL.desktop;" <<<"$mimeapps_config" \
    || fail "7-Zip GUI is not the default archive handler for $archive_mime"
done

# Artix desktop packages may ship inert compatibility unit files; reject the init/runtime itself.
# Empty compatibility directories are inert; reject files and symlinks under these paths.

# Reject disabled alternate terminal/editor payloads; RediTerm owns the terminal role.
for forbidden_path in \
  etc/systemd \
  usr/lib/systemd \
  usr/lib/systemd/systemd \
  usr/lib/systemd/user/bc250-control-centerd.service \
  usr/lib/systemd/system/cyan-skillfish-governor-smu.service.d/91-bc250-control-center-overlay-preflight.conf \
  etc/uwsm \
  usr/share/uwsm \
  usr/bin/uwsm \
  usr/bin/systemd \
  usr/bin/systemctl \
  usr/bin/regreet \
  usr/bin/labwc \
  usr/bin/noctalia \
  usr/local/libexec/dinx-labwc \
  etc/xdg/labwc \
  etc/xdg/labwc-greeter \
  usr/bin/noctty \
  usr/bin/nocted \
  usr/share/applications/com.noctty.NOCTTY.desktop \
  usr/share/applications/com.noctty.NoctEd.desktop \
  usr/share/icons/hicolor/scalable/apps/com.noctty.NOCTTY.svg \
  usr/share/icons/hicolor/scalable/apps/com.noctty.NoctEd.svg \
  usr/share/kio/servicemenus/nocttyhere.desktop \
  usr/share/nocted \
  usr/share/licenses/noctty \
  usr/share/deetty/noctalia \
  usr/share/noctty/noctalia \
  usr/bin/xfce4-session \
  usr/bin/xfdesktop \
  usr/bin/xfwm4 \
  usr/bin/xfce4-panel \
  usr/bin/lxqt-session \
  usr/bin/lxqt-panel \
  usr/bin/lxqt-runner \
  usr/bin/thunar \
  usr/bin/partitionmanager \
  usr/share/applications/thunar.desktop \
  usr/share/applications/org.kde.partitionmanager.desktop \
  usr/lib/tumbler; do
  if forbidden_matches=$(grep -E "/${forbidden_path}(/| ->|$)" <<<"$manifest" | grep -v '^d' | grep -vE 'usr/bin/systemd-(sysusers|tmpfiles) ->'); then
    printf '%s\n' "$forbidden_matches" >&2
    fail "forbidden desktop/runtime payload is present: $forbidden_path"
  fi
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(nemo|ashyterm|python-asyncssh|gvfs(-[^/]+)?|partitionmanager|thunar|thunar-archive-plugin|thunar-volman|tumbler)-[0-9][^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'removed file-manager, terminal, exclusive dependency or volume-mounter package metadata is present'
  fi
  for retired_path in \
    usr/bin/nemo \
    usr/bin/ashyterm \
    usr/share/applications/nemo.desktop \
    usr/local/share/applications/nemo.desktop \
    usr/share/applications/org.communitybig.ashyterm.desktop \
    usr/local/share/applications/org.communitybig.ashyterm.desktop \
    usr/bin/rediwm-calculator \
    usr/local/bin/rediwm-calculator \
    usr/share/applications/rediwm-calculator.desktop \
    usr/local/share/applications/rediwm-calculator.desktop \
    usr/bin/rediwm-video \
    usr/local/bin/rediwm-video \
    usr/share/applications/rediwm-video.desktop \
    usr/local/share/applications/rediwm-video.desktop; do
    if iso_manifest_contains_path "$retired_path" <<<"$image_manifest"; then
      fail "retired desktop payload remains in the ISO: $retired_path"
    fi
  done
done
for image_manifest in "$manifest" "$livefs_manifest"; do
  for removed_package in \
    dhcpcd dhcpcd-dinit dhclient ecryptfs-utils ex-vi-compat exfat-utils \
    man-db man-pages memtest86+ mkinitcpio-nfs-utils nbd s-nail texinfo \
    vi vim vim-runtime zsh; do
    if grep -Fq "/var/lib/pacman/local/$removed_package-" <<<"$image_manifest"; then
      fail "trimmed common package metadata remains in the ISO: $removed_package"
    fi
  done
  for removed_path in usr/bin/info usr/bin/man; do
    if iso_manifest_contains_path "$removed_path" <<<"$image_manifest"; then
      fail "trimmed documentation executable remains in the ISO: $removed_path"
    fi
  done
done
for exfat_path in usr/bin/fsck.exfat usr/bin/mkfs.exfat; do
  grep -Fq "/$exfat_path" <<<"$manifest" || fail "kernel exFAT utility is missing from the ISO: $exfat_path"
done

if forbidden_matches=$(grep -E '/var/lib/pacman/local/(labwc|noctalia)-[^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'retired Labwc/Noctalia package metadata is present'
fi
if forbidden_matches=$(grep -E '/var/lib/pacman/local/(aqueous|aqueous-cpu|pearl|dinx-pearl-themes|matugen)-[0-9][^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'retired Aqueous/Pearl compositor package metadata is present'
fi
for image_manifest in "$manifest" "$livefs_manifest"; do
  for retired_compositor_path in \
    usr/bin/aqueous \
    usr/bin/aqueous-cpu \
    usr/bin/aqueousctl \
    usr/bin/aqueous-config \
    usr/bin/pearl \
    usr/bin/pearl-greeter \
    usr/lib/pearl \
    usr/share/pearl-greeter \
    usr/share/pearl/themes \
    etc/pearl \
    etc/xdg/aqueous \
    etc/skel/.config/pearl \
    usr/local/libexec/dinx-pearl-shell \
    usr/local/libexec/dinx-pearl-greeter-host \
    usr/local/libexec/dinx-aqueous-pearl \
    usr/local/libexec/dinx-aqueous-init \
    usr/local/libexec/dinx-seed-aqueous-live-config \
    usr/local/libexec/dinx-tune-aqueous-config \
    usr/share/polkit-1/actions/org.aqueous.Pearl.Greeter.Appearance.policy \
    usr/share/wayland-sessions/dinx-aqueous-pearl.desktop \
    usr/lib/aqueous \
    usr/share/aqueous \
    usr/share/aqueous-protocols \
    usr/share/pkgconfig/aqueous-protocols.pc \
    usr/share/doc/aqueous \
    usr/share/licenses/aqueous \
    usr/share/licenses/pearl \
    usr/share/licenses/matugen \
    usr/bin/matugen \
    usr/local/libexec/dinx-first-run-wizard; do
    if forbidden_matches=$(grep -F "/$retired_compositor_path" <<<"$image_manifest" | grep -v '^d'); then
      printf '%s\n' "$forbidden_matches" >&2
      fail "retired Aqueous/Pearl payload remains in the ISO: $retired_compositor_path"
    fi
  done
done
if forbidden_matches=$(grep -E '/var/lib/pacman/local/greetd-regreet-[^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'retired ReGreet package metadata is present'
fi
if forbidden_matches=$(grep -E '/var/lib/pacman/local/systemd-[0-9][^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'systemd init package metadata is present; compatibility libraries are allowed'
fi
if forbidden_matches=$(grep -E '/var/lib/pacman/local/(xorg-server-[0-9]|xorg-xinit-[0-9]|xorg-xhost-[0-9]|xf86-(input|video)-|xlibre-)[^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'legacy X11 server, driver or session packages are present in the ISO payload'
fi
if forbidden_matches=$(grep -E '/var/lib/pacman/local/uwsm-[^/]*/' <<<"$manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'uwsm package metadata is present; the DINX River path is direct'
fi
for forbidden_path in \
  etc/systemd \
  usr/lib/systemd \
  usr/bin/systemd \
  usr/bin/systemctl \
  usr/bin/regreet \
  etc/uwsm \
  usr/share/uwsm \
  usr/bin/uwsm; do
  if forbidden_matches=$(grep -E "/${forbidden_path}(/| ->|$)" <<<"$livefs_manifest" | grep -v '^d'); then
    printf '%s\n' "$forbidden_matches" >&2
    fail "forbidden livefs init payload is present: $forbidden_path"
  fi
done
if forbidden_matches=$(grep -E '/var/lib/pacman/local/(systemd-[0-9]|uwsm-|greetd-regreet-)[^/]*/' <<<"$livefs_manifest"); then
  printf '%s\n' "$forbidden_matches" >&2
  fail 'forbidden livefs init or greeter package metadata is present'
fi

grep -Fq '/usr/bin/os-prober' <<<"$manifest" || fail 'os-prober is missing from the ISO payload'
grep -Fq '/usr/bin/mount' <<<"$manifest" || fail 'util-linux mount is missing from the ISO payload'
grep -Fq '/usr/bin/flock' <<<"$manifest" || fail 'util-linux flock is missing from the ISO payload'
for image_manifest in "$manifest" "$livefs_manifest"; do
  if forbidden_matches=$(grep -E '/var/lib/pacman/local/(wizp|wizp-lean)-[^/]*/' <<<"$image_manifest"); then
    printf '%s\n' "$forbidden_matches" >&2
    fail 'WIZP package metadata is present in the ISO payload'
  fi
done
if grep -Fq '/usr/bin/ntfs-3g' <<<"$manifest"; then
  fail 'optional ntfs-3g write package is present in the live ISO'
fi
grep -Eq '/usr/lib/modules/[^/]+/kernel/fs/ntfs3/ntfs3\.ko' <<<"$manifest" || fail 'kernel ntfs3 read/write support is missing from the ISO payload'
grep -Eq '/usr/lib/modules/[^/]+/kernel/drivers/gpu/drm/virtio/virtio-gpu\.ko(\.(zst|xz|gz))?$' <<<"$manifest" || fail 'QEMU virtio-gpu DRM module is missing from the ISO payload'
grep -Eq '/usr/lib/modules/[^/]+/kernel/drivers/gpu/drm/vmwgfx/vmwgfx\.ko(\.(zst|xz|gz))?$' <<<"$manifest" || fail 'VirtualBox VMSVGA vmwgfx module is missing from the ISO payload'
grep -Eq '/usr/lib/modules/[^/]+/kernel/drivers/gpu/drm/vboxvideo/vboxvideo\.ko(\.(zst|xz|gz))?$' <<<"$manifest" || fail 'VirtualBox vboxvideo DRM module is missing from the ISO payload'
grep -Eq '/usr/lib/modules/[^/]+/kernel/drivers/gpu/drm/qxl/qxl\.ko(\.(zst|xz|gz))?$' <<<"$manifest" || fail 'QEMU QXL DRM module is missing from the ISO payload'


calamares_settings=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/settings.conf)
grep -Fq 'branding: dinx' <<<"$calamares_settings" || fail 'DINX Calamares branding is not selected'
grep -Fq 'services-artix' <<<"$calamares_settings" || fail 'Calamares dinit service module is not selected'
grep -Fq 'postcfg' <<<"$calamares_settings" || fail 'Calamares dinit user-service module is not selected'
calamares_services=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/modules/services-artix.conf)
calamares_mount=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/modules/mount.conf)
calamares_bootloader=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/modules/bootloader.conf)
grub_windows=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/default/grub.d/40-dinx-windows.cfg)
grep -Fq 'subvolume: ""' <<<"$calamares_mount" || fail 'Calamares Btrfs existing-subvolume guard is missing'
grep -Fq 'extraMounts:' <<<"$calamares_mount" || fail 'Calamares target pseudo-filesystem mounts are missing'
grep -Fq 'mountPoint: /proc' <<<"$calamares_mount" || fail 'Calamares target proc mount is missing'
grep -Fq 'mountPoint: /sys' <<<"$calamares_mount" || fail 'Calamares target sys mount is missing'
grep -Fq 'mountPoint: /dev' <<<"$calamares_mount" || fail 'Calamares target dev mount is missing'
grep -Fq 'mountPoint: /run' <<<"$calamares_mount" || fail 'Calamares target run mount is missing'
grep -Fq 'umask=0077' <<<"$calamares_mount" || fail 'Calamares EFI mount options are missing'
grep -Fqx 'grubInstall: "/usr/local/libexec/dinx-grub-install"' <<<"$calamares_bootloader" \
  || fail 'Calamares does not use the EFI registration fallback wrapper'
grep -Fq 'efiBootloaderId: "DINX"' <<<"$calamares_bootloader" || fail 'Calamares DINX EFI bootloader ID is missing'
grep -Fq 'installEFIFallback: true' <<<"$calamares_bootloader" || fail 'Calamares EFI fallback is not enabled'
grep -Fq 'GRUB_DISABLE_OS_PROBER=false' <<<"$grub_windows" || fail 'GRUB Windows detection is not enabled'
grep -Fq 'getty@tty2' <<<"$calamares_services" || fail 'Calamares recovery TTY service is not selected'
if grep -Fq 'getty@tty3' <<<"$calamares_services"; then
  fail 'Calamares enables an unnecessary second recovery TTY'
fi

calamares_branding=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/branding/dinx/stylesheet.qss)
grep -Fq '#0b0d12' <<<"$calamares_branding" || fail 'DINX Calamares surface is missing'
grep -Fq '#8fb8ff' <<<"$calamares_branding" || fail 'DINX Calamares accent is missing'
calamares_branding_desc=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" etc/calamares/branding/dinx/branding.desc)
grep -Fq 'SidebarBackground: "#11151d"' <<<"$calamares_branding_desc" || fail 'DINX Calamares sidebar panel is missing'
grep -Fq 'SidebarText: "#7f8a9c"' <<<"$calamares_branding_desc" || fail 'DINX Calamares sidebar text is missing'
grep -Fq 'SidebarBackgroundCurrent: "#263249"' <<<"$calamares_branding_desc" || fail 'DINX Calamares sidebar selection is missing'
grep -Fq 'productIcon: "dinx-ray-mark.svg"' <<<"$calamares_branding_desc" \
  || fail 'Calamares product icon does not use the DINX D-ray mark'
grep -Fq 'productLogo: "dinx-emblem.png"' <<<"$calamares_branding_desc" \
  || fail 'Calamares product logo does not use the DINX emblem'

installer_desktop=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/applications/dinx-installer.desktop)
grep -Fq 'Name=Install DINX' <<<"$installer_desktop" || fail 'DINX installer English desktop name is missing'
grep -Fq 'Name[pt_BR]=Instalar DINX' <<<"$installer_desktop" || fail 'DINX installer Portuguese desktop name is missing'
grep -Fqx 'TryExec=/usr/local/libexec/dinx-installer' <<<"$installer_desktop" || fail 'DINX installer launcher prerequisite is incorrect'
grep -Fqx 'Exec=/usr/local/libexec/dinx-installer' <<<"$installer_desktop" || fail 'DINX installer launch command is incorrect'
if grep -Eq '^(Hidden|NoDisplay)=true$' <<<"$installer_desktop"; then
  fail 'DINX installer launcher is hidden'
fi
calamares_desktop=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/applications/calamares.desktop)
grep -Fqx 'Type=Application' <<<"$calamares_desktop" || fail 'Calamares desktop-ID mask is missing or invalid'
grep -Fqx 'Name=Calamares' <<<"$calamares_desktop" || fail 'Calamares desktop-ID mask is missing its desktop name'
grep -Fqx 'Hidden=true' <<<"$calamares_desktop" || fail 'Calamares Artix launcher is not deleted from the desktop namespace'
grep -Fqx 'NoDisplay=true' <<<"$calamares_desktop" || fail 'Calamares Artix launcher remains visible in application menus'
if grep -Eiq 'Install Artix|Instalar Artix|^(Exec|TryExec)=' <<<"$calamares_desktop"; then
  fail 'Calamares desktop-ID mask retains an Artix identity or executable'
fi
installer_seed=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" "etc/skel/Desktop/Install DINX.desktop")
grep -Fq 'Name=Install DINX' <<<"$installer_seed" || fail 'live-user desktop shortcut English name is missing'
grep -Fq 'Name[pt_BR]=Instalar DINX' <<<"$installer_seed" || fail 'live-user desktop shortcut Portuguese name is missing'
grep -Fqx 'Exec=/usr/local/libexec/dinx-installer' <<<"$installer_seed" || fail 'live-user desktop shortcut does not use the DINX launcher'
live_session_launcher=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/libexec/dinx-rediwm-session)
grep -Fq 'xdg-user-dir DESKTOP' <<<"$live_session_launcher" || fail 'live session does not resolve the user desktop directory'
grep -Fq 'installer_seed="/etc/skel/Desktop/Install DINX.desktop"' <<<"$live_session_launcher" || fail 'live session does not seed its pre-existing user from /etc/skel'
grep -Fq 'mv -n -- "$installer_tmp" "$installer_desktop"' <<<"$live_session_launcher" || fail 'live installer shortcut seeding is not atomic and non-overwriting'
grep -Fq '/usr/local/libexec/dinx-approve-desktop-launcher' <<<"$live_session_launcher" || fail 'live session does not preapprove the trusted installer shortcut for the desktop'
grep -Fq 'DINX_LIVE_SESSION:-' <<<"$live_session_launcher" || fail 'automatic desktop launcher approval is not restricted to the live session'
sevenzip_desktop=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/applications/org.sevenzipl.SevenZipL.desktop)
grep -Fq 'Name=7zipl' <<<"$sevenzip_desktop" || fail '7zipl GUI desktop entry is missing'
grep -Fqx 'Exec=/usr/local/bin/7zipl %f' <<<"$sevenzip_desktop" || fail '7zipl GUI desktop entry does not use the localized launcher'
cine_desktop=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/applications/io.github.diegopvlk.Cine.desktop)
grep -Fqx 'Name=Cine' <<<"$cine_desktop" || fail 'Cine desktop entry is missing'
grep -Fqx 'Exec=cine --new-window %U' <<<"$cine_desktop" || fail 'Cine desktop entry does not use the packaged launcher'
while IFS='|' read -r path english portuguese command; do
  [[ -n "$path" ]] || continue
  launcher=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" "$path")
  assert_desktop_entry "$path" "$launcher" "$english" "$portuguese" "Exec=$command"
done <<'EOF'

usr/share/applications/arandu.desktop|Arandu|Arandu|Arandu %U
usr/share/applications/beemodel.desktop|BeeModel|BeeModel|/usr/bin/beemodel %f
usr/share/applications/glass.desktop|Glass|Glass|/usr/bin/glass setup
usr/share/applications/ibis-office.desktop|Ibis Office|Ibis Office|/usr/local/bin/ibis-office %U
usr/share/applications/notepad-studio.desktop|Notepad Studio|Notepad Studio|/usr/bin/notepad-studio %F
usr/local/share/applications/beemodel.desktop|BeeModel|BeeModel|/usr/local/bin/beemodel %f
usr/local/share/applications/org.kde.kdenlive.desktop|Kdenlive|Kdenlive|/usr/local/bin/kdenlive %F
usr/local/share/applications/gparted.desktop|Partition Editor|Particionador|/usr/local/libexec/dinx-gparted %f
usr/local/share/applications/blueman-manager.desktop|Bluetooth|Bluetooth|/usr/local/libexec/dinx-bluetooth-manager
usr/local/share/applications/nm-connection-editor.desktop|Network Connections|Ajustes de Rede|nm-connection-editor
usr/local/share/applications/pavucontrol-qt.desktop|Audio Control|Ajustes de Áudio|pavucontrol-qt
usr/share/applications/org.sevenzipl.SevenZipL.desktop|7zipl|7zipl|/usr/local/bin/7zipl %f
usr/share/applications/atrium.desktop|Atrium|Atrium|/usr/local/bin/atrium %U
usr/share/applications/com.pori.app.desktop|Disks & Mounts|Discos e Montagens|/usr/local/bin/pori
EOF
ibis_launcher=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/bin/ibis-office)
grep -Fqx 'exec /usr/bin/ibis-office --no-font-prompt "$@"' <<<"$ibis_launcher" \
  || fail 'Ibis Office ISO launcher still opens the automatic font setup'
if grep -Fq 'squashfs-root/usr/local/share/applications/com.pori.app.desktop' <<<"$manifest"; then
  fail 'Pori overlay desktop entry shadows the packaged launcher'
fi
flatpak_roster=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/share/dinx/flatpak-apps.json)
grep -Fq '"apps": []' <<<"$flatpak_roster" \
  || fail 'Flatpak roster still contains preinstalled applications'
archive_mime_cache=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/rootfs.img" usr/local/share/applications/mimeinfo.cache)
for mime in application/zip application/x-7z-compressed application/vnd.rar application/x-rar application/x-tar application/gzip application/x-gzip application/x-bzip2 application/x-xz application/zstd; do
  grep -Fqx "$mime=org.sevenzipl.SevenZipL.desktop;" <<<"$archive_mime_cache" || fail "7zipl MIME cache is missing $mime"
done
if grep -E '/var/lib/pacman/local/zls-[^/]*/' <<<"$manifest"; then
  fail 'optional ZLS package metadata is present in the generic ISO'
fi
for retired_zls_path in \
  usr/bin/zls \
  etc/zls.json \
  etc/xdg/zls.json \
  usr/lib/zls/zig-env \
  usr/lib/zls/zig-env.zon \
  usr/lib/zls/zig/std/std.zig; do
  if grep -Fq "/$retired_zls_path" <<<"$manifest"; then
    fail "optional ZLS payload is present in the generic ISO: $retired_zls_path"
  fi
done
if grep -E '/var/lib/pacman/local/eurooffice-[^/]*/' <<<"$manifest"; then
  fail 'optional EuroOffice package metadata is present in the generic ISO'
fi
for retired_eurooffice_path in \
  usr/bin/euro-office-lite \
  usr/bin/eurooffice \
  usr/lib/Euro-Office-Lite/binaries/libkernel.so \
  usr/share/applications/eurooffice.desktop \
  usr/share/licenses/eurooffice/LICENSE; do
  if grep -Fq "/$retired_eurooffice_path" <<<"$manifest"; then
    fail "optional EuroOffice payload is present in the generic ISO: $retired_eurooffice_path"
  fi
done


livefs_required_paths=(
  etc/artools/live.conf
  etc/default/grub
  etc/hostname
  etc/dinit.d/boot.d/NetworkManager
  etc/dinit.d/boot.d/artix-live
  etc/dinit.d/boot.d/dinx-live-autologin
  etc/dinit.d/boot.d/rediwm-dm \
  etc/dinit.d/boot.d/logind
  etc/dinit.d/boot.d/metalog
  etc/dinit.d/boot.d/pacman-init
  etc/dinit.d/boot.d/userspawn
  etc/dinit.d/rediwm-dm
  etc/rediwm/dm.conf
  usr/share/wayland-sessions/dinx-rediwm.desktop
  usr/local/libexec/dinx-live-session
  usr/share/grub/themes/artix/theme.txt
  usr/share/grub/themes/artix/logo.png
)

for path in "${livefs_required_paths[@]}"; do
  awk -v wanted="squashfs-root/$path" '
    { for (i = 1; i <= NF; i++) if ($i == wanted || $i == wanted "/") found = 1 }
    END { exit !found }
  ' <<<"$livefs_manifest" || fail "missing livefs path (exact path required): $path"
done
if grep -Fq 'squashfs-root/etc/dinit.d/boot.d/dinit-user-spawn' <<<"$livefs_manifest"; then
  fail 'dangling boot.d/dinit-user-spawn entry remains in livefs (superseded by boot.d/userspawn)'
fi
if grep -Fq 'squashfs-root/etc/dinit.d/boot.d/dinit-user-spawn' <<<"$manifest"; then
  fail 'dangling boot.d/dinit-user-spawn entry remains in rootfs (superseded by boot.d/userspawn)'
fi
live_hostname=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/hostname)
grep -Fqx 'dinxlive' <<<"$live_hostname" || fail 'livefs hostname is not dinxlive'


live_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/artools/live.conf)
grep -Fq 'AUTOLOGIN=true' <<<"$live_config" || fail 'live session autologin is not enabled'
grep -Fq 'LIVEUSER=dinx' <<<"$live_config" || fail 'live session user is not dinx'

live_autologin_wrapper=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/local/libexec/dinx-live-autologin)
grep -Fq 'install -d -o dinx -g dinx -m 0700 /run/dinx-session' <<<"$live_autologin_wrapper" \
  || fail 'live boot does not provision the private session runtime directory'
grep -Fq "printf '%s\\n' 'dinxlive' > /etc/hostname" <<<"$live_autologin_wrapper" \
  || fail 'live boot does not persist hostname dinxlive'
grep -Fq 'hostname dinxlive' <<<"$live_autologin_wrapper" \
  || fail 'live boot does not set the active hostname to dinxlive'
live_dm_config=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/rediwm/dm.conf)
grep -Fqx 'autologin_user = dinx' <<<"$live_dm_config" || fail 'live rediwm-dm does not autologin the live user'
grep -Fqx 'autologin_session = dinx-rediwm' <<<"$live_dm_config" \
  || fail 'live rediwm-dm autologin does not select the DINX RediWM session'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' <<<"$live_dm_config" \
  || fail 'live rediwm-dm does not start the greeter after logout'
entry=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" usr/share/wayland-sessions/dinx-rediwm.desktop)
grep -Fqx 'Exec=/usr/local/libexec/dinx-live-session' <<<"$entry" \
  || fail 'live RediWM session does not launch through wrapper'
live_autologin_service=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/dinit.d/dinx-live-autologin)
grep -Fq 'before = login.target' <<<"$live_autologin_service" \
  || fail 'live boot preparation does not precede the login target'
grep -Fq 'before = rediwm-dm' <<<"$live_autologin_service" \
  || fail 'live boot preparation does not precede rediwm-dm startup'

live_passwd=$(unsquashfs -no-xattrs -no-progress -cat "$tmp_dir/livefs.img" etc/passwd)
grep -Eq '^dinx:' <<<"$live_passwd" || fail 'live session user dinx is missing'

printf 'ISO content check passed: RediWM session + rediwm-dm greeter + RediWM Files + RediTerm + TuxManager + Calamares NEXT payload checks passed.\n'
