# DINX ISO foundation

[English](README.md) · [Português (Brasil)](README.pt-BR.md)

This directory contains the first Artix `artools` profile for DINX and the local build entry points.

For the user-facing download, verification and boot path, see the [easy installation guide](../../docs/install.md).

## Toolchain

The profile uses Artix's `buildiso` flow, not generic `mkarchiso`. The builder must provide:

- `pacman`;
- current Artix `artools` with `buildiso` and its `yq` dependency;
- `xorriso`, `grub-mkimage`, `mksquashfs` and `mkinitcpio`;
- loop-device support;
- root privileges for chroot and mount operations.

The official P0 execution uses `.github/workflows/p0-iso.yml` on an Ubuntu runner with a privileged Artix container. For local execution, install the same dependencies and use an environment with mount/chroot support.

Run the prerequisite probe from the repository root:

```bash
scripts/check-iso-host.sh
```

Build the foundation profile:

```bash
scripts/build-iso.sh
```

Smoke-test an already-built ISO:

```bash
scripts/smoke-iso.sh dist/iso/<file>.iso
```
Smoke-test the persistent install contract on disposable BIOS and UEFI disks:

```bash
DINX_INSTALL_OUTPUT_DIR=dist/iso/dinx \
DINX_INSTALL_FIRMWARE=bios scripts/smoke-install.sh dist/iso/<file>.iso
DINX_INSTALL_OUTPUT_DIR=dist/iso/dinx \
DINX_INSTALL_FIRMWARE=uefi scripts/smoke-install.sh dist/iso/<file>.iso
```

This extracts the ISO rootfs, removes live-only packages, creates temporary ext4
disks, generates initramfs and the matching BIOS or UEFI GRUB path, boots each disk
in QEMU and captures the recovery-TTY transition. It requires root or passwordless
`sudo`, loop devices, `grub-pc-bin`, `grub-efi-amd64-bin`, OVMF, QEMU and SquashFS
tools. The disks are temporary and deleted after the smoke; this is not a substitute
for hardware qualification.


The full QEMU qualifier captures the graphical session and uses Tesseract OCR to require a RediWM/DINX desktop marker while rejecting login prompts and visible Dinit failures. It checks the RediWM first-run screen before checking the desktop frame. These are live-session graphics smokes, not direct VirtualBox qualification.

The boot menu shows `Start DINX Linux`, the legacy-hardware modes below, and, on UEFI systems, `Boot to the Firmware/BIOS`. DINX is the default and boots after a visible six-second countdown. Legacy BIOS has no UEFI firmware-setup option. Full QEMU qualification leaves the menu untouched to verify the countdown.

The live menu offers four boot modes for legacy hardware: `Start DINX Linux` (stock `quiet splash`), `(compatibility)` = `noapic irqpoll` for machines that stall at `do_IRQ: ... No irq handler for vector` (AMD E-350 "Zacate"/HP dm1 class), `(safe graphics)` = `noapic irqpoll nomodeset plymouth.enable=0` for a black screen during GPU modeset/splash (drops to the text session), and `(verbose boot)` = `noapic irqpoll ignore_loglevel loglevel=8 plymouth.enable=0` to show exactly where boot stalls instead of a silent black screen. The image is a hybrid: its grub2 MBR plus an El Torito BIOS entry (`/boot/grub/i386-pc/eltorito.img`) and an appended EFI System partition make the same file boot from legacy BIOS/MBR (CD emulation, a `dd`-written USB, or the ISO attached as a disk) and from UEFI. `scripts/check-iso-boot-records.sh` asserts that layout statically; `scripts/smoke-iso-mbr.sh` proves the disk path by booting the image under SeaBIOS with no CD emulation or OVMF and selecting `Start DINX Linux (compatibility)`. Both are QEMU evidence, not physical hardware qualification.

```bash
DINX_QEMU_TIMEOUT=110 \
DINX_QEMU_SCREENSHOT=dist/iso/dinx/graphical-screen.ppm \
DINX_QEMU_SCREENSHOT_DELAY=60 \
DINX_QEMU_POST_SCREENSHOT=dist/iso/dinx/session-screen.ppm \
DINX_QEMU_POST_SCREENSHOT_DELAY=10 \
DINX_QEMU_POST_KEYS=alt-f4 \
scripts/smoke-iso.sh dist/iso/<file>.iso
```

