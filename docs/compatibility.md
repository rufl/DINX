# DINX compatibility contract

[English](compatibility.md) · [Português (Brasil)](pt-BR/compatibility.md)

DINX applications integrate through standard XDG metadata, Wayland protocols, D-Bus, PipeWire and dinit boundaries. The base session does not require shell-private IPC, systemd, uwsm or a shell service to be usable.

## Level 1 — direct integration

Required for the base ISO:

- RediTerm (`rediwm-terminal`) is the default terminal. RediWM Files (`rediwm-files`) is the default file manager and `inode/directory` handler.
- LibreWolf is the default HTML, XHTML, HTTP and HTTPS handler.
- 7zipl provides archive open/create/extract actions through 7-Zip; GParted owns standalone partition editing.
- Firewalld is available for on-demand administration; it is not enabled as a boot service by default. The DINX boot-services nftables ruleset remains a separate baseline.
- Pori discovers block devices through UDisks2 and persists user mounts through dinit services under `/etc/dinit.d`.
- Keyboard navigation and XDG configuration/data locations remain usable without a private shell integration.

## Level 2 — visual and session integration

The static DINX theme contract is the source of truth:

- palette: `/usr/share/dinx/theme/DINX.json`;
- user color choice: `DINTOR_THEME=prefer-light`;
- Qt6ct colors: `~/.config/qt6ct/colors/DINX.conf`;
- Theme selection: the RediWM first-run flow saves the appearance choice in `~/.config/dinx/appearance.json`; the session synchronizer applies the DINX palette and GTK/Qt settings while preserving unrelated toolkit settings.
- fixed-width text: Noto Sans Mono 10 from the same subset where the application requires it;
- GUI bridges: DINX surface, control, hover, primary and error states with Adwaita icons where available; MoreWaita is the default desktop icon theme and falls back to Adwaita.

`DINTOR_THEME=prefer-light` selects the packaged light editor scheme; other values use the DINX dark scheme. Dintor does not parse private shell files and remains functional when the variable is unset.

Calamares and GRUB consume static DINX bridges because they run before or outside toolkit-specific application state. RediWM owns the desktop shell, terminal and file-manager surfaces; GTK and Qt applications use the shared DINX theme contracts. `scripts/check_dinx_theme.sh` and `scripts/check-iso-content.sh` validate the theme and ISO payload.

## DinitUI service-manager contract

DinitUI is the DINX frontend for dinit, not a systemd compatibility layer. It discovers loaded services and description files, displays status and buffered logs, and exposes lifecycle, dependencies, environment, signals and daemon actions through validated `dinitctl` argv. It never interpolates user text into a shell command.

User scope uses `dinitctl --user`. System scope uses `dinitctl --system` and retries through `pkexec` only after an explicit authorization failure. `normal`, `lite`, `gaming` and user-defined profiles persist at `~/.config/dinx/dinitui/profiles.conf`; `lite` disables only optional Bluetooth, while `gaming` enables Bluetooth for controllers and preserves firewall/process-policy services. The standalone gaming launcher enters and restores the profile explicitly.

## Display integration

RediWM negotiates `xdg-decoration` with clients: GTK, Qt and Godot/libdecor render their own themed titlebars and buttons, and server-decorated windows are not decorated twice. The shipped GTK defaults carry `gtk-decoration-layout=:minimize,maximize,close`.

The ISO includes Mesa, Vulkan drivers for Intel and Radeon, and common vendor firmware packages. These provide a broad baseline, not a guarantee of acceleration or device support. Wi-Fi, Bluetooth, audio, suspend/resume and brightness remain hardware-dependent; see the qualification evidence below.

## RediWM session contract

RediWM is the compositor, window manager and built-in shell (panel, menu, desktop surface, RediTerm terminal and RediWM Files file manager). `dinx-rediwm-session` detects the graphics profile, applies the shared renderer policy, selects the seat backend and execs RediWM; `dinx-rediwm-session-ready` then starts the PolicyKit agent and first-run wizard on the ready Wayland display without supervising the session. The optional BC-250 control-center daemon starts only when its separately installed signed package is present.

- RediWM is the base (and only) user session.
- The live ISO autologins through `rediwm-dm` (`autologin_user = dinx` in the live overlay); installed systems log in through the built-in RediWM greeter presented by `rediwm-dm` on VT7.
- The first-run wizard saves the appearance choice in `~/.config/dinx/appearance.json` and the synchronizer reapplies it at login.
- First-run and PolicyKit-agent failures are logged and non-fatal instead of leaving a blank desktop.
- The session uses seatd/libseat and requires no systemd, systemctl, uwsm or user units.

