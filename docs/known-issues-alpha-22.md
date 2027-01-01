# DINX Alpha 22: known issues and limits

Applies to [v0.1.0-alpha.22](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22). This is a validation snapshot, not a production release. Back up every disk before using the experimental installer.

## Boot and firmware

- **Secure Boot is unsupported.** The ISO does not provide a signed bootloader path. Disable Secure Boot for this test.
- **VirtualBox is not qualified.** A prior report reached the desktop, but it did not prove the image/checksum used or reliable client-surface rendering. The Alpha 22 QEMU gate checks default VGA and Virtio-VGA; QEMU's VMware-SVGA path is not a VirtualBox substitute.
- **Hardware coverage is limited.** Alpha 22 is x86_64. Initial manual live-boot reports cover an Intel N4000 notebook, an AMD E-350 HP Pavilion dm1 and a Lenovo Core Ultra 9 285H / Intel Arc 140 notebook. These are boot/usability smokes, not a supported-device matrix or Alpha 22 hardware qualification.
- Graphics acceleration depends on the GPU, kernel driver and firmware. Safe-graphics/software-rendering modes can help diagnose display failures but may reduce or disable acceleration.

## Installation and upgrades

- Calamares installation is experimental. CI covers disposable BIOS/UEFI install and recovery contracts, not arbitrary physical disks or all partition layouts. Review the target and partition summary carefully.
- There is no supported installed-ISO upgrade procedure or filesystem rollback. Do not treat `pacman -Syu` as an OS-version upgrade. Back up data before package updates and be prepared to reinstall from verified media.
- Windows/NTFS, BitLocker, hibernation and existing boot layouts have specific limits; follow the [installation guide](install.md) and do not assume data preservation.

## Device and application support

- Wi-Fi, Bluetooth, audio, suspend/resume, brightness keys, GPU recovery and long-run device health are not qualified across hardware. Their behavior depends on the device and driver/firmware combination.
- QEMU boot success is not evidence for VirtualBox or physical-hardware support. App presence in the ISO is not an end-to-end compatibility guarantee: interactive Pragtical/PiG use and other app workflows remain unverified. No Pragtical–PiG–Dintor integration plugin is shipped.

## Reports and workarounds

Capture the Alpha tag, ISO SHA-512, hardware/GPU, firmware mode, boot entry and exact symptoms. For a live or installed session, `dinx-doctor` collects read-only session, dinit, storage, display and package evidence; `dinx-doctor --logs` includes recent session logs. Review output for private data before sharing.

See the [troubleshooting index](troubleshooting.md), [installation/recovery guide](install.md) and [compatibility contract](compatibility.md). Report reproducible issues through [GitHub Issues](https://github.com/rufl/DINX/issues).