The smoke also checks the captured session frame. If the original frame contains no OCR-readable text, it enlarges the top panel before checking the desktop marker. Without `DINX_QEMU_SCREENSHOT`, it saves the checked PPM beside the QEMU log as `<iso>.qemu.log.session.ppm`; `DINX_QEMU_OCR_LANG` selects another installed Tesseract model.

`build-iso.sh` copies Artix's `artools` data into a private temporary tree and patches its copied initramfs helper to add `vmwgfx` and `vboxvideo` immediately before Artix runs `mkinitcpio`; it does not modify the host installation. `check_artix_initcpio_patch.sh` guards this contract, and `check-iso-content.sh` requires `bsdtar` and verifies both modules inside the ISO's actual boot initramfs. QEMU 11.1.2/KVM's `vmware-svga` test stalls in early udev when `vmwgfx` loads, so the full gate uses Virtio-VGA; real VirtualBox boot remains a separate manual qualification.


Check the graphical payload inside the root SquashFS image:

```bash
scripts/check-iso-content.sh dist/iso/<file>.iso
```

Extra `buildiso` options are passed through unchanged. For example, query settings without building:

```bash
scripts/build-iso.sh -q
```

The default output directory is `dist/iso`; override it with `DINX_ISO_OUTPUT`. The chroot cache defaults to `/var/lib/artools/buildiso`; override it with `DINX_ISO_CHROOTS` when the builder uses another persistent volume.
## ISO size target

The build wrapper prepends `scripts/iso-tools/mksquashfs` to the builder `PATH`.
It forces xz-compressed SquashFS images with x86 BCJ, 1 MiB blocks and a 1 MiB
dictionary; both are the maximum supported SquashFS sizes. `mksquashfs` exposes no XZ level control, so its tool default remains. Artix keeps `linux-headers` until it
generates the initramfs, then the wrapper transactionally removes `linux-headers`
and its build-only dependency `pahole` from each staged package root before compression.
The ISO content check rejects either package from final package databases. Kernel sources, pacman package caches
and build logs are also excluded. The root overlay recreates `/var/log/dinit`
through tmpfiles before Dinit services start, and the ISO-content check requires
that rule. The livefs-only `dinx-live-autologin` package supplies no-op `root-ro`
and `early-root-rw.target` units for its writable overlay; these overrides are not
included in the Calamares-installed rootfs. The live rootfs includes `squashfs-tools`
because Calamares `unpackfs` requires `unsquashfs`; the install contract removes it
from the installed root. The builder keeps its own copy. CI installs the wrapper at
`/usr/bin/mksquashfs` after preserving the real binary, because Artix `buildiso`
may invoke that absolute path. Build-only package pruning uses an isolated
minimal pacman config so absolute includes from staged `/etc/pacman.conf` do not
resolve on the builder host. Assembly fails if Artix does not produce a
nonempty `/LiveOS/rootfs.img`; post-build inspection checks both SquashFS
superblocks for xz compression and 1 MiB blocks.
The P0 budget caps the built ISO at 2,600,000,000 bytes; releases above
GitHub's 2 GiB per-asset limit are published as ordered split parts.

## Graphical profile

`iso-profiles/dinx/profile.yaml` installs RediWM (built from source), the first-run wizard, DINX Dock and the built-in RediWM greeter served by `rediwm-dm`. RediWM is the compositor, window manager and built-in shell (panel, menu and desktop surface); no external shell or display daemon is installed. The optional DINX Dock starts only when enabled in the user's appearance settings. RediWM Files (`rediwm-files`, `rediwm-files.desktop`) is the default file manager and directory handler. RediTerm (`rediwm-terminal`, `rediwm-terminal.desktop`), also bundled with RediWM, is the terminal emulator. The only selectable session is `RediWM (DINX)`.
The livefs adds the live-only `dinx-live-autologin` dinit package. Its preparation service sets the `dinxlive` hostname, grants the disposable `dinx` account access to the live `seatd` service, waits for its socket and provisions the private `/run/dinx-session` runtime directory. The live `rediwm-dm` configuration then autologins `dinx` directly into the RediWM session, so no external display manager enters the live boot. The package also supplies no-op root-remount units for the already-writable live overlay. These overrides stay in `livefs`; Calamares installs `rootfs.img`, which retains Artix's generic root-remount units. `dinx-rediwm-session` applies the graphics policy and picks the libseat backend at runtime: `seatd` when `/run/seatd.sock` exists and the session user belongs to the `seat` group, `logind` (elogind) otherwise.