- RediWM owns idle blanking and locking internally; `brightnessctl` supplies fixed 5-percent brightness steps.

## Gaming boundary

DINX Gaming is a hidden manual launcher, not a selectable user session. The ISO includes the launcher/desktop entry, but the Gamescope/Steam binaries and 32-bit libraries belong to the optional Artix `gaming` group, not the base profile. Base 64-bit RADV/Vulkan stays installed. The launcher checks Gamescope and Steam before changing the Dinit profile; missing-package fixtures verify that the transition does not occur. Real DRM output and authenticated gaming remain outside the qualification claim.

## Initial physical boot evidence

The following manual live-ISO smoke results are recorded from the current image:

| Machine | Reported hardware | Result |
|---|---|---|
| Intel N4000 notebook | Intel N4000 platform | Booted into a usable RediWM desktop |
| HP Pavilion dm1 | AMD E-350 graphics | Booted into a usable RediWM desktop |
| Lenovo notebook | Intel Core Ultra 9 285H, Intel Arc 140, 24 GB RAM | Booted into a usable RediWM desktop |

This evidence covers boot and basic desktop usability only. It does not claim successful installation, networking, audio, suspend/resume, brightness, GPU recovery or package updates. Device and product identifiers are intentionally not recorded.

## Compatibility test matrix

| Area | Acceptance check |
| --- | --- |
| Terminal discovery | RediTerm is the default terminal and opens from the RediWM shell |
| Desktop metadata | `.desktop` entries are valid and discoverable |
| Optional desktop app launch | Gapless inherits the active Wayland session; firewall-config opens the Firewalld manager; Bluetooth Manager explains missing daemon/controller instead of failing silently (VirtualBox needs USB Bluetooth passthrough) |
| Launch arguments | file, line and working-directory behavior is deterministic |
| Theme contract | static DINX palette, system-wide GTK 3/4 dark defaults, session GTK dark selection, Qt6ct DINX palette, and GTK 3/4 fallback titlebar controls are configured |
| Greeter/installer/boot | RediWM greeter via rediwm-dm, Calamares and GRUB expose DINX surface, text, selection and focus states |
| Browser default | LibreWolf handles HTML/XHTML/HTTP/HTTPS by default |
| Storage and files | Pori dinit persistence, RediWM Files directory handling, 7-Zip archive actions and GParted partition editing are present |
| Desktop layout | RediWM owns the only user session and provides the panel, menu and desktop surface; window layout is user-configurable in RediWM's TOML configuration |

| VM graphics | The full P0 gate tests the live desktop on default VGA and QEMU Virtio-VGA. QEMU 11.1.2/KVM's `vmware-svga` path stalls in early udev with `vmwgfx` loaded and is not a reliable VirtualBox proxy; direct VirtualBox VMSVGA boot remains unqualified. |
| Window chrome | Session smoke verifies the negotiated xdg-decoration policy, Firefox/Gecko system decorations, the fixed `:minimize,maximize,close` GTK decoration layout and the saved DINX appearance |
| Session safety | idle lock, suspend lock, explicit lock and brightness actions use fixed paths |
| Display configuration | RediWM owns output configuration internally; no external display daemon is shipped |
| ZLS | Optional package; when installed, Dintor finds the matching Zig standard library without a full compiler |
| Package management | pacman, Atlas, paru and Topgrade use Artix configuration and remain user-invoked |
| Firewall | Firewalld and firewall-config are included for on-demand administration; the base profile does not enable a `firewalld-dinit` boot service |
| DinitUI | service discovery and control use validated dinitctl argv with scoped pkexec fallback |
| Gaming | hidden launcher retained, optional package group excluded from base, missing Gamescope/Steam fail before profile changes; real gaming remains unqualified |
| Failure isolation | unavailable optional helpers or D-Bus endpoints produce visible failure without shell-dependent startup |
| Keyboard access | primary actions work without pointer input |

## Release gates

`scripts/check_dinitui.sh`, `scripts/check_rediwm.sh`, `scripts/check_dinx_theme.sh`, `scripts/smoke_dinx_session_bus.sh` and `scripts/check-iso-content.sh` verify service, session and ISO contracts. The P0 workflow remains the release gate for package creation, ISO assembly, QEMU boot, Calamares installation, recovery TTY, attestation and publication.
