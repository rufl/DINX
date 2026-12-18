<h1 align="center">
  <img src="design/brand/dinx-linux-logo.svg" alt="DINX Linux logo" width="420">
</h1>

<p align="center">
  <strong>Artix Linux + dinit, with a lean, simple, easy-to-use Wayland desktop.</strong><br>
  A public alpha for testing the base system, its limits and the installation path — without hiding what is unfinished.
</p>

<p align="center">
  🌐 <strong>English</strong> ·
  <a href="README.md"><strong>Leia em Português (Brasil)</strong></a> — the main page is in Portuguese; click to open it.
</p>

<p align="center">
  <a href="https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso"><img alt="Download latest alpha ISO" src="https://img.shields.io/badge/download-latest%20alpha%20ISO-ef3340?logo=linux&amp;logoColor=white"></a>
  <a href="https://github.com/rufl/DINX/releases"><img alt="Latest alpha release" src="https://img.shields.io/github/v/release/rufl/DINX?include_prereleases&amp;sort=semver&amp;label=alpha&amp;color=38bdf8"></a>
  <a href="https://github.com/rufl/DINX/actions/workflows/p0-iso.yml"><img alt="P0 validation status" src="https://github.com/rufl/DINX/actions/workflows/p0-iso.yml/badge.svg?branch=main"></a>
  <a href="docs/licensing.md"><img alt="REUSE 3.3 compliant" src="https://img.shields.io/badge/REUSE-3.3%20compliant-22c55e"></a>
  <a href="LICENSE"><img alt="Apache 2.0 license" src="https://img.shields.io/github/license/rufl/DINX?color=22c55e"></a>
</p>

> **Public alpha software.** Back up your data before testing. The live ISO and installer are experimental; a successful boot is not full hardware qualification. Initial manual live-boot evidence is recorded for an Intel N4000 notebook, HP Pavilion dm1 and Lenovo Core Ultra 9 285H/Intel Arc 140 notebook.

## Start here

