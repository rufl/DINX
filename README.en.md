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
| Download the latest direct ISO (Alpha 22) | [Direct ISO](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) · [SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512) · [Alpha 22 release](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22) · [All releases](https://github.com/rufl/DINX/releases) |
| Verify and install the ISO | [Installation guide](docs/install.md) |
| Start using the desktop | [Getting started](docs/getting-started.md) |
| See what CI actually proved | [P0 build status](docs/p0-build.md) |
| Understand compatibility and limits | [Compatibility](docs/compatibility.md) · [Roadmap](docs/roadmap.md) |
| Check known issues and recovery | [Alpha 22 known issues](docs/known-issues-alpha-22.md) · [Troubleshooting](docs/troubleshooting.md) |
| Read the release process | [Alpha release](docs/release.md) |
| Contribute | [Contributor guide](CONTRIBUTING.md) |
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
- **RediWM** as the all-in-one Zig Wayland compositor and desktop shell (panel, start menu with the DINX emblem, settings, system monitor, text editor and PDF viewer), started directly over dinit; **RediWM Files** is the default file manager; `rediwm-dm` uses the built-in RediWM greeter for login;
- **RediTerm** as the terminal, alongside **btop**, **htop**, **top**, **nvtop**, **glances** and **fastfetch**;
- **TuxManager**, **Octopi**, **Atlas** and **Paru** for dinit services, hardware, drivers, kernels and package management;
- **Calamares** for experimental installation, **GParted** for separate partition editing, **Pori** for persistent disks and mounts through dinit, and **7-Zip CLI and 7zipl GUI** for archive management;
- **LibreWolf**, **Ladybird** (alternative browser), **Ibis Office** (dark mode), **Atrium** and **Por-AI** for web, office, messaging and AI chat;
- **Godot**, **Vengi VoxEdit**, **BeeModel**, **OxyBrush**, **Paint.software**, **Pixelorama**, **Greycard**, **Venturi**, **Altered Audio Editor**, **Qtractor**, **Mydia**, **Rufin**, **Dintor** (default text editor), **Amberol**, **Cine**, **Kdenlive**, **Video Trimmer** and **Patchy** for 2D/3D/voxel/audio/video creation, editing and media;
- Tailscale and its remote-access front ends are not preinstalled;
- the kernel **ntfs3** module for NTFS read/write support in the live ISO and installed system;
- **Mesa/RADV and graphics:** QEMU qualification plus initial manual live-boot smoke on Intel N4000, AMD E-350/HP dm1 and Intel Arc 140/Lenovo hardware; automatic graphics-profile detection covers VMs without a dedicated GPU, while direct VirtualBox boot still needs formal qualification. See the [install guide](docs/install.md);
- **DINX Gaming** keeps its manual launcher hidden; the gaming stack (Gamescope, Steam, GameMode, MangoHud, 32-bit) is opt-in after installation.
### Current main ISO roster

The current `main` live/installed roster includes:

- **Desktop and terminal:** RediWM built-in shell, RediWM Files, RediTerm, btop, htop, nvtop, MoreWaita icons with Adwaita fallback;
- **System and storage:** Calamares, GParted, Pori, Octopi, Atlas, Firewalld, 7-Zip CLI and 7zipl GUI;
- **Web and connectivity:** LibreWolf, qBittorrent, LocalSend GTK, HopToDesk, Atrium;
- **Creation and media:** Godot, Craft Launcher, Pixelorama, BeeModel, OxyBrush, Arandu, Notepad Studio, Open Audio Editor, Tinycorder, Greycard, Paint.software, Inkscape, Krita, Kdenlive, Amberol, Cine, Patchy, native PiG, Pragtical, Por-AI, FormPortal;
- **Normal packages:** Amberol, Cine, Kdenlive, Sessions and Video Trimmer. Pragtical and PiG are present in the ISO; interactive use is not yet qualified, and no Pragtical–PiG–Dintor integration plugin is shipped.

QTerminal, Qhostty, Deetty, Ghostty, alternate calculator apps, lxqt-archiver, Swayimg, WIZP/WIZP-lite and CEF are not part of the generic ISO roster.


`dinx-doctor` produces a read-only report of the session, dinit, storage/display paths and DINX packages. It does not start services, mount devices, perform package transactions or access the network. Set `DINX_DOCTOR_QUERY_DINIT=1` only when you also want it to query the user dinit socket. The `scripts/check_dinx_doctor.sh` and `scripts/smoke_dinx_doctor.sh` contracts enforce this boundary.

## Session stack (Alpha 22 / `main`)

**RediWM** is the default Wayland desktop for both live and installed sessions (`dinx-rediwm.desktop`), with the built-in RediWM greeter through `rediwm-dm` (no systemd, `systemctl` or UWSM). RediWM Files (`rediwm-files`, `rediwm-files.desktop`) is the default file manager and RediTerm (`rediwm-terminal`, `rediwm-terminal.desktop`) is the default terminal. Both are bundled with RediWM.

## Current state

| Item | Status |
|---|---|
| Direct ISO | [`dinx-0.1.0-alpha.22-x86_64.iso`](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso), with [SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512) |
| Latest release | [Alpha 22 (`v0.1.0-alpha.22`)](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22): direct ISO, verified checksums, attestations, Pragtical and native PiG; app workflows and VirtualBox remain unverified |
| Previous release | [Alpha 21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) (historical) |
| Base | Artix Linux x86_64 with dinit |
| Next milestone | System Beta 0.1: planned, not released, and undated |
| Gaming qualification | Separate P5 track; not complete |

## RediWM — compositor and session shell

**RediWM** is an all-in-one Wayland compositor and desktop shell written in Zig on `wlroots 0.20`, unifying the panel, start menu (branded with the DINX `D` emblem), RediWM Files as the default `inode/directory` file manager, RediTerm, settings, system monitor, text editor and PDF viewer into a single lightweight stack. `dinx-rediwm-session` automatically applies `WLR_RENDERER=gles2`, UTF-8 locale fallback (`C.UTF-8`), `GSK_RENDERER=cairo`, `QT_QUICK_CONTROLS_STYLE=Fusion`, and VM software rendering (`LIBGL_ALWAYS_SOFTWARE=1`, `WEBKIT_DISABLE_DMABUF_RENDERER=1`).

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
- [Getting started](docs/getting-started.md)
- [Alpha 22 known issues](docs/known-issues-alpha-22.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Contributing](CONTRIBUTING.md)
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
