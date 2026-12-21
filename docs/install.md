# DINX installation

[English](install.md) · [Português (Brasil)](pt-BR/install.md)

## Current status

DINX is a **live validation ISO** with an experimental persistent installer through Calamares. The live image starts RediWM automatically; the installer copies the root filesystem locally without requiring a network, creates the user, configures dinit and GRUB, and removes live-only components.

This alpha is **not a production release**. There is no signed bootloader/Secure Boot path, installed-system upgrade procedure, filesystem rollback or data-preservation guarantee. Back up every disk before testing.

The current ISO roster uses:

- session: **RediWM**;
- default terminal: **Ashyterm**;
- default file manager: **Nemo**;
- storage/partition tools: Pori, GParted and Calamares;
- package tools: Octopi, paru and `pacman-contrib`;
- main applications: LibreWolf, Ibis Office, 7-Zip GUI, Amberol, Cine, Kdenlive, Video Trimmer, Sessions, Godot, Pixelorama, BeeModel, OxyBrush, Arandu, Notepad Studio, Flameshot, Audacity, Inkscape, Krita, LocalSend, qBittorrent, Tailremote, DeskVNCViewer and Vengi VoxEdit.

QTFM, Deetty, Ptyxis, Qhostty, Qterminal, Velocitty, RediWM Calculator and the other retired terminals are not in the current roster.

## Requirements

- x86_64 computer or virtual machine;
- UEFI recommended; legacy BIOS/MBR uses the same image's hybrid MBR;
- USB drive of at least 4 GiB; writing the image erases the entire device;
- 4 GiB RAM recommended for physical testing. CI uses 2 GiB, but that is not a supported minimum;
- a verified backup of every disk that could be selected;
- Secure Boot disabled for this test because the image has no signed path.

DINX has been manually tested on an Intel N4000, an HP dm1 with AMD E-350, and a Lenovo with Intel Core Ultra 9 285H/Intel Arc 140. This proves only initial boot and use on those machines; it does not certify networking, audio, suspend, brightness, installation or updates.

## 1. Download the ISO