The installed login path uses the `rediwm-greeter` account and the built-in RediWM greeter on VT7 through `rediwm-dm`. `dinx-rediwm-session` detects the graphics profile, applies the renderer policy, selects the seat backend and starts RediWM without systemd or UWSM; its session-ready helper starts the PolicyKit agent and the first-run wizard.


`iso-profiles/dinx/feature-groups.json` records the foundation, desktop, gaming, hardware and optional package groups without replacing Artix's `profile.yaml`. The CI builder signs every locally built package and the temporary `dinx` repository database with an ephemeral key, checks package signatures and duplicate archive paths, and records the immutable package snapshot in `build-metadata.txt`. This is build qualification only; the production pacman repository key and installed-system update channel remain separate release prerequisites.

The source tree configures a weekly upstream-pin refresh at Monday 04:17 UTC.
It opens one reviewed PR for 23 custom-package source pins, including a
monthly-refreshed Noto Latin subset; the private Deetty commit and
ZLS/Zig 0.16 pins remain manual. After merge, a separate signed package-only
workflow publishes packages to the GitHub Release tag `dinx-packages-latest`,
without ISO assembly. These workflows are configured but have not yet been
confirmed green or published. `dinx-keyring` configures the required-signature
`[dinx]` repository and editable `/etc/pacman.d/dinx-mirrorlist`; pacman updates the
packages, with Octopi as the graphical front-end. See the [release guide](../../docs/release.md)
for signing-secret setup and manual key verification/bootstrap.

DINX packages are built as signed binary `.pkg.tar.zst` archives. One `deetty`
package contains the precompiled Deetty terminal and Dintor editor. Binary
AppImage apps (PaintFE and Patchy) are repacked at
build time by `scripts/lib/repack-appimage.sh` into pre-extracted
`/opt/<package>/` trees: ELF binaries stripped (Electron left unstripped),
locales trimmed to en/pt, and `/usr/bin/<package>` launchers exec the tree's
`AppRun` directly — no FUSE and no per-launch tmpfs extraction. Audionaut ships
as a single `/opt/audionaut/Audionaut.AppImage` whose `/usr/bin/audionaut` launcher runs
it with `--appimage-extract-and-run` rather than a pre-extracted tree. EuroOffice
ships as a lean repack published by the office branch. Local and P0 builds
restore verified package archives keyed by package source, recipe, builder
environment and installed dependency set; a cache miss rebuilds the package.
This avoids recompiling cache hits while retaining pinned inputs and signature
verification.

ZLS is published as an optional DINX package for Dintor's Zig LSP integration; it is
not installed in the live or base installed image. `clang`/`clangd` and Vim are
build-only qualification tools and neither ships in the runtime image.

Before SquashFS compression, the wrapper runs fail-closed `pacman -Rns`
transactions on rootfs and livefs for installed excluded package roots:
`breeze`, `breeze-cursors`, `dhcpcd`, `dhcpcd-dinit`, `dinx-gtk-themes`, `ex-vi-compat`,
`linux-headers`, `man-db`, `man-pages`, `pahole`, `plasma-integration`,
`plasma-workspace`, `qogir-icon-theme`, `qqc2-breeze-style`, `texinfo`, `vim`,
`vim-runtime` and `xdg-desktop-portal-kde`. `pahole` is removed only when
kernel headers are present. `breeze-icons` and its `libKF6BreezeIcons.so.6`
remain because Calamares → KParts → KIO → KIconThemes needs the embedded
Breeze resources. When that library is present, the wrapper removes only the
duplicate `/usr/share/icons/breeze` and `breeze-dark` directories.
`scripts/smoke_dinx_icon_fallback.sh` checks native Qt/KIconLoader lookup without
those filesystem themes. MoreWaita, Adwaita, AdwaitaLegacy, hicolor and default
icons/cursors remain available. Font pruning removes only Imlib's unused sample
`cinema.ttf`, `grunge.ttf` and `morpheus.ttf`; `notepad.ttf`, Noto, Adwaita and
application fonts remain for their actual glyph and style consumers.