| If you want to… | Go to |
|---|---|
| Download the latest direct ISO (Alpha 0.17) | [Direct ISO](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) · [SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512) · [Alpha 0.17 release](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.17) · [All releases](https://github.com/rufl/DINX/releases) |
| Verify and install the ISO | [Installation guide](docs/install.md) |
| See what CI actually proved | [P0 build status](docs/p0-build.md) |
| Understand compatibility and limits | [Compatibility](docs/compatibility.md) · [Roadmap](docs/roadmap.md) |
| Read the release process | [Alpha release](docs/release.md) |
| Check licensing and REUSE coverage | [Licensing](docs/licensing.md) |
| Read in Portuguese | [README em Português](README.md) |

## Official branches

| Branch | Role |
|---|---|
| [`main`](https://github.com/rufl/DINX/tree/main) | Linux distribution: ISO, packages, desktop, qualification and releases |
| [`feat/bsd`](https://github.com/rufl/DINX/tree/feat/bsd) | DINX FreeBSD variant (no CEF/EuroOffice; office via native apps/browser) |
| [`office`](https://github.com/rufl/DINX/tree/office) | EuroOffice pipeline: lean upstream repack, `eurooffice/v*` release publication |
| [`themes`](https://github.com/rufl/DINX/tree/themes) | Theme ports (Skeuos/Orchis) to the DINX GTK theme format |
| [`tools`](https://github.com/rufl/DINX/tree/tools) | Auxiliary build, qualification and launcher tooling |

`main` keeps the `office` branch release pipeline available, but generic `main` ISO builds do not stage or copy the EuroOffice/CEF payload; branches are not merged into each other without review.

## In brief

DINX is an Artix distribution for a small, legible and controllable desktop session:

- **Artix Linux + dinit** as the base, without replacing the init system with systemd;
- **RediWM** as the all-in-one Zig Wayland compositor and desktop shell (panel, start menu with the DINX emblem, built-in `rediwm-files` file manager, settings, system monitor, text editor, PDF viewer and media player), started directly over dinit; `greetd` uses `dinx-greeter` (with `pt-BR`, `pt-PT` and `es` translations) for login;
- **Ptyxis** as the terminal, alongside **btop**, **htop**, **top**, **nvtop**, **glances** and **fastfetch**;
- **TuxManager**, **Octopi**, **Shelly** and **Paru** for dinit services, hardware, drivers, kernels and package management;
- **Calamares** for experimental installation, **GParted** for separate partition editing, **Pori** for persistent disks and mounts through dinit, and **7-Zip** for archive management;
- **Firefox** (with `pt-BR` language pack), **Ladybird** (alternative browser), **Ibis Office** (dark mode), **Tauridium**, **DucksDrive** and **Por-AI** for web, office, cloud sync and AI chat;
- **Godot**, **Vengi VoxEdit**, **BeeModel**, **OxyBrush**, **Paint.software**, **Pixelorama**, **Greycard**, **Venturi**, **WaveEdit**, **Altered Audio Editor**, **Qtractor**, **Mydia**, **Top Player**, **Rufin**, **Dintor** (default text editor), **Video Trimmer** and **Patchy** for 2D/3D/voxel/audio/video creation, editing and media;
- **Tailscale + KTailctl** (dinit service disabled by default) for on-demand mesh VPN and **RustDesk** for remote desktop;
- the kernel **ntfs3** module for NTFS read/write support in the live ISO and installed system;
- **Mesa/RADV and graphics:** QEMU qualification plus initial manual live-boot smoke on Intel N4000, AMD E-350/HP dm1 and Intel Arc 140/Lenovo hardware; automatic graphics-profile detection covers VMs without a dedicated GPU, while direct VirtualBox boot still needs formal qualification. See the [install guide](docs/install.md);
- **DINX Gaming** keeps its manual launcher hidden; the gaming stack (Gamescope, Steam, GameMode, MangoHud, 32-bit) is opt-in after installation.
### Current main ISO roster

The current `main` live/installed roster includes:

- **Desktop and terminal:** RediWM built-in shell, Ptyxis, btop, htop, nvtop, MoreWaita icons;
- **System and storage:** Calamares, GParted, Pori, Octopi, Shelly, firewall-config, pavucontrol-qt, 7-Zip, elementary Calculator;
- **Web and connectivity:** LibreWolf, Free Download Manager, Faro, TailRemote, DeskVNCViewer, qBittorrent, LocalSend, Tailscale;
- **Creation and media:** Godot, Pixelorama, BeeModel, OxyBrush, Arandu, Notepad Studio, Flameshot, Audacity, Paint.software, Inkscape, Krita, Patchy, DucksDrive, Tauridium, Pi, Top Player, Por-AI;
- **Flatpak roster:** Sessions (`com.pojtinger.felicitas.Sessions`) and Video Trimmer (`org.gnome.gitlab.YaLTeR.VideoTrimmer`).

QTerminal, Qhostty, Deetty, Ghostty, alternate calculator apps, lxqt-archiver, Swayimg, WIZP/WIZP-lite and CEF are not part of the generic ISO roster.


`dinx-doctor` produces a read-only report of the session, dinit, storage/display paths and DINX packages. It does not start services, mount devices, perform package transactions or access the network. Set `DINX_DOCTOR_QUERY_DINIT=1` only when you also want it to query the user dinit socket. The `scripts/check_dinx_doctor.sh` and `scripts/smoke_dinx_doctor.sh` contracts enforce this boundary.

## Session stack (Alpha 0.17 / `feat/next`)

**RediWM** is the default Wayland desktop for both live and installed sessions (`dinx-rediwm.desktop`), with `dinx-greeter` through `greetd` (no systemd, `systemctl` or UWSM). Retired shell and desktop components (`redbean`, `dinx-dock`, `pcmanfm-qt`, `deetty`, `dinitui`, `dinxpanel`, `eurooffice`, `losslesscut`, `audionaut`, `omp`, `unityhub`) were removed or disabled from the base ISO to keep the image lean and cohesive (`132/145` rootfs packages).

## Current state

| Item | Status |
|---|---|
| Direct ISO (rolling alias) | [`dinx-latest-x86_64.iso`](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) (Alpha 0.17), with [SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512) |
| Latest release | [Alpha 0.17 (`v0.1.0-alpha.17`)](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.17): **RediWM** primary desktop, **Qhostty**, **Godot**, **Vengi VoxEdit**, **htop**, **Tailscale + KTailctl**, `pt-BR`/`pt-PT`/`es` localization, and full Wayland/VM runtime fixes |
| Previous releases | [Alpha 0.16](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.16), [Alpha 0.15](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.15) and [Alpha 0.14](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.14) |
| Base | Artix Linux x86_64 with dinit |
| Next milestone | System Beta 0.1: planned, not released, and undated |
| Gaming qualification | Separate P5 track; not complete |

## RediWM — compositor and session shell

**RediWM** is an all-in-one Wayland compositor and desktop shell written in Zig on `wlroots 0.20`, unifying the panel, start menu (branded with the DINX `D` emblem), file manager (`rediwm-files` as the default `inode/directory` handler), settings, system monitor, text editor, PDF viewer and media player into a single lightweight stack. `dinx-rediwm-session` automatically applies `WLR_RENDERER=gles2`, UTF-8 locale fallback (`C.UTF-8`), `GSK_RENDERER=cairo`, `QT_QUICK_CONTROLS_STYLE=Fusion`, and VM software rendering (`LIBGL_ALWAYS_SOFTWARE=1`, `WEBKIT_DISABLE_DMABUF_RENDERER=1`).

The [GitHub release-asset limit](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) is **2 GiB** (`2,147,483,648` bytes). ISOs above it use the split delivery (`.iso.part-*` + `.iso.parts.json`); the rolling direct-ISO alias only advances when a release qualifies with a single image below the limit. [Full criteria in the roadmap](docs/roadmap.md).

## Quick install

1. Download the [latest direct ISO](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) and its [SHA-512 file](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512).
2. In the same directory, verify the file:

   ```bash
   sha512sum -c dinx-latest-x86_64.iso.sha512
   ```

3. Write the verified ISO to the whole USB device — not a partition — and boot in UEFI mode.
4. The live image opens directly in `RediWM (DINX)`; it does not request a username or password. Installed login uses `dinx-greeter` and Calamares autologin remains disabled.

Read the [installation guide](docs/install.md) before touching a disk. Windows Fast Startup and hibernation must be disabled before mounting a shared NTFS volume.

## Automation

Five independent, concurrency-controlled automations (details in [Automation](docs/automation.md)):

- **Upstream prefetch** (`upstream-cache-prefetch.yml`, 04:17/16:17 UTC): verified delta cache of Artix packages;
- **Source refresh** (`upstream-package-refresh.yml`, 03:17 UTC): checksum-pinned updates (SHA-256 64 hex / BLAKE2b 128 hex) opened as PRs;
- **Dependency audit** (`security-scan.yml`, 01:17 UTC + PR/push): SPDX SBOM + Grype/Trivy/OSV;
- **Nightly ISO** (`p0-iso.yml`, 02:17 UTC): build + P0 gates + QEMU boot + disposable installation;
- **EuroOffice refresh** (`eurooffice-refresh.yml`, every 3 days): maintains optional office-branch artifacts and verifies `SHA256SUMS`; generic `main` ISO builds do not stage the CEF payload.

## Evidence and limits

| Current qualification covers | Not claimed yet |
|---|---|
| x86_64 boot and graphical payload in QEMU, plus initial manual live-boot smoke on three notebooks | Full physical hardware matrix, installation and long-run device health |
| Calamares BIOS/UEFI/Btrfs partition contracts | Secure Boot |
| Disposable BIOS/UEFI installation, dinit first boot and recovery TTY | Authenticated Steam, commercial game, controller and PipeWire audio |
| Compact ISO, checksums, metadata, attestation and signed repository | Suspend/resume, GPU recovery and installed-ISO upgrade/rollback |

## REUSE and licensing

**This repository is compliant with the [REUSE Specification 3.3](https://reuse.software/).** `reuse lint` passes with no errors: every file carries SPDX copyright and license information (`REUSE.toml` + texts in `LICENSES/`). DINX-owned entries are Apache-2.0; upstream components keep their own licenses (MIT, GPL-3.0-only, OFL-1.1-no-RFN, among others) declared per file.

- [Licensing and REUSE](docs/licensing.md)
- [GitHub source](https://github.com/rufl/DINX) · [Issues](https://github.com/rufl/DINX/issues) · [Releases](https://github.com/rufl/DINX/releases)
- [Validation workflow](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml)

## Documentation

- [Architecture](docs/architecture.md)
- [Installation guide](docs/install.md)
- [DINX compatibility](docs/compatibility.md)
- [P0 build status](docs/p0-build.md)
- [Roadmap](docs/roadmap.md)
- [Release process](docs/release.md)
- [Hardware qualification](docs/alpha7-qualification.md)
- [ISO foundation](distro/iso/README.md)
- [Security model](docs/security-model.md)
- [Package, security and ISO automation](docs/automation.md)
- [Licensing and REUSE](docs/licensing.md)
- [Changelog](CHANGELOG.md)
