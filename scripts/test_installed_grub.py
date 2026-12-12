#!/usr/bin/env python3
"""Reject runner-dependent installed boot configurations without building an ISO."""
import os
import pathlib
import subprocess
import tempfile
import unittest

CHECK = pathlib.Path(__file__).with_name("check-installed-grub.sh")
UUID = "c06f96cd-f002-4cab-8260-5833da314b0d"
ENTRY = f"\tlinux\t/boot/vmlinuz-linux root=UUID={UUID} rw console=tty0\n"
INSTALLER = CHECK.parent.parent / "distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-grub-install"
EFI_ARGS = ["--target=x86_64-efi", "--efi-directory=/boot/efi", "--bootloader-id=DINX", "--force"]
NVRAM_FAILURE = "grub-install: error: efibootmgr failed to register the boot entry: Invalid argument."


class InstalledGrub(unittest.TestCase):
    def check_config(self, config):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "grub.cfg"
            path.write_text(config)
            return subprocess.run(["bash", str(CHECK), str(path), UUID],
                                  capture_output=True, text=True).returncode

    def test_target_and_recovery_entries(self):
        self.assertEqual(self.check_config(ENTRY + ENTRY.replace(" rw ", " ro single ")), 0)

    def test_no_kernel(self):
        self.assertNotEqual(self.check_config("set timeout=1\n"), 0)

    def test_host_entry_after_valid_target(self):
        self.assertNotEqual(self.check_config(ENTRY + "linux /vmlinuz-7.0-aws root=UUID=other ro\n"), 0)

    def test_wrong_or_missing_root(self):
        for root in ("root=/dev/nvme0n1p1", "", f"root=UUID={UUID}extra"):
            with self.subTest(root=root):
                self.assertNotEqual(self.check_config(ENTRY.replace(f"root=UUID={UUID}", root)), 0)

    def test_duplicate_root(self):
        self.assertNotEqual(self.check_config(ENTRY.rstrip() + " root=/dev/sda1\n"), 0)

    def test_efi_foreign_entry(self):
        self.assertNotEqual(self.check_config(ENTRY + "linuxefi /vmlinuz-host root=/dev/sda1\n"), 0)


class GrubInstaller(unittest.TestCase):
    def install(self, args, *, error="", status=0, fallback_status=0):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory)
            log = path / "calls"
            grub = path / "grub-install"
            grub.write_text("""#!/bin/sh
printf '%s\\n' "$*" >>"$CALLS"
for arg do
    [ "$arg" != "--no-nvram" ] || exit "$FALLBACK_STATUS"
done
printf '%s\\n' "$GRUB_ERROR" >&2
exit "$STATUS"
""")
            grub.chmod(0o755)
            env = dict(os.environ, PATH=f"{path}:{os.environ['PATH']}", CALLS=str(log),
                       GRUB_ERROR=error, STATUS=str(status), FALLBACK_STATUS=str(fallback_status))
            result = subprocess.run([INSTALLER, *args], env=env, capture_output=True, text=True, timeout=3)
            return result.returncode, log.read_text().splitlines()

    def test_normal_efi_install_registers_entry_once(self):
        self.assertEqual(self.install(EFI_ARGS), (0, [" ".join(EFI_ARGS)]))

    def test_efi_registration_failure_still_installs_named_loader(self):
        self.assertEqual(self.install(EFI_ARGS, error=NVRAM_FAILURE, status=1),
                         (0, [" ".join(EFI_ARGS), " ".join([*EFI_ARGS, "--no-nvram"])]))

    def test_fallback_failure_is_not_hidden(self):
        status, _ = self.install(EFI_ARGS, error=NVRAM_FAILURE, status=1, fallback_status=7)
        self.assertEqual(status, 7)

    def test_non_registration_and_bios_errors_are_not_retried(self):
        for args, message in [(EFI_ARGS, "grub-install: error: cannot find EFI directory."),
                              (["--target=i386-pc", "/dev/mmcblk0"], NVRAM_FAILURE)]:
            with self.subTest(args=args):
                self.assertEqual(self.install(args, error=message, status=1), (1, [" ".join(args)]))


if __name__ == "__main__":
    unittest.main()
