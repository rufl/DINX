# DINX troubleshooting index

Start with the exact Alpha release and the symptom. Do not retry destructive disk actions before reviewing the target and preserving logs.

| Symptom | First steps |
|---|---|
| USB or ISO does not boot | Follow the installation guide's checksum and boot steps; check UEFI/BIOS mode and use the compatibility entry on older hardware. |
| Black screen, display hang or no desktop | Try the documented safe-graphics entry for diagnosis; record the last visible boot text. See [Alpha 22 graphics limits](known-issues-alpha-22.md#boot-and-firmware). |
| Wi-Fi, sound, Bluetooth or brightness missing | Confirm the device is visible and service state is available; these functions are hardware-dependent and not universally qualified. Check the [compatibility contract](compatibility.md). |
| Install fails or the wrong disk is selected | Stop before confirming another write. Review the installation guide's installer instructions. |
| Installed desktop does not start | Switch to recovery TTY with `Ctrl+Alt+F2`; inspect the session service and logs below. |
| Package update fails | Do not bypass pacman signature checks. Confirm the signed repository/key setup in the [release guide](release.md#signed-rolling-package-repository). |

## Recovery TTY and read-only evidence

The installation guide's recovery section documents `Ctrl+Alt+F2` and the installed user's login. Start with read-only collection:

```bash
dinx-doctor
dinx-doctor --logs
```

To include the user's Dinit service list, opt in explicitly:

```bash
DINX_DOCTOR_QUERY_DINIT=1 dinx-doctor
```

`dinx-doctor` does not start services, mount devices, run package transactions or access the network. Avoid posting private paths, usernames, network names or other sensitive output without review.

## Existing recovery procedures

- [Installation troubleshooting](install.md)
- [Alpha 22 known issues](known-issues-alpha-22.md)
- [Hardware qualification and limits](alpha7-qualification.md)
- [P0 qualification evidence](p0-build.md)

When reporting a problem, include release tag, exact ISO checksum, hardware, firmware mode, steps to reproduce and relevant logs. Do not attach credentials, private keys or unredacted personal data. File a [GitHub issue](https://github.com/rufl/DINX/issues).