The profile owns static DINX visual bridges: `/usr/share/dinx/theme/DINX.json` is the source for semantic and ANSI colors, and `DINX_COLOR_SCHEME` is the user-session color contract. GTK uses stock `adw-gtk3-dark` from `adw-gtk-theme`; Qt uses the checked-in DINX palette through `qt6ct`. `dinx-noto-latin` remains installed for Noto font consumers.

`dinx-gtk-themes` is not selected by the ISO profile or feature groups and is not built by the ISO builder. The ISO gate rejects its package metadata and Orchis, Skeuos, Fluent and Jasper assets in both images. Its recipe and source pins remain available for on-demand installation; none of those families is a session default.

`dinx-first-run` configures language, locale, timezone, keyboard, native RediWM taskbar position and optional DINX Dock once per account, saving `~/.config/dinx/appearance.json`, the `[compositor] taskbar_position` setting in `~/.config/rediwm/config.toml` and installer preferences. Dock placement supports none/top/bottom/left/right, optional auto-hide and explicit workspace reservation; `dinx-dockctl apply` activates the saved choice in the running Wayland session. The centered, branded wizard shows progress, Back/Skip navigation and previews of top/bottom placement; Apply reloads RediWM when the position changes. It offers no GTK theme family, light/dark variant or corner choices. New accounts use the stock dark GTK theme and DINX Qt palette; existing appearance preferences and toolkit settings remain intact.

New live and installed RediWM sessions use `wallp1.jpg` from the ten cropped, optimized 1920×1080 wallpapers in `/usr/local/share/rediwm/wallpapers`; the upstream RediWM default wallpaper is removed. Existing user wallpaper choices remain unchanged. Calamares retains the full wordmark on its product logo/welcome surface. The reduced D-and-ray symbol remains canonical artwork at `design/brand/dinx-ray-mark.svg` and is used by Calamares as its product icon. GRUB uses the separate gradient boot-mark PNG. MoreWaita is the explicitly selected desktop/app-launcher icon theme, with Adwaita cursors and compatibility assets. Qogir, Breeze style and cursor packages are excluded; the Breeze icon runtime library remains for Calamares's KIconThemes dependency, without duplicate filesystem themes. Upstream application icons remain unchanged.
Redbean's Quickshell panel is the status surface; KWM is built `-Dbar=false`. KWM reads `~/.config/kwm/config.zon`, seeded only if absent. Zenkai is an additional on-demand launcher.
The DINX overlay ships kwm's default config at `/usr/share/doc/kwm/config.def.zon`, which defaults every
window to floating: `default_layout = .float` plus a global window rule
`.{ .app_id = .{ .str = "", .match_null = true }, .floating = true }`, so all
windows float, stack and can be dragged around like the retired Aqueous/Pearl
stacking desktop. `Mod4-f` toggles a window between floating and the tile layout,
`Mod4-Ctrl-f` switches the active layout, `Mod4-t` switches to tile, and
`Mod4`+left-drag moves / `Mod4`+right-drag resizes floating windows; `Mod4-Ctrl`+h/j/k/l
nudges a floating window toward a screen edge. `dinx-river-session` seeds
`~/.config/kwm/config.zon` from this file only when the user config is absent, so
user edits survive every reboot.
The ASCII D-ray at `/usr/share/dinx/branding/dinx-ray-mark.txt` is density-mapped from DINX's source SVG and works as a plain-text logo:
```sh
fastfetch --logo-type file --logo /usr/share/dinx/branding/dinx-ray-mark.txt
```
Areofyl's [`fetch`](https://github.com/areofyl/fetch) also accepts it as a custom logo:
```sh
mkdir -p ~/.config/fetch
cp /usr/share/dinx/branding/dinx-ray-mark.txt ~/.config/fetch/logo.txt
```
Add these lines to `~/.config/fetch/config` for DINX coral:
```ini
logo_outer=38;2;244;81;91
logo_inner=38;2;244;81;91
```
Fastfetch is included in the base ISO and uses the DINX ASCII logo configuration; Areofyl's `fetch` remains optional. The desktop roster also includes native packages for HopToDesk, FormPortal, Craft Launcher and Pragtical, without AppImage runtime payloads. Pragtical keeps its upstream Lua plugins and themes; its packaged binary omits the portable `user/` directory so settings use each user's XDG configuration. The Go-native `pig` terminal agent replaces Pi; Node.js is excluded from the ISO, and no Pragtical/Pig/Dintor integration plugin is bundled.

