# Getting started with DINX Alpha 22

DINX is an experimental x86_64 live ISO. Back up important data first; the installer can erase or repartition disks. Read the [installation guide](install.md) before installing.

## 1. Download, verify, boot

Download the [Alpha 22 ISO](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) and its [matching `.iso.sha512` file](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512). In their directory, verify the image:

```bash
sha512sum -c dinx-0.1.0-alpha.22-x86_64.iso.sha512
```

Write only a verified ISO to a USB drive, selecting the whole device, not a partition. Boot the USB in UEFI or legacy BIOS mode. Secure Boot is not supported. The live image logs directly into the disposable `dinx` account and opens the RediWM desktop; it does not ask for credentials.

## 2. Connect to Wi-Fi

Use the RediWM network control if it is available in the panel. You can also use NetworkManager from RediTerm:

```bash
nmcli radio wifi on
nmcli device wifi list
nmcli --ask device wifi connect "YOUR_SSID"
```

`--ask` prompts for a password when the network requires one. For a graphical connection editor, open **Network Connections** from the app launcher or run `nm-connection-editor`.

## 3. Open apps and files

Open the RediWM menu from the panel and choose an application. RediWM includes the RediTerm terminal and RediWM Files file manager. Double-click a file in RediWM Files to use its registered default application. The Alpha 22 ISO includes Pragtical, native PiG and a broad creative roster; interactive app use has not been fully qualified.

## 4. Install only after reviewing the disk plan

From the live desktop, open **Install DINX** and review the target disk, firmware mode, partitions and summary before confirming. The installer is experimental and can cause data loss. See the [complete install and recovery instructions](install.md).

## 5. Updates

The ISO release and installed-package updates are separate. If the installed system has the signed DINX repository and key configured, check and apply package updates through Octopi or:

```bash
checkupdates
paru -Qu
pkexec pacman -Syu
```

Do not disable signature checks to work around an error. DINX does not currently support an in-place installed-ISO upgrade or filesystem rollback. Back up user data before package changes; reinstall from a verified newer ISO when following the documented install path.

## Need help?

- [Troubleshooting index](troubleshooting.md)
- [Alpha 22 known issues](known-issues-alpha-22.md)
- [Compatibility limits](compatibility.md)
- [Release and update policy](release.md)
