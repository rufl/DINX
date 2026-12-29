# P0 build status

[English](p0-build.md) · [Português (Brasil)](pt-BR/p0-build.md)

## Splay rootfs P0 checkpoint (2026-12-29)

[PR #173](https://github.com/rufl/DINX/pull/173) added native FaderFrame, localized the Atlas-PM greeting, improved Calamares checkbox visibility and verified signed pacman clients. [PR #174](https://github.com/rufl/DINX/pull/174) localized RediWM lock/login dates; [PR #175](https://github.com/rufl/DINX/pull/175) repaired the Blender source fallback. [PR #176](https://github.com/rufl/DINX/pull/176) added the pinned native Splay 0.2.0 package to both live and installed rootfs profiles. The push-triggered [P0 #52535609114](https://github.com/rufl/DINX/actions/runs/52535609114) **passed** on `main` commit `754ac3725a57ca944b541fa5fd9587e67c1f5f4b`. Its [artifact](https://github.com/rufl/DINX/actions/runs/52535609114/artifacts/18152958989) was retrieved: `dinx-dinit-20261229-x86_64.iso` is 2,084,274,176 bytes (63,209,472 bytes below 2 GiB), SHA-512 `a8b8ecfeef6c21ef14157f891ff4399f85617212c733ce55b9ea011376e9483fa78e295612f350efb30d757f8d5fa9d902706021643a6aebe3436370dd2519e1`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, exact run/commit and signed repository inputs. P0 passed the ISO payload and budget gates, QEMU VGA/Virtio-VGA boot and disposable BIOS/UEFI install/recovery qualification. The [signed package publication #52535609066](https://github.com/rufl/DINX/actions/runs/52535609066) passed at the same commit; `dinx-packages-latest` contains `splay-0.2.0-1-x86_64.pkg.tar.zst` and its signature. This is a qualified workflow artifact, not a tagged ISO release; QEMU qualification does not prove VirtualBox operation.

## Translation P0 checkpoint (2026-12-29)

[PR #167](https://github.com/rufl/DINX/pull/167) completed the pt-BR, pt-PT and Spanish UI catalogs for Atlas, Pori and RediWM, including Clock's regional date/time formatting; [PRs #168](https://github.com/rufl/DINX/pull/168), [#169](https://github.com/rufl/DINX/pull/169), [#170](https://github.com/rufl/DINX/pull/170) and [#171](https://github.com/rufl/DINX/pull/171) fixed the P0 gettext and Artix package-time locale-test prerequisites. The push-triggered runs [#52376829425](https://github.com/rufl/DINX/actions/runs/52376829425), [#52463399612](https://github.com/rufl/DINX/actions/runs/52463399612), [#52470906138](https://github.com/rufl/DINX/actions/runs/52470906138) and [#52475008922](https://github.com/rufl/DINX/actions/runs/52475008922) failed before ISO assembly; their diagnostics identified missing gettext, upstream animation tests incompatible with DINX's low-performance defaults, and Artix's precompiled-only locale package. No failed-run ISO was qualified.

The canonical push-triggered [P0 #52480712122](https://github.com/rufl/DINX/actions/runs/52480712122) **passed** on `main` commit `bb0be2a93bd70f0e9bea2792ed24afb5730e1437`. Its [artifact](https://github.com/rufl/DINX/actions/runs/52480712122/artifacts/18130421818) was retrieved: `dinx-dinit-20261229-x86_64.iso` is 2,027,892,736 bytes (119,590,912 bytes below 2 GiB), SHA-512 `7009dca1bbecdd58e4f9a890c993b4be75b8caff0f3cdd41a1cf7f1267338efadd4a9d9f963d76368a206f5b3eb255caf5c2cfec8fdb7370b465219570d1771a`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, exact run/commit and source/repository inputs. P0 passed ISO content and budgets, signed package updates, QEMU VGA/Virtio-VGA live boots, hybrid-MBR boot, BIOS/UEFI installed-disk boots, desktop and recovery-TTY checks, SBOM and provenance attestation. These are QEMU tests, not VirtualBox or a full Calamares GUI installation. This ISO is a workflow artifact, **not** a new published alpha release; native speaker review of the revised pt-PT copy remains outstanding.

## Current tagged Alpha 22 checkpoint (2026-12-28)

[Release workflow #52333371027](https://github.com/rufl/DINX/actions/runs/52333371027) succeeded for [v0.1.0-alpha.22](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22) at tag/source commit `d62120e1c462958ad4888892eb77e11014b558e4`. The [published direct ISO](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) is 2,027,241,472 bytes (120,242,176 below 2 GiB), SHA-512 `af81d180b3ae66b1baea21a121f93f350f019fced1eb54fad150441360b9c3bbffd8a74650ab548b7710cd11f24e76d20b80c9bad95c0b892fefbbcc481c47ba`. The downloaded ISO and [checksum file](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512) passed `sha512sum -c`, build-metadata verification and `SHA256SUMS`. The build, release publication, persistent signing, QEMU VGA/Virtio-VGA, disposable BIOS/UEFI installations, recovery, SBOM and provenance passed. The rootfs SBOM includes `pig 0.9.6-1` and `pragtical 3.16.0-1`, with no `pi`, `nodejs` or `npm`. The direct `alpha-latest` ISO's SHA-256 matches the versioned ISO, its SHA-512 file matches, and outdated alias assets were removed. Interactive app use and direct VirtualBox remain unverified; no Pragtical–PiG–Dintor integration plugin ships. The earlier `a16860417343e14f49b05bbbf13ed74ce630a178` main P0 artifact below is a separate build, not byte-identical to this tagged release.

## Selected implementation

DINX uses Artix's current `artools`/`buildiso` flow with a repository-local `profile.yaml` under `distro/iso/iso-profiles/dinx`. This keeps dinit service package selection in the Artix-supported path and avoids inventing a second ISO builder.

The entry points are:

- `scripts/check-iso-host.sh` — prerequisite probe;
- `scripts/build-iso.sh` — root-aware build wrapper;
- `scripts/prepare_first_party_apps.sh` — deterministic archive generator for the pinned upstream source that supplies Deetty and Dintor;
- `scripts/check_first_party_apps.sh` — first-party source, package and profile contract check;
- `scripts/check_build_metadata.sh` — validates builder provenance, package snapshots, builder pacman-configuration hashes, source checksums and the emitted ISO digest; CI binds metadata to a prebuild full-tree snapshot plus a separate tracked-diff digest, allowing generated untracked build artifacts without masking tracked-source changes;
- `scripts/check_dinx_package_repository.sh` — verifies repository snapshot metadata, package/database signatures, key fingerprint and duplicate archive paths;
- `scripts/smoke_dinx_update.sh` — real signed pacman install/update/downgrade transaction against disposable roots;
- `scripts/check_dinx_release_preflight.sh` — stable-channel, persistent-key and GitHub release-asset preflight;
- `scripts/check_dinx_package_provenance.sh` — requires pinned source checksums or explicit local/staged package contracts for every DINX PKGBUILD;
- `scripts/check_dinx_feature_groups.sh` — validates the Mocaccino-inspired feature-group manifest against the Artix profile;
- `scripts/check_wizp_package.sh` — staged self-contained WIZP/CEF package, desktop entry, icon and text-file argument contract;
- `scripts/check_dinxpanel.sh` — DINXPanel control-center, fixed GPU bridge and safe kernel-installer contract;
- `scripts/check_gaming.sh` — hidden manual launcher, optional package-group boundary, base Vulkan retention, and ISO payload exclusions;
- `scripts/check_alpha7_hardware_report.sh` and `scripts/check_dinx_hardware_evidence.sh` — the hardware-report schema retains the Alpha 7 name for compatibility; the checks cover BC250 detection, manual boundaries and release evidence;
- `docs/alpha7-qualification.md` — three-machine hardware evidence matrix and manual qualification boundary; the Alpha 12-named report utility and earlier boot observations are historical, not Alpha 22 hardware qualification;
- `scripts/check_dinx_budget.sh` and `scripts/measure_dinx_session.sh` — payload/startup/native-binary/boot-window/ISO ceilings and runtime RSS/CPU observation;
- `scripts/gaming_p5_qualification.sh` — fixture session return, signal-time process-group cleanup/profile restoration and real headless Gamescope launch/exit qualification;
- `scripts/deetty_p2_qualification.sh` — deterministic ReleaseSafe P2 matrix for allocator/fairness, PTY/session continuity, ncurses and system TUIs;
- `scripts/dintor_p3_qualification.sh` — deterministic P3 matrix for Dintor core/index/workers/state/tasks, a builder-only real `clangd` protocol fixture, native GTK/X11 dark/light smoke and Git status/diff;
- `scripts/smoke-iso.sh` — QEMU boot probe;
- `scripts/smoke-install.sh` — disposable-disk persistent-install and recovery-TTY smoke;
- `scripts/check-installed-grub.sh` and `scripts/test_installed_grub.py` — validate that generated installation-test Linux entries use the target kernel and root UUID, rejecting runner boot entries without generating an ISO. The disposable target uses a private `/run`, disables os-prober and selects entry zero; a missing target entry fails instead of being replaced by a synthetic BIOS configuration.
- `scripts/dinitui_dinit_qualification.sh` — real temporary Dinit daemon, service lifecycle and GTK smoke;
- `scripts/smoke_calamares_startup.sh` — bounded Calamares startup smoke against the shipped configuration;
- `.github/workflows/p0-iso.yml` — remote build in an Artix container;
- `.github/workflows/release.yml` — tagged pre-release publication and Windows QEMU package assembly;
- `distro/packages/deetty/PKGBUILD` — native Zig package that installs Deetty and Dintor from the pinned upstream source, which carries the DINX identity and qualification integration;
- `distro/packages/deetty/source.env` — immutable Deetty/Dintor source revision and archive checksum;
- `distro/iso/iso-profiles/dinx/root-overlay/etc/rediwm/dm.conf` — checked-in rediwm-dm configuration; it presents the built-in RediWM greeter on VT7 without systemd or UWSM;
- `distro/packages/wizp/PKGBUILD` — package boundary for the exact self-contained WIZP Linux directory; it requires `WIZP_PACKAGE_DIR` instead of rebuilding an unpinned source tree.
- `distro/iso/iso-profiles/dinx/feature-groups.json` — foundation, desktop, gaming, hardware and optional package-group metadata; optional groups are outside the base ISO.

## Remote build

The separate `DINX contracts` workflow runs static/fixture checks and REUSE lint on every pull request and push to `main`. P0 and contracts checkout `rufl/DEETTY` with `DEETTY_SOURCE_READ_TOKEN` when configured, otherwise `GITHUB_TOKEN`; the token must be able to read the source repository. Contracts skips source-dependent checks only for pull requests from external forks that cannot receive repository secrets.

### Live state and handoff

Conversation summaries and this document's history are pointers, not live CI state. Before reporting a PR/run status or dispatching/restarting P0, query GitHub:

```sh
gh pr view <number> --json state,mergedAt,mergeCommit,headRefOid,url
gh run list --workflow p0-iso.yml --branch main --limit 20 --json databaseId,status,conclusion,headSha,createdAt,url
gh run view <run-id> --json status,conclusion,headSha,event,url,updatedAt
```

After a merge, reuse a queued/in-progress push-triggered `main` run for the same workflow and commit; do not dispatch a duplicate. The P0 push trigger filters paths, so package-only changes may require one explicit `workflow_dispatch` on `main` to qualify the new commit. On failure, inspect failed-step logs and published diagnostics/screenshots before changing code; target only a failure those artifacts demonstrate.

Checkpoint, last checked live on 2026-12-28: [PR #164](https://github.com/rufl/DINX/pull/164) replaced Pi with native Go PiG 0.9.6 and removed explicit builder Node.js on `main` at `a16860417343e14f49b05bbbf13ed74ce630a178`. The canonical push-triggered [P0 #52317338181](https://github.com/rufl/DINX/actions/runs/52317338181) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52317338181/artifacts/18064495883) was retrieved: `dinx-dinit-20261228-x86_64.iso` is 2,027,237,376 bytes, 120,246,272 bytes below 2 GiB, with SHA-512 `3f0450102162cc76bd84fe86fed5dd5a368a7624e7cf52d949710ddc0a5d60f03d6939143f259832c91f4101bde5fd69dde4865c4837deff8ae9e65148fb20b0`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, exact source commit and signed repository inputs. The workflow passed ISO content/budget checks, QEMU VGA/Virtio-VGA boots, disposable BIOS/UEFI install and recovery smokes, filesystem vulnerability scan, SBOM and provenance attestation. The rootfs SBOM includes `pig 0.9.6-1` and no `pi`, `nodejs` or `npm`; Pragtical–PiG–Dintor integration remains an unbundled future plugin. Interactive PiG use and VirtualBox remained unverified. This qualified main-branch artifact was not a new tagged release: at that checkpoint, the then-published Alpha 21 ISO did not yet include Pragtical or PiG.

Checkpoint, last checked live on 2026-12-28: [PR #161](https://github.com/rufl/DINX/pull/161) added native Pragtical 3.16.0 to the rootfs on `main` at `c2c019b9030c81007fecaf28a4527861ba3f9b45`. The canonical push-triggered [P0 #52300986364](https://github.com/rufl/DINX/actions/runs/52300986364) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52300986364/artifacts/18056305317) was retrieved: `dinx-dinit-20261228-x86_64.iso` is 2,050,035,712 bytes, 97,447,936 bytes below 2 GiB, with SHA-512 `406545a5741effa3db14dc17f4068e7abeba12fda5c2a571619a441ef2831f35ff68cbd6d0abb680996869f7ba70d1bab84b6ef96f9b47421e28da8450df51e8`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, exact source commit and signed repository inputs. The workflow passed content/budget checks (134/145 rootfs packages), QEMU VGA/Virtio-VGA boots, disposable BIOS/UEFI install and recovery smokes, filesystem vulnerability scan, SBOM and provenance attestation. The build contained `rediwm-0.4.4-3`, already the latest upstream RediWM release; no source-pin change or interruption was needed. Pragtical GUI rendering and VirtualBox remained unverified. This qualified main-branch artifact was not a new tagged release: at that checkpoint, the then-published Alpha 21 ISO did not yet include Pragtical.

Historical checkpoint, checked on 2026-12-28: [PR #158](https://github.com/rufl/DINX/pull/158) added native HopToDesk 1.46.99, FormPortal 0.89.3 and Craft Launcher 0.21.3 packages plus Artix Fastfetch 2.73.1 to the rootfs on `main` at `e39b0cfd0544d4b68ab41edeb527be4529628b14`. The push-triggered [P0 #52212864573](https://github.com/rufl/DINX/actions/runs/52212864573) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52212864573/artifacts/18017239612) was retrieved: `dinx-dinit-20261228-x86_64.iso` is 2,045,747,200 bytes, 101,736,448 bytes below 2 GiB, with SHA-512 `d58e3cd6bab53fd3054563d7639c9112fa5eeb6f156f7680c219b094fb8b2a3484857b491d24bccda48ce7d698823efde138d3e56f55a5a7410ff0b6916ea534`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, exact source commit and signed repository inputs. The workflow passed ISO content/budget checks, QEMU VGA/Virtio-VGA boots, disposable BIOS/UEFI install and recovery smokes, filesystem vulnerability scan, SBOM and provenance attestation. App GUI launches and VirtualBox were unverified. The tagged [Alpha 21 release](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) was subsequently rebuilt on this commit by [run #52276579239](https://github.com/rufl/DINX/actions/runs/52276579239). Its published 2,045,747,200-byte ISO, matching SHA-512 `affaca1b38c1fc395e26dfebbdb0cbbbd76fd8e2d056efd6542d9dc351c51fbd6c34ce5b3c3a5371c3a8c67f14e282abbbdadd713ddfe538d95adbdd096074e7`, production-signed package assets, Windows launcher metadata and rolling `alpha-latest` alias then replaced the earlier wallpaper-only release downloads. That Alpha 21 ISO's checksum differed from the main P0 artifact above despite identical size.

Checkpoint, last checked live on 2026-12-28: PR #156 installed ten 1920×1080 DINX wallpapers and removed the upstream RediWM default on `main` at `220725c462a5807422093b4f854b21e50cf989d6`. The push-triggered [P0 #52197227300](https://github.com/rufl/DINX/actions/runs/52197227300) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52197227300/artifacts/18012984509) was retrieved: `dinx-dinit-20261228-x86_64.iso` is 1,981,083,648 bytes, 166,400,000 bytes below the 2 GiB GitHub release-asset limit, with SHA-512 `525302ba2e1117f5174b1b549907f83c5bf00e8de50c9a28630ad05fd791ef815e07e99c441ccb861e4dce35fc22a222b13787312db13fd50ff85940e8652474`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, source commit, repository snapshot and build metadata. ISO content checks found the wallpapers and session default in the rootfs inherited by the live image and used for installation; QEMU VGA/Virtio-VGA live-session captures visibly show `wallp1.jpg`. Budgets (129/145 rootfs packages; 1,981,083,648/2,600,000,000 bytes), signed pacman transactions, disposable BIOS/UEFI installs, SBOM and attestation passed. Installed logged-in wallpaper rendering, VirtualBox and physical hardware remain unverified. This main-branch artifact does not update the published Alpha 20 release; P0 uses an ephemeral CI signing key.

Historical checkpoint, checked on 2026-12-27: PR #154 updated 7zip 26.06, Greycard 0.15.0, Patchy 1.62, Pi 1.12.0, ibis Office 0.8.14 and OxyBrush 6.0.0 on `main` at `f9d8d39d9dc88ea8a642e7017accbae67388f523`. Package-only paths did not trigger P0; the explicitly dispatched [P0 #52178514301](https://github.com/rufl/DINX/actions/runs/52178514301) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52178514301/artifacts/18004958807) was retrieved: `dinx-dinit-20261227-x86_64.iso` is 1,977,909,248 bytes with SHA-512 `8139c1ea774a55b1ec81a1fb41ca7a6524ffbfe44c7c505ca009691a3ceacc381a40d733d7e79b7f11d3f106fb655f552179f5d8dffbd280a6026c9f3cb3a004`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, source commit, repository snapshot and build metadata. ISO content and budgets (129/145 rootfs packages; 1,977,909,248/2,600,000,000 bytes), QEMU VGA/Virtio-VGA boots, signed pacman transactions, disposable BIOS/UEFI installs, SBOM and attestation passed. This is a main-branch qualification, not an update to the published Alpha 20 release or direct VirtualBox/hardware evidence. The P0 repository uses an ephemeral CI key.

Historical checkpoint, checked on 2026-12-27: PR #152 was merged at `02442e59c85ca4011432017603dba9f0b3f7283f` after the owner authorized an administrator merge. The push-triggered [P0 #52151562358](https://github.com/rufl/DINX/actions/runs/52151562358) passed. Its [artifact](https://github.com/rufl/DINX/actions/runs/52151562358/artifacts/17995310559) was retrieved: `dinx-dinit-20261227-x86_64.iso` is 1,960,022,016 bytes with SHA-512 `17348e1ddbf4a938a9d8b743bb7489874ca153a0f5f35233ad03f2edc38d288bde9a5c60075da13fe8833d9309af912cd6974f85ffba272bfd76ce49f7d421ed`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, source commit, repository snapshot and build metadata. ISO content, budgets, QEMU VGA/Virtio-VGA boots, signed pacman transactions, disposable BIOS/UEFI installs, SBOM and attestation passed. OBS Studio and WaveEdit are absent; Tinycorder is installed. The P0 repository uses an ephemeral CI key; the separately rebuilt [Alpha 20 release #52158462681](https://github.com/rufl/DINX/actions/runs/52158462681) passed with persistent signing. QEMU is not VirtualBox or physical-hardware evidence.

Historical checkpoint, checked on 2026-12-27: PR #149 merged at main commit `71f53d0ce940d155008325f8f68e4e4aa8512fe7`. The push-triggered P0 [run #52138916320](https://github.com/rufl/DINX/actions/runs/52138916320) **passed**. Its [artifact](https://github.com/rufl/DINX/actions/runs/52138916320/artifacts/17991070219) was retrieved and inspected: `dinx-dinit-20261227-x86_64.iso` is 2,094,006,272 bytes with SHA-512 `04fd35beff6464956fa335e56aed01542cd539a30070c31a61f77595d09822d5d3cd6dd8c94450af8ec3b0b3c3c4d094e8f9ef872e13cf91caabc274451dc2b5`. `sha512sum -c` and `scripts/check_build_metadata.sh` verified its digest, size, source commit and build metadata. ISO content, boot records and budgets passed (130/145 rootfs packages; 2,094,006,272/2,600,000,000 bytes), along with QEMU default VGA and Virtio-VGA boots and disposable BIOS/UEFI install gates. The package repository contains `rediwm-0.4.4-2`. This validates the main P0 artifact, not a tagged release, direct VirtualBox boot, physical hardware or a Calamares GUI installation.

An ISO is verified only after a successful P0 run, retrieval of that run's artifact, checksum/build-metadata verification, and review of the qualification evidence. State which gates ran; QEMU success is not VirtualBox evidence.

The `P0 ISO foundation` workflow runs manually or when profile/build files change. It:

1. checks out DINX;
2. reads the pinned source commit from `distro/packages/deetty/source.env`, checks out `rufl/DEETTY`, generates the git-ignored Deetty/Dintor source archive and verifies it against the pinned SHA-256;
3. installs QEMU, ISO inspection tools and Tesseract's English OCR data on the Ubuntu runner;
4. runs Artix in a privileged container;
5. installs `artools`, `iso-profiles`, Rust, gettext, go-md2man, Zig 0.17.0, builder-only `clang`/`clangd`, Xvfb and VTE 2.91 (`vte3`) for Deetty's headless smokes. Blender keeps Cycles but disables its optional Open Shading Language integration so `openshadinglanguage`, `clang`, `clang-libs` and `llvm` do not become runtime ISO dependencies. The full Ghostty application is installed temporarily in the builder only as the extraction source for `ghostty-vt-runtime`; that package contains the VT library, headers and license, after which the full application is removed before ISO assembly. RediWM is built from its pinned source archive with the system `wlroots 0.20`; the P0 trigger includes `distro/packages/rediwm/**`, runs the RediWM contract before assembly, and verifies that the generated repository contains the pinned RediWM version.
The exact Zig 0.16.0 archive verified by the workflow is used for packages that require it (qhostty); the remaining DINX-native Zig packages stay on the verified Zig 0.17.0 toolchain.
6. builds pinned DINX packages, including paru, Octopi and `pacman-contrib` plus the BC250 Control Center v1.21.1 and Cyan Skillfish governor; hardware-specific packages are marked `iso:false` and remain absent from both generic rootfs profiles. It builds and installs Deetty/Dintor against the VT-only runtime before DINXPanel and the source-built RediWM package, then builds Octopi from its pinned upstream Qt6 release; all DINX terminal launch paths use Deetty when the package is enabled. The Deetty package build runs the pinned PTY/VT/session smoke markers, allocator-accounted terminal-session qualification, protocol/Unicode qualification, `scripts/deetty_p2_qualification.sh` and `scripts/dintor_p3_qualification.sh` in ReleaseSafe. The P3 matrix proves the native editor path in both packaged schemes, a builder-only real `clangd` symbol response and bounded Git status/diff markers. It uses real tmux plus a deterministic Zellij shim, real Nano/Less/Dialog, top/watch/whiptail/fzf/SQLite, the builder-only TUI system monitor that `scripts/iso-builder/packages.txt` supplies for this qualification and that never enters the ISO, Bash/man/local SFTP and the Dintor project/editor qualification.
The pinned Deetty/Dintor source provides the DINX executable identities, Dintor Git/theme actions, qualification compatibility and safe execute-argv path directly; the package contract verifies those upstream markers.

7. runs the host prerequisite probe;
8. builds the ISO with `buildiso`;
9. validates the root and live-session SquashFS payloads, including the rootfs Dinit log-directory tmpfiles rule and livefs-only root-remount overrides;
10. generates the SHA-512 checksum;
11. runs `scripts/qualify-iso.sh`: verifies metadata, checksum, payload and budgets; boots/captures default VGA and Virtio-VGA in QEMU; then runs BIOS/UEFI install simulations from the same rootfs, checks installed packages and Dinit services, and OCR-checks recovery TTY 2. These simulations do not execute Calamares's GUI or partition modules end to end;
12. creates GitHub artifact attestations for the ISO and checksum;
13. publishes the ISO, checksum, QEMU logs and PPM captures as a temporary workflow artifact.

The temporary pacman repository is signed inside the builder with an ephemeral CI key. The workflow records the package-content snapshot, repository database/key checksums and signing fingerprint in `build-metadata.txt`, then verifies all package/database signatures and archive path ownership before `buildiso` consumes the repository. This qualifies the build contract; it is not the production repository key or an installed-system update channel.
Only the temporary Artix `buildiso` pacman config sets `DownloadUser = root`: pacman 7's `alpm` downloader cannot write the root-owned sync-database staging directory in a fresh basestrap target. This does not change the host pacman config or the installed image.
Local `pacman -U` installs retry up to three times, refreshing repository databases between attempts; repository installs retry after a full `pacman -Syu` builder synchronization so rolling-release dependencies cannot be partially upgraded. A failed refresh or synchronization aborts the transaction. `makepkg --clean` is skipped only for DinitUI, DINXPanel, dinx-dock and dinx-first-run because those recipes compile from checked-in `src/` trees. `scripts/smoke_pacman_local_install.sh` exercises first-attempt success, recovery, bounded failure and refresh/synchronization failure.
The builder now asserts the pinned image environment before `docker run` and again inside the container, so metadata generation cannot proceed with an unset image identity.
The builder package preflight accepts installed package entries and expands pacman sync-group entries such as `artools` to verify every member; `pacman -Q` cannot query a group name.
The ISO compaction wrapper enforces xz with x86 BCJ and the largest SquashFS block/dictionary sizes supported by the tool (1 MiB each), while excluding kernel sources, pacman package caches and build logs. `mksquashfs` exposes no XZ compression-level option, so its tool default remains. The workflow records the compression schema and wrapper checksum in `build-metadata.txt`; `check_build_metadata.sh` binds them to the checked-out wrapper. Build-only SquashFS tooling stays in the builder and is not copied into the runtime payload.
Because Artix `buildiso` can call `/usr/bin/mksquashfs` directly, the privileged workflow preserves the real binary, installs the DINX wrapper at that absolute path, exports its real-binary path and rejects wrapper self-recursion. After assembly, `check-iso-content.sh` reads both generated SquashFS superblocks and verifies xz compression with 1 MiB blocks instead of trusting command-line intent alone.
The install simulation checks the on-disk pacman database and core packages, verifies that optional ZLS is absent from the installed image, checks DinitUI/DINXPanel/Seafoam libraries, and excludes WIZP/CUPS before boot. It then checks real NetworkManager, elogind and `local.target` boot output and OCRs the recovery login prompt; it does not use a synthetic first-boot marker or claim a Calamares end-to-end install.

DinitUI, DINXPanel, dinx-dock and dinx-first-run use Zig 0.17.0 with `-Dcpu=baseline` on the native x86_64 Linux target so shared package-cache artifacts remain compatible across runner CPUs. DinitUI is built from `distro/packages/dinitui` against GTK4/libadwaita, while DINXPanel is built from `distro/packages/dinxpanel`; both packages enter the temporary pacman repository and are installed by the DINX profile. Their contracts validate the generic CPU setting along with the backend and app integration before container build.
The DINXPanel upgrade report uses the read-only `checkupdates` path plus `paru -Qu` and optional `fwupdmgr refresh`/`get-updates`; the panel also offers a PaintFE launch shortcut and opens Octopi for interactive package changes, and applying upgrades remains an explicit Octopi or terminal action.
`scripts/dinitui_dinit_qualification.sh` drives a temporary real Dinit user daemon, validates `list`/`status`/`stop` and runs the production DinitUI GTK smoke against that socket. It requires Dinit binaries and `xvfb-run`; it is intentionally separate from the privileged ISO container gate. The DinitUI package and its direct profile-state contract are checked without a shell plugin or private shell configuration.

The gaming service profile preserves Bluetooth/controller and firewall/process-policy services by default; it does not trade security for an unmeasured benchmark gain. The hidden standalone `dinx-gaming` launcher uses the native Gamescope DRM backend. Gamescope, Steam, Steam device rules, GameMode, MangoHud and 32-bit libraries are in the optional `gaming` feature group, excluded from rootfs and livefs; 64-bit RADV and Vulkan tools remain in the base. Users can opt in after installation using the Artix `[lib32]` setup in `docs/install.md`. P0 installs Gamescope only inside the builder for headless qualification, does not enable `[lib32]` or add Arch repositories, and retains a launcher preflight that checks Gamescope/Steam before profile changes. DINXPanel owns visible GPU actions and delegates to DinitUI's fixed `lspci -nnk` detection and vendor plans; its kernel installer offers only `linux`, `linux-lts`, `linux-zen` and `linux-hardened` with matching headers, never removes packages, protects the running kernel and requires a reboot. `scripts/check_gaming.sh` runs before the container build, while `scripts/gaming_p5_qualification.sh` remains the local/runtime gate; its fixture path does not authenticate Steam or claim a commercial game, controller/audio hardware, DRM output or suspend/resume.
The isolated Dintor GTK smoke renders its fallback icons to PNG with `rsvg-convert` and uses a self-contained `DintorSmoke` theme with only the standard `hicolor` fallback: GTK3 does not need the container's inherited Adwaita SVG assets, legacy XPM loaders or external theme loader setup. The Artix container explicitly installs Glycin, bubblewrap and shared-mime-info, rebuilds the MIME database, and refreshes the GdkPixbuf cache before the package build. The build-only Deetty qualification disables Glycin's nested sandbox because it already runs inside the privileged build container; the packaged runtime keeps the bubblewrap dependency and does not inherit that setting. The fixture therefore does not turn that packaging difference into a false release failure.

### Local P4/P5 qualification

The local gates pass the DinitUI package contract, a real temporary user-Dinit daemon plus GTK smoke, and the gaming session fixture plus headless Gamescope launch/exit. Tagged release workflow [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617) published Alpha 12 after the package/profile contracts, Artix build, QEMU graphical capture using default VGA, Calamares BIOS/UEFI/Btrfs transactions, disposable BIOS/UEFI install/recovery smokes, metadata binding, provenance attestation and release publication passed. That run did not exercise VMware-SVGA or VirtualBox VMSVGA. The current shared qualifier tests default VGA and Virtio-VGA; QEMU 11.1.2/KVM with `vmware-svga` stalls in early udev when `vmwgfx` loads, so that path is not VirtualBox evidence. Direct VirtualBox boot remains unqualified. P5's real DRM, authenticated Steam/game, controller/audio and physical-hardware boundaries remain open.

The published Alpha 9 payload check historically confirmed that Gamescope, Steam and 32-bit graphics packages were present in that release artifact; those package-presence claims do not describe the new base profile. Current P0 checks require the hidden gaming launcher and desktop entry while rejecting optional game binaries and package metadata in both rootfs and livefs. The storage contract still requires Pori's dinit service path under `/etc/dinit.d`, kernel `ntfs3` live read/write, optional post-install `ntfs-3g`, 7zip and GParted, while rejecting Thunar, GVFS, Tumbler and KDE Partition Manager. It also confirms the standalone PolicyKit agent and rejects systemd init package metadata/runtime while retaining dinit.
The payload check proves the LibreWolf binary, desktop entry and default HTML/XHTML/HTTP/HTTPS handlers, with Firefox disabled from the DINX roster; browser updates arrive through the reviewed Artix package sources.
The same contract proves the expanded desktop payload: btop/nvtop/inxi, PCI/USB diagnostics, Git/curl/less/jq/rsync, PaintFE for raster editing, EuroOffice for documents, spreadsheets, presentations and PDFs, Audionaut for multitrack audio editing and recording, Blender for 3D creation, QTFM as the file manager, Amberol, Cine, Kdenlive, Sessions and Video Trimmer as normal packages, Octopi and Atlas as graphical pacman/AUR package managers, `pacman-contrib` for `checkupdates`, 7zip, pwvucontrol, BlueZ/Blueman/UPower, `nm-connection-editor`, `wl-clipboard`, `fwupdmgr`, the empty Flatpak runtime and Pixelorama. It requires the Pixelorama official Linux x86_64 release archive with pinned SHA-256, executable wrapper, visible launcher, icon, MIT license and `.pxo` MIME registration; the upstream binary is preserved without stripping. It also requires the checksum-pinned PaintFE and Patchy AppImages repacked as pre-extracted `/opt/<pkg>/` trees whose `/usr/bin/<pkg>` launchers exec `AppRun` (no FUSE, no per-launch tmpfs extraction), each with a visible `/usr/share/applications/<pkg>.desktop` launcher, the checksum-pinned Audionaut AppImage shipped as a single `/opt/audionaut/Audionaut.AppImage` whose `/usr/bin/audionaut` wrapper runs it with `--appimage-extract-and-run` rather than a pre-extracted tree, and the EuroOffice lean release (pacman metadata, `opt/eurooffice/DesktopEditors`, `usr/bin/eurooffice`, desktop entry). The same payload check requires the upstream license texts shipped by each package (`LICENSE.md` for PaintFE and Audionaut) and the 256x256 hicolor icon for PaintFE. EuroOffice is the default `application/pdf` and OOXML handler. It rejects KolourPaint binaries/launchers/metadata, the retired OnlyOffice/Zrythm/Impasto/Floorp/Topgrade/ArtCraft payloads, and rejects breeze-icons, Zathura, its MuPDF backend and libmupdf metadata in rootfs and livefs. The content gate also verifies the current RediWM session, MIME defaults, package-manager payload and retired application exclusions in both rootfs and livefs.

The ISO no longer carries the retired browser, office, raster-editor,
audio-workstation and updater payload: the MIME defaults reject the retired
browser and office desktop entries, and the content check rejects those
packages' pacman metadata in both generic images. Releases use the existing
split-ISO path when the final image exceeds GitHub's 2 GiB per-asset limit.

The display contract ships no external display daemon: output configuration lives in RediWM itself. The source-pinned official ZLS 0.16.0 package is built into the signed repository but omitted from the base ISO. DINX native Zig packages are built with Zig 0.17.0; the ZLS package carries only the matching Zig `lib/std` tree plus its metadata-only shim, and the builder smoke-tests real completion/navigation before publishing the optional package.
The session contract builds RediWM from the pinned upstream v0.4.1 archive, checks that `RediWM (DINX)` is the only selectable session entry and verifies the direct dinit lifecycle: `dinx-rediwm-session` detects the graphics profile, applies the renderer policy, selects the seat backend and execs RediWM, whose session-ready helper starts the PolicyKit agent and first-run wizard on the ready display. The optional BC-250 daemon is started only when a user separately installs the signed package after detecting PCI `1002:13fe`; BC-250 packages are not in the generic ISO. The recipe removes upstream `uwsm` and systemd user units. No legacy Xorg/XLibre server, driver or Plasma X11 payload is accepted in the runtime ISO; XWayland and builder-only Xvfb remain available where needed.
The package-management contract proves `topgrade`, `paru`, and Atlas. Topgrade uses a pinned upstream release binary with DINX's Artix pacman configuration; paru is built from its pinned source release against Artix ALPM; Atlas is built from its pinned upstream release and delegates transactions to Artix's `pacman` configuration. Their package metadata contains no `systemd` dependency or unit, no Arch repository is added, and Atlas remains user-invoked; the ISO does not auto-run package upgrades.

The Paru recipe retains upstream Paru 2.1.0 while pinning Rust `openssl` 0.10.78 and `openssl-sys` 0.9.118, which support the builder's Artix OpenSSL 4.1.
The ISO contract verifies Firewalld and firewall-config; the Firewalld Dinit service boots in rootfs/livefs. The content gate rejects Portmaster, its exclusive dependencies, Gufw and UFW in both generic images.
A QEMU smoke captures the graphical session on default VGA and Virtio-VGA. In session mode `scripts/check_dinx_qemu_session.sh` requires a RediWM or DINX desktop marker and rejects greeter text, user-selection and login prompts, TTY consoles, password/sign-in fields, failure text, visible Dinit failures and any compositor titlebar ending in `- Wayland` that does not name `rediwm`; its first-run mode reads the live desktop's package-owned `Install DINX` shortcut. The desktop check confirms session startup; it does not prove every application's rendering, VirtualBox boot, networking, audio or long-term service health.

Tagged releases rebuild the tagged source through `.github/workflows/release.yml`; the result is not assumed byte-identical to an earlier main P0 artifact. The release job publishes either the ISO or ordered sub-2 GiB ISO parts, the full SHA-512, the Linux QEMU evidence and a small Windows launcher package. The launcher downloads the metadata-pinned HTTPS URL and, when required, each ordered part, verifies the parts and full SHA-512, then runs `scripts/smoke-iso.ps1` with QEMU on Windows. Its ZTASH metadata targets the registered `ddjarin` receiver without embedding credentials.

The livefs-only `dinx-live-autologin` package replaces `root-ro` and `early-root-rw.target` with no-ops for the already-writable overlay. Its boot preparation service sets the `dinxlive` hostname, provisions the private `/run/dinx-session` runtime directory, grants the disposable `dinx` account access to the live `seatd` service and waits up to five seconds for its socket. The live `rediwm-dm` configuration autologins `dinx` directly into the RediWM session; no external display manager is in the live session path. Calamares installs `rootfs.img`, so the installed system retains the manual-login `rediwm-dm` service with the built-in RediWM greeter.
Artix's live `login.target` still starts agetty/autologin on tty1. The direct live compositor obtains its VT through seatd instead of competing for tty1 or depending on elogind session activation.

The live RediWM session uses the checked graphics profile and the optional BC-250 daemon only when its separately installed signed package is present. QEMU `virtio_gpu` retains the reduced-effects GLES2 path; systems without an accessible render node use the safe fallback. Direct VirtualBox validation remains separate qualification.

The profile owns the DINX visual contract at `/usr/share/dinx/theme/DINX.json`. `scripts/check_dinx_theme.sh` validates the static palette, first-run state and GTK/Qt bridges; `scripts/check-iso-content.sh` verifies the same files and the RediWM/QTFM payload inside the root SquashFS image.
The profile overrides the upstream Artix GRUB theme at its package-compatible path `root-overlay/usr/share/grub/themes/artix/theme.txt`. The active theme uses DINX surface/text/primary colors, displays the new DINX gradient boot mark instead of the upstream logo, retains upstream icons and fonts, and omits opaque menu textures that produced a black panel on the graphical kernel-selection screen.

Devario's downloaded ISO has a text GRUB menu; its logo splash appears after kernel handoff through Plymouth. DINX keeps its two branded live choices and visible six-second GRUB timeout, then runs the Artix Plymouth package with the same DINX boot mark. The ISO kernel options include `quiet splash`, and the mkinitcpio hook inserts Plymouth after `udev`; a Dinit service quits the splash after the rediwm-dm boundary is reached—live autologin on the live image, the built-in RediWM greeter on installed systems. No systemd/UWSM integration is added.

For local graphical capture, install QEMU, `socat`, `tesseract-ocr` and `tesseract-ocr-eng`, then set `DINX_QEMU_BOOT_KEYS=down,down,ret`, `DINX_QEMU_SCREENSHOT` and optionally `DINX_QEMU_SCREENSHOT_DELAY` before running `scripts/smoke-iso.sh`. `DINX_QEMU_PLYMOUTH_SCREENSHOT` triggers repeated captures for up to `DINX_QEMU_PLYMOUTH_WAIT_SECONDS` (default 30); OCR rejects the GRUB menu before checking centered DINX logo pixels. The configured waits must fit inside `DINX_QEMU_TIMEOUT`; full qualification allows a 120-second QEMU window, captures the timed default menu, then presses `ret` to make the default-entry boot deterministic.
Qualification writes `dinx-plymouth-screen.ppm` and `dinx-virtio-vga-plymouth-screen.ppm` beside the ISO. The first-run desktop capture waits 57 seconds to leave time for splash detection and the post-capture session check.
Without `DINX_QEMU_SCREENSHOT`, the smoke saves its checked frame beside the QEMU log as `<iso>.qemu.log.session.ppm`. `DINX_QEMU_OCR_LANG` selects another installed Tesseract language model when needed.

To request host-side virgl in a local graphical QEMU smoke, the host QEMU must support GTK/OpenGL and virgl:

```sh
DINX_QEMU_DISPLAY=gtk,gl=on \
DINX_QEMU_VIDEO_DEVICE=virtio-vga-gl \
scripts/smoke-iso.sh /path/to/dinx.iso
```

VirtualBox `vmwgfx`/`vboxvideo` select the `cpu` profile: RediWM uses software GLES2 and defaults GTK4 to Cairo. The QEMU Virtio-VGA smoke verifies a separate graphics path. Direct VirtualBox boot and application launches still require a test on the rebuilt ISO.

Full qualification captures `dinx-boot-screen.ppm` three seconds after QEMU opens, then polls for the centered Plymouth logo and records `dinx-plymouth-screen.ppm` (and a Virtio-VGA counterpart). The validator rejects GRUB menu OCR and logos at the GRUB corner position. The graphical and post-session captures remain separate desktop evidence.

The profile also embeds an experimental offline Calamares path with DINX branding and dinit service modules; Pori is the only graphical storage UI, while QTFM is the default file manager. The content check asserts the installer configuration, the static DINX palette/theme defaults, the built-in RediWM greeter login surface, the RediWM session and recovery payloads. `scripts/smoke-install.sh` now mounts `rootfs.img` read-only and copies it with the same rsync options as Calamares `unpackfs`, then checks BIOS/UEFI boot and recovery on disposable 16 GiB disks. This is a CI contract smoke, not a VirtualBox end-to-end installation.
The Calamares partition contract is checked before the container build: a 1 GiB recommended/64 MiB minimum EFI partition, FAT32 EFI and ext4/btrfs root restrictions, explicit manual partitioning, disabled LVM, live-mount exceptions, offline package removal, kernel `ntfs3` read/write support, optional post-install `ntfs-3g`, `os-prober` support and an explicit top-level Btrfs mount plan that does not recreate existing `@`/`@home`. `scripts/smoke_calamares_partitioning.sh` round-trips disposable BIOS and UEFI partition tables, filesystems and fstab data and reopens a Btrfs volume with existing subvolumes. `scripts/smoke_calamares_windows.sh` preserves an existing Windows-style FAT32 ESP/Microsoft boot path and NTFS partition while completing both side-by-side and manual-layout DINX root/GRUB transactions. These are supported-layout transaction smokes, not a claim that every Calamares filesystem, encryption, RAID, BitLocker, hibernation, Windows firmware or physical-firmware path is bug-free.

For a second diagnostic capture after boot, set `DINX_QEMU_POST_SCREENSHOT` and optionally `DINX_QEMU_POST_SCREENSHOT_DELAY`. Leave `DINX_QEMU_POST_KEYS` unset for the normal autologin path. A post frame proves only that QEMU rendered another point in the session.


## Historical Alpha 12 published release run

Tagged release run [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617) for `v0.1.0-alpha.12`, on commit `56a814575e33bfae6215993972784f11b7dae215`, completed every workflow step successfully:

- package/profile and first-party contracts, including native application and package-provenance checks, passed before the Artix build;
- package builds and compact `buildiso` completed; ISO content, size and build-metadata/digest binding passed;
- Calamares partition transactions and QEMU boot/graphical-session capture using the default VGA device passed; this run did not exercise VMware-SVGA or VirtualBox VMSVGA;
- persistent-install, first-boot and recovery-TTY smokes passed on disposable BIOS and UEFI disks;
- the signed DINX repository, release preflight, SHA-512, GitHub provenance attestation and release publication passed;
- the published direct ISO is 1,836,830,720 bytes with SHA-512 `ac1dbd237e484f8d61aab5438185218b13d9e23824ce671440ff67ed275ce7073b90dbcc14bc8d8f7008b2422d66e2756f1b3a88a0d5c21d8c7bbc67c9d60bf9`; signed repository snapshot `37dfe99d5e4003e217e786ef82c8ea29562693db2d44b996a9624a68f31c490d`.

This closes the P4 DinitUI and disposable install/recovery path for the system-alpha gate. It does not prove authenticated Steam/game use, real DRM gaming output, controller/audio hardware, physical installation, firmware, upgrades, filesystem rollback, BitLocker/hibernated Windows resizing or long-term hardware health.

## Historical main P0 validation after Alpha 10

Run [40894570770](https://github.com/rufl/DINX/actions/runs/40894570770) on main commit `bf773500965c843e014e3bc3ef8fea685e14b91b` passed the full P0 workflow, including package contracts, Artix build, ISO checks, QEMU graphical boot, Calamares transactions, persistent BIOS/UEFI installation, recovery TTY, metadata, attestation and artifact upload. This was an earlier post-Alpha-10 main validation; it neither exercised VMware-SVGA nor published or replaced the later Alpha 12 artifact from tagged run [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617).

## Historical main ISO build before Alpha 10

Run [40637700291](https://github.com/rufl/DINX/actions/runs/40637700291) on commit `f01f372cc9c93283bbc2a33de24c27aced1428bf` passed the ISO build, QEMU and disposable BIOS/UEFI installation smokes. Its ISO was 2,065,172,480 bytes. This is historical comparison evidence; Alpha 10 qualification is documented in the published release run above.

## Earlier successful post-release `main` validation


Run [39934458077](https://github.com/rufl/DINX/actions/runs/39934458077) on `main` commit `eb9a0c143c06d9c1939f9d88684d164d8e2384fb` completed in 52m02s after passing the same package/profile contracts, compact ISO build, QEMU boot and graphical payload checks, BIOS/UEFI persistent-install and recovery-TTY smokes, provenance attestation and artifact upload. This is validation evidence only; it did not publish a new release.

## Earlier observed successful run

Run [38471629482](https://github.com/rufl/DINX/actions/runs/38471629482) on commit `6224b58` passed all workflow steps in 6m02s:

- ISO artifact: `artix-dinx-dinit-20261013-x86_64.iso`;
- size: 1,497,237,504 bytes;
- SHA-512: `adcd6cba882b368725ffa02d33e8a2ae17c3be1b9ffaa17692dbd9eb895689bb0a686530f1012a11f6d262ef2d9ab859d27c2995393aa1ded4cd50d4af42433c`;
- QEMU smoke window: 90 seconds, passed;
- payload check: legacy shell, ReGreet, greetd and dinit payloads present;
- graphical capture: this historical frame from an earlier pre-River session showed the ReGreet user/session selector, and the post-input frame showed the graphical user session with the legacy shell welcome screen; this evidence predates the current session cutover;
- artifact: `dinx-foundation-iso-6224b5859de814b1d5fe7e2fae982e1c9c49918f`, retained for 7 days.

The generated serial log was empty. The two VGA captures provide evidence of greeter rendering and a successful graphical user-session transition; they do not prove networking, audio or long-term service health.

## Observed P1 persistent-install run

Run [38628961983](https://github.com/rufl/DINX/actions/runs/38628961983) on commit `f5d13faa6387d35ecac8c0e674f7e98bf7ff037a` passed the deterministic P1 workflow:

- persistent install smoke: passed on the disposable BIOS/IDE disk after copying the ISO rootfs, removing live-only packages, creating `dinx`/fstab, generating initramfs and BIOS GRUB, and booting through the installed GRUB path;
- first-boot marker: `/var/lib/dinx/install-smoke.booted` was verified after the 180-second QEMU boot window;
- recovery TTY: `getty@tty2` was enabled and verified in the installed target, and the recovery capture was produced;
- release gates: ISO payload verification, attestation and workflow artifact upload passed.

## Observed removable-media extension

Run [38700095287](https://github.com/rufl/DINX/actions/runs/38700095287) on commit `f2acffbf77e7242fbf16848b58dff8ef8aa63bab` passed with the removable-media stack plus File Roller and Nano. The payload check confirmed File Roller through the Thunar archive plugin and the Nano recovery editor, rejected installed systemd package metadata/runtime, and the persistent install smoke, attestation and artifact upload also passed.


## Observed development host

The development host is EndeavourOS x86_64. The Artix `buildiso` toolchain runs only in the digest-pinned container; do not install Artix build packages or `mkinitcpio` on the host. The local build requires an accessible rootful Docker Engine with privileged-container and loop-device support.

## Local Docker build

Run from the DINX checkout:

```sh
bash scripts/build-iso-docker.sh
```

If the ignored Deetty archive is absent, the script prepares it from a checkout at the pinned upstream commit. Set `DEETTY_SOURCE_CHECKOUT` to that checkout; the commit and generated archive SHA-256 are verified.

```sh
DEETTY_SOURCE_CHECKOUT=/path/to/DEETTY bash scripts/build-iso-docker.sh
```

The Deetty package build clears its cached source tree before applying patches. A failed build therefore cannot leave patched source that breaks the next retry.

Local builder-image creation retries up to twice (three attempts total) only for BuildKit's transient `forwarding Ping: no such job` gateway error, with a three-second delay between attempts. Other builder-image failures stop immediately.

Requirements: a reachable rootful Docker Engine, `--privileged` and loop-device support, network access, and enough free disk for the temporary rootfs and ISO. The local build runs the same full qualification as P0 by default. It also requires the commands listed by `scripts/check-iso-qualification-host.sh full`, QEMU with the `virtio-vga` device, Tesseract's `eng` model, OVMF firmware, and `sudo` (or root). Check prerequisites before starting:

```sh
scripts/check-iso-qualification-host.sh full
```

The local builder reuses verified artifacts under `dist/.cache/dinx`: pinned Zig toolchain archives, pacman package archives, makepkg source downloads, Cargo registry data, per-package Cargo build outputs, Zig's global cache and content-addressed DINX package archives. A package-cache key covers that package's source inputs, builder/cache implementation, makepkg configuration/options, installed package set and explicit build environment; generated package and compiler outputs are excluded. Cached archives are checksum-checked, then signed with the current build's repository key. Only successful `makepkg` outputs are published atomically. The first run is cold; later runs can skip unchanged package builds. The P0 workflow saves its verified archive cache only after full ISO qualification; the contracts workflow restores that cache read-only when available. Package-repository staging, rootfs and final ISO are still produced and qualified on every build; only individual DINX package archives are reused.

Static-only mode is explicit and **does not** qualify boot or installation:

```sh
DINX_ISO_QUALIFICATION=static bash scripts/build-iso-docker.sh
scripts/qualify-iso.sh --static /path/to/dinx.iso
```

For build debugging only, `DINX_SKIP_POSTBUILD_CHECKS=1` skips all ISO qualification. That output is unqualified; run `scripts/qualify-iso.sh` in full mode before using or publishing it.

To rerun the same full gates on an ISO with `build-metadata.txt` beside it:

```sh
DINX_EXPECTED_COMMIT=$(git rev-parse HEAD) scripts/qualify-iso.sh /path/to/dinx.iso
```

`DINX_LOCAL_BUILD_DIR` selects a new, empty output directory under `dist`; existing results are never overwritten. `DINX_BUILD_CACHE_DIR` selects a different cache directory under `dist`.

The builder emits `dinx-build-timing` for package builds, including `cache=hit` or `cache=miss`, builder pacman setup, ISO assembly and total container time. Compare equivalent logs before claiming a time reduction; warm package-cache hits avoid rebuilding unchanged DINX packages, while download and Cargo caches can reuse their respective inputs/outputs. Local `scripts/qualify-iso.sh` writes QEMU logs and PPM captures beside the ISO.

On container exit, the builder stops the temporary package-repository server and restores host ownership of the ISO, package, build-tree and mounted package-source directories. The P0 checksum step and local post-build checks can then write to their output directories.

Local post-build validation uses the commit and source-tree baseline captured before Docker starts. Generated makepkg trees, package archives and staging outputs are excluded from the source fingerprint; changes to tracked or untracked source inputs still fail validation.


## Acceptance sequence

1. `scripts/check-iso-host.sh` exits successfully in the Artix container.
2. `scripts/build-iso.sh -q` resolves the `dinx` profile with `dinit`.
3. A clean build produces one ISO and its build metadata.
4. The graphical payload check finds the compositor, shell, greeter, session, first-party apps, Pori, QTFM, UDisks2, the kernel `ntfs3` module and dinit files.
5. A SHA-512 checksum is generated beside the ISO.
6. `scripts/smoke-iso.sh` keeps QEMU alive for the boot window.
7. The ISO boots to the foundation session and a recovery TTY.
8. Networking, PipeWire, D-Bus, portals and graphics are checked in the booted image.
9. Only after these pass do the desktop and first-party application packages become release inputs.