The profile includes the experimental Calamares installer and GParted for standalone partition editing. Calamares copies the ISO root filesystem offline, keeps dinit as the installed init system, and removes the live-only Artix packages during installation. The base image includes the kernel `ntfs3` driver and the `ntfs-3g` userspace driver for NTFS read/write access, plus `os-prober` for Windows discovery. Existing Windows ESP/NTFS layouts are preserved by the installer and use a separate DINX EFI directory.

RediWM and the installer receive DINX defaults from the root overlay. Calamares uses the checked-in DINX surface/text/primary/error tokens in its Qt stylesheet. The signed DINX package repository is ordered before Artix during rootfs resolution, and the ISO gate verifies that the DINX Calamares package was selected.
The live path uses the RediWM session without a credential prompt: the live `rediwm-dm` configuration autologins the disposable `dinx` account. The installed rootfs keeps manual login through the built-in RediWM greeter, and Calamares keeps both autologin flags disabled.
In the livefs, a PolicyKit rule authorizes Polkit-mediated privileged actions without a password only for the active, local `dinx` session. It covers launchers such as DinitUI, Calamares, GParted, Pori and Atlas. The rule is excluded from `rootfs.img`, so installed systems retain their normal authentication policy. This deliberately gives users of the disposable live session root-equivalent access.

GTK 3/4 system and skeleton defaults use `adw-gtk3-dark` with `gtk-application-prefer-dark-theme=1`, MoreWaita icons, Adwaita cursors, Noto Sans 10 and the `:minimize,maximize,close` decoration layout. `dinx-sync-session-theme` seeds only missing dconf, GTK 3/4 and Qt6ct settings with those dark defaults and the DINX Qt palette. It no longer selects themes from `appearance.json`. Existing toolkit values, unrelated settings, file permissions and user-managed settings symlinks are preserved. Wrapped apps honor an explicit `GTK_THEME` or the user's GTK settings, falling back to stock `adw-gtk3-dark` when neither is configured.


The runtime payload is Wayland/XWayland only: legacy Xorg/XLibre servers, drivers and Plasma session entries are omitted. Xvfb remains builder-only for package qualification.
Pori manages disks and mounts; RediWM Files is the default directory and file-manager surface. The 7zipl GUI handles archives with 7-Zip as its CLI backend, and GParted handles standalone partitioning. The LXQt PolicyKit agent remains available for privileged actions.
Display configuration lives in RediWM's own settings and TOML configuration; no external display daemon or profile saver is shipped. RediWM is the only selectable session component.

For web browsing, the profile installs the checksum-pinned official LibreWolf x86_64 release and makes it the default HTML/XHTML/HTTP/HTTPS handler. Managed policies disable promotional surfaces, recommendations and the built-in updater; account sign-in remains optional.
The profile also ships btop/htop/nvtop/inxi, PCI and USB diagnostics, Git/curl/less/jq/rsync, Amberol, Cine, Kdenlive, Sessions and Video Trimmer as normal packages, `wl-clipboard`, pavucontrol-qt, BlueZ/Blueman/UPower and `nm-connection-editor`. The Flatpak runtime remains available with no preinstalled apps. SANE and `scanimage` are not included in the generic ISO.