Use the [latest published release](https://github.com/rufl/DINX/releases) when a compatible artifact is available. To validate `main`, prefer a successful P0 run artifact:

1. Open the [P0 ISO workflow](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml).
2. Open the newest run with **Success** status.
3. Download `dinx-p0-success-<commit>` under **Artifacts**.
4. Extract it into a new directory.
5. Use the matching ISO and `.iso.sha512` files.

With GitHub CLI:

```bash
gh auth login
repo=rufl/DINX
run_id=$(gh run list \
  --repo "$repo" \
  --workflow p0-iso.yml \
  --status success \
  --limit 1 \
  --json databaseId \
  --jq '.[0].databaseId')
test -n "$run_id"
commit=$(gh run view "$run_id" --repo "$repo" --json headSha --jq '.headSha')
gh run download "$run_id" \
  --repo "$repo" \
  --name "dinx-p0-success-$commit" \
  --dir dinx-iso
find dinx-iso -type f \( -name '*.iso' -o -name '*.sha512' \) -print
```

P0 ISOs are continuous validation artifacts. Before publishing or distributing one, confirm its size, corresponding release and checksum; GitHub's asset limit is strict at 2 GiB.

## 2. Verify the checksum

Change into the directory containing the ISO and checksum. The checksum must name exactly the same file:

```bash
cd dinx-iso/dinx
sha512sum -c dinx-dinit-*-x86_64.iso.sha512
```

Expected:

```text
dinx-dinit-<date>-x86_64.iso: OK
```

If verification fails, delete the incomplete download and download it again. Never write an ISO with a missing or invalid checksum.

SHA-512 confirms the downloaded bytes against the workflow artifact; it does not turn an alpha into a production release.

## 3. Write the USB

The target must be the **whole USB device**, such as `/dev/sdb`, never a partition such as `/dev/sdb1`. Check model, size and transport twice.

### Linux

```bash
lsblk -p -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS
sudo umount /dev/sdX1   # replace with the mounted USB partition(s)
sudo dd if=dinx-dinit-<date>-x86_64.iso \
  of=/dev/sdX \
  bs=4M status=progress conv=fsync
sync
```

### macOS

```bash
diskutil list
diskutil unmountDisk /dev/diskN
sudo dd if=dinx-dinit-<date>-x86_64.iso \
  of=/dev/rdiskN \
  bs=4m
sync
diskutil eject /dev/diskN
```

### Windows

Use Rufus or another trusted image writer. Select the verified ISO, the correct USB drive and GPT/UEFI when prompted. Use raw/DD mode if requested. Confirm the erase operation only after checking the device.

## 4. Boot the live system

1. Insert the USB and open the boot menu (`F12`, `F11`, `Esc` or the vendor key).
2. Prefer the UEFI USB entry. On BIOS-only machines, choose the legacy USB entry.
3. Disable Secure Boot for this test.
4. Select **RediWM (DINX)** when the entry is shown.

The live system logs directly into the disposable `dinx` account; there is no normal login prompt. This is live-only. Persistent installations use the RediWM greeter presented by `rediwm-dm`.

Graphics, Wi-Fi, audio, Bluetooth, suspend, brightness and GPU acceleration remain hardware-dependent. On older machines, use the compatibility entry if normal boot stalls on interrupts. Use `nomodeset` or software rendering only for diagnosis because they can prevent a complete graphical session.

## 5. Install to disk

From the live desktop:

1. Open **Install DINX** from the desktop shortcut or application launcher.
2. If the shortcut is missing, run `/usr/local/libexec/dinx-installer` in Ashyterm.
3. Read **Install choices** before selecting a disk.
4. Choose erase disk, install alongside, replace a partition or manual partitioning.
5. Manual partitioning requires `/` and, on UEFI, a FAT32 ESP mounted at `/boot/efi`.
6. Swap is optional; the default is no swap.
7. Review the disk, firmware mode, partitions, mount points and summary before confirming.
8. Keep the USB connected until copying is complete.

The initial profile supports ext4 and btrfs. Calamares installs offline from the ISO root filesystem. For Windows layouts, disable Fast Startup/hibernation before using a shared NTFS partition. The base system uses the `ntfs3` kernel module; `ntfs-3g` is optional after installation.

Use **Pori** to inspect disks and persist mounts as dinit services; use **GParted** to edit partitions outside the Calamares transaction. Neither tool protects against selecting the wrong disk.

As a conservative reference, use at least 16 GiB for a VirtualBox virtual disk and leave additional free space on the host. Actual installation size depends on the roster and dependencies; I/O errors during copying usually indicate insufficient or faulty storage.

## 6. First boot and recovery

After installation, the system uses the RediWM greeter. The default terminal is Ashyterm and the default file manager is Nemo.

Open a recovery TTY with `Ctrl+Alt+F2` or `Ctrl+Alt+F3`, then log in with the user created by the installer. Useful commands:

```bash
dinitctl status rediwm-dm
dinitctl restart rediwm-dm
dinx-doctor
```

`dinx-doctor` is read-only. To include the user's dinit service list:

```bash
DINX_DOCTOR_QUERY_DINIT=1 dinx-doctor
```

To inspect recent session logs:

```bash
dinx-doctor --logs
```

## Package updates

DINX uses a signed pacman repository at:

```text
https://github.com/rufl/DINX/releases/download/dinx-packages-latest
```

The repository configuration and key must come from `dinx-keyring` or the bootstrap procedure in the [release guide](release.md). Do not add Arch Linux repositories to an Artix DINX installation.

Read-only queries:

```bash
checkupdates
paru -Qu
```

Apply updates through **Octopi** or the terminal:

```bash
pkexec pacman -Syu
```

pacman requires valid signatures for `[dinx]`. Do not disable signature verification to bypass an error.

## What is qualified

P0 gates verify the build, payload, checksums, ISO content, QEMU boot, Calamares, disposable BIOS/UEFI installations and recovery TTY. This is automated infrastructure evidence, not physical hardware certification.

Not guaranteed yet:

- upgrade of an existing installation;
- filesystem rollback;
- automatic data recovery;
- Secure Boot;
- universal GPU, Wi-Fi, audio, Bluetooth or suspend compatibility;
- production release or commercial support.

## Troubleshooting

### USB does not appear

Confirm the checksum, write the ISO to the whole device and verify UEFI/BIOS mode. Try another port or USB drive.

### Boot stalls on an older machine

Use the **compatibility** entry. If the screen remains black, try **safe graphics** only for diagnosis and record the last console messages.

### Desktop starts without windows or decorations

Confirm that the selected session is **RediWM (DINX)** and restart `rediwm-dm` from a TTY. Do not replace the terminal with retired roster executables; the supported terminal in the current image is Ashyterm.

### Installation fails while copying the root filesystem

Check free space on the target disk and VM host, keep the USB connected and repeat only after reviewing the selected disk. Do not “solve” I/O errors by disabling checksum verification.