### Application launcher labels

Launcher names follow the desktop locale. The original Artix Calamares desktop ID is replaced with an inert tombstone; only the functional DINX installer shortcut is exposed.

| App | English | Português (Brasil) |
| --- | --- | --- |
| RediWM | Desktop shell | Shell da área de trabalho |
| RediTerm | Terminal | Terminal |
| Pori | Disks & Mounts | Discos e Montagens |
| Octopi | Add/Remove Software | Adicionar/remover programas |

| GParted | Partition Editor | Particionador |
| LibreWolf | Web Browser | Navegador Web |
| Amberol | Amberol | Amberol |
| qBittorrent | BitTorrent client | Cliente BitTorrent |
| LocalSend GTK | File Sharing | Compartilhamento de arquivos |
| Godot | Game Engine | Motor de jogos |
| Pixelorama | Pixel Art & Animation | Arte de pixel e animação |
| BeeModel | 3D Model Viewer | Visualizador 3D |
| OxyBrush | Painting | Pintura |
| Arandu | Arandu | Arandu |
| Notepad Studio | Text Editor | Editor de texto |
| Open Audio Editor | Audio Editor | Editor de áudio |
| Greycard | RAW Photo Editor | Editor de fotografias RAW |
| Paint.software | Image Editor | Editor de imagens |
| Inkscape | Vector Graphics | Gráficos vetoriais |
| Krita | Digital Painting | Pintura digital |
| Patchy | Image Editor | Editor de imagens |
| Atrium | Messenger Hub | Agregador de mensageiros |
| Pi | Notes | Notas |
| Cine | Video Player | Reprodutor de vídeo |
| Por-AI | AI Chat | Chat de IA |
| 7zipl GUI | Archive Manager | Gerenciador de arquivos compactados |
| Firewall configuration | Firewall | Firewall |
| Kdenlive | Video Editor | Editor de vídeo |
| RediWM Files | File Manager | Gerenciador de arquivos |
| Sessions | Sessions | Sessions |
| Video Trimmer | Video Trimmer | Cortador de vídeo |

CUPS is intentionally outside the offline profile. After installation,
DINXPanel offers the fixed `cups-dinit` download from the configured Artix
repository; the package pulls CUPS and provides the `cupsd` dinit service.
The package-management payload adds `paru`, Atlas, Octopi and `pacman-contrib` alongside Artix's own `pacman`. `paru` is built from its pinned source release against Artix ALPM. Atlas does not delegate AUR transactions to `paru`: its upstream backend clones reviewed AUR repositories, runs `makepkg` as the desktop user, and installs the resulting packages. DINX patches Atlas to use `pkexec`/PolicyKit for privileged pacman transactions because DINX intentionally ships no `sudo`; `git`, `pacman`/`makepkg`, `base-devel` and `pkexec` are present for that path. Octopi is built from its pinned upstream tagged release and also elevates through `pkexec` and polkit with `lxqt-policykit-agent`, because DINX ships no sudo, and `pacman-contrib` provides `checkupdates` for read-only update discovery. Octopi has no command-line interface: it is the interactive GUI reached from DINXPanel's `Package manager` button and from the dock. Their package metadata has no `systemd` dependency or unit, no Arch repository is added, and AUR recipes remain subject to review. None starts automatically at boot.
For gaming, the `gaming` feature group has `iso:false`; Gamescope, Steam, Steam device rules, GameMode, MangoHud and 32-bit libraries are excluded from the base rootfs/livefs. The base profile retains AMDGPU and Intel GPU firmware, 64-bit Mesa RADV and Vulkan tools. P0 no longer enables Artix's `[lib32]` repository for ISO assembly; users can opt in after installation using the steps in [`docs/install.md`](../../docs/install.md). No Arch repository is added.
AMDGPU firmware, Mesa RADV and Vulkan tools remain generic AMD graphics support in the base profile. The BC-250-only Cyan Skillfish governor, its dinit package and BC250 Control Center are not installed in the generic live or installed root. CI keeps the pinned packages in the signed DINX repository.
Install those packages only after `lspci -n -d 1002:13fe` confirms the device; configure the signed DINX repository and follow the guarded steps in [`docs/install.md`](../../docs/install.md#optional-bc-250-support).
The compact ISO ships AMDGPU and Intel GPU firmware, Mesa RADV and Vulkan tools for generic graphics, while omitting the broad `linux-firmware` bundle and `powertop`. `linux-headers` remain in the Artix build root only until initramfs generation, then `linux-headers` and its build-only `pahole` dependency are removed before rootfs/livefs SquashFS packaging. exFAT uses `exfatprogs` with the kernel driver; NTFS uses the kernel `ntfs3` driver.
The firewall payload includes Firewalld and firewall-config for on-demand administration, plus the always-on nftables ruleset from `dinx-boot-services`. Firewalld is not boot-enabled; opening `firewall-config` D-Bus-activates it only when requested. The live-only PolicyKit rule allows that on-demand administration without a password. The default DINX nftables policy protects both live and installed systems; UFW, Gufw and Portmaster are not shipped.

DINXPanel owns the visible hardware and driver actions, fixed control-panel shortcuts, Atlas/Topgrade workflows, optional fwupd discovery and the safe Artix kernel installer. RediWM provides the shell surface natively; no shell plugin is required.
The built-in RediWM greeter through `rediwm-dm` provides the login surface. RediWM is the base user session.
### Session safety, hierarchy and resource guard

Idle timeout and locking are provided by RediWM itself. Standard brightness keys and DINXPanel use fixed 5-percent `brightnessctl` steps; specialist tools remain in the launcher.

`scripts/check_dinx_budget.sh` caps the profile at 145 rootfs package entries and 25 dinit startup entries, caps built DINXPanel/DinitUI binaries at 6 MiB each, limits the QEMU boot qualification window to 120 seconds, and caps the built ISO at 2,600,000,000 bytes when `DINX_ISO_PATH` is supplied (releases above GitHub's 2 GiB per-asset limit are published as split parts). Passing the package-count budget does not guarantee the ISO-size budget; the final artifact must pass both. These are regression ceilings, not measured hardware performance claims. `scripts/measure_dinx_session.sh` records RSS/CPU snapshots from `/proc` when a DINX session is actually running.

The Artix builder still consumes one `profile.yaml`; the feature-group manifest is a contract, not a package-composition mechanism. The generic ISO profile contains the foundation and desktop groups while gaming and BC-250-specific packages remain outside the base image. DinitUI's Normal/Lite/Gaming service policies continue to provide runtime service separation.

The P0 content gate requires the root and live-session SquashFS images to contain the expected compositor, the built-in RediWM greeter, the RediWM session, RediTerm as the terminal emulator, Nano recovery editor, Pori dinit storage manager, RediWM Files, kernel `ntfs3` support, fwupd firmware tooling, the normal Sessions and Video Trimmer packages and expected dinit payloads. The Flatpak runtime remains empty of preinstalled apps. It rejects SANE scanner package metadata and `scanimage` from both images, as well as optional gaming binaries and metadata. The active package/session contracts verify these requirements before the build. The workflow's PPM capture is visual evidence to inspect, not arbitrary hardware qualification.

The installed runtime-library check covers dynamically linked applications. The pinned upstream ZLS release is statically linked; the install smoke checks its version and selected configuration inside the target chroot instead.

The P0 live-session gate requires `AUTOLOGIN=true`, the live-only autologin dinit service and the unchanged installed-system greeter boundary.

The installed-disk BIOS/UEFI smoke requires a readable RediWM greeter sign-in and password surface; service-ready logs and a valid framebuffer alone do not qualify login readiness.

The payload contract also requires Mission Center. Display configuration is part of RediWM itself; no external display tools are part of the base ISO payload.
Requirements: a reachable rootful Docker Engine, `--privileged` and loop-device support, network access, and enough free disk for the temporary rootfs and ISO. The local build runs the same full qualification as P0 by default. It also requires the commands listed by `scripts/check-iso-qualification-host.sh full`, QEMU with the `virtio-vga` device, Tesseract's `eng` model, OVMF firmware, and `sudo` (or root). Check prerequisites before starting:
The workflow stores a separate `dinx-boot-screen.ppm` capture taken before the boot-menu keys are sent. Review this frame when qualifying the GRUB kernel-selection surface; it is the regression evidence for the removed opaque menu panel.

GRUB uses the transparent compact D-ray mark with DINX surface, foreground and primary selection colors instead of the Artix logo; the menu uses the loaded Unicode font at 20px and sits to the right of the logo for readable boot choices. The opaque menu textures are disabled. The agreety login surface retains its solid background; new RediWM desktops use `/usr/local/share/rediwm/wallpapers/wallp1.jpg` without an overlaid DINX logo. Calamares retains the full wordmark on its product logo/welcome and the compact mark for its product icon. Papirus is the only explicitly selected desktop/app-launcher icon theme; Qogir and KDE Breeze icon/style packages are excluded. Upstream application icon artwork remains unchanged.
In the current source profile, the normal live path is direct autologin; the greeter remains a fallback surface rather than a required boot step.

## Profile boundary

The common profile omits the standalone `dhclient` and `dhcpcd` clients because NetworkManager uses its built-in DHCP client by default; it also omits the Artix `vi` selector, which resolves to `ex-vi-compat` and depends on `vim`/`vim-runtime`. Nano remains the recovery editor, and Vim remains only in the isolated builder for TUI qualification. `man-db`, `man-pages` and `texinfo` are also omitted from the common rootfs; `man-db` and `texinfo` remain isolated Deetty build/qualification dependencies, not ISO runtime packages. Calamares installs the same `rootfs.img`, so the three documentation packages are absent from installed base systems too. Other common omissions are eCryptfs utilities, legacy FUSE `exfat-utils` (the ISO retains kernel-driver `exfatprogs`), BIOS-only `memtest86+` from rootfs/livefs, `mkinitcpio-nfs-utils` because NFS-root boot is not configured, unused NBD tools, `s-nail` without configured mail delivery, and Zsh because Fish is DINX's default shell. Artix artools 0.40 still requires `memtest86+` in `packages-boot`: `make_bootfs()` copies `/boot/memtest86+/memtest.bin` unconditionally. DINX does not expose it in the boot menu. No live service or application launcher selects these packages; Artix packages remain available for later installation.

A successful post-release main P0 validation is [40894570770](https://github.com/rufl/DINX/actions/runs/40894570770) on commit `bf773500965c843e014e3bc3ef8fea685e14b91b`. It passed the build, compact SquashFS payload check, QEMU boot and graphical capture, Calamares partition transaction, disposable BIOS/UEFI persistent-install and recovery-TTY smokes, metadata verification, attestation and artifact upload. The earlier UEFI marker race is fixed by ordering the marker after `early-root-rw.target`; this main run did not replace the tagged release ISO.

The current tagged release is [v0.1.0-alpha.12](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.12), validated by [workflow 41197618617](https://github.com/rufl/DINX/actions/runs/41197618617) on commit `56a814575e33bfae6215993972784f11b7dae215`. The direct ISO is 1,836,830,720 bytes with SHA-512 `ac1dbd237e484f8d61aab5438185218b13d9e23824ce671440ff67ed275ce7073b90dbcc14bc8d8f7008b2422d66e2756f1b3a88a0d5c21d8c7bbc67c9d60bf9`. Its QEMU smoke used the default VGA device; the current shared qualifier tests default VGA and Virtio-VGA. QEMU 11.1.2/KVM with `vmware-svga` stalls in early udev when `vmwgfx` loads. The source includes the VMSVGA fallback, which Alpha 12 predates; direct VirtualBox boot remains unqualified. Beta 0.1 is the next planned system milestone; physical hardware, network, audio, and other P5 boundaries remain outside the release claim.

## Build validation

A successful image build is not the release criterion. The resulting ISO requires:

1. checksum generation;
2. SquashFS content validation;
3. a VM boot and installation smoke test;
4. recovery-TTY verification;
5. network, audio, D-Bus, portal and graphics checks;
6. an install/upgrade report before it is labelled alpha.
