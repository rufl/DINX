# Contributing to DINX

DINX is a public alpha. Contributions should keep documentation and claims aligned with the actual ISO profile and qualification evidence. See [getting started](docs/getting-started.md), [known issues](docs/known-issues-alpha-22.md) and the [release process](docs/release.md) first.

## Report a bug

Open a [GitHub issue](https://github.com/rufl/DINX/issues) with:

- exact release tag and ISO SHA-512 (or P0 workflow run and artifact name);
- hardware model/GPU, firmware mode and VM settings if relevant;
- expected and actual behavior, minimal reproduction steps and frequency;
- relevant `dinx-doctor`/session output, with personal paths, network names and secrets removed.

Separate observed failures from guesses. Do not describe a QEMU result as VirtualBox or physical-hardware qualification.

## Submit a patch

1. Fork the repository and create a focused branch from `main`.
2. Explain the user-visible change, the actual profile/package impact and the risk boundary in the pull request.
3. Keep package claims tied to `distro/iso/iso-profiles/dinx/profile.yaml` and the relevant package recipes. Update English and Portuguese docs together when behavior or release limits change.
4. Never commit credentials, private signing keys, tokens, generated ISOs or unreviewed downloaded binaries. Preserve upstream licenses and SPDX/REUSE metadata.
5. Link the issue or describe the evidence that motivates the change. Request review before changing release/security claims.

## Test changes

Run the narrow checks for the files and behavior changed. Useful repository contracts include:

```bash
scripts/check_rediwm.sh
scripts/check-iso-content.sh
scripts/smoke_dinx_doctor.sh
```

For a built ISO, run the payload check and relevant QEMU/install qualification from the P0 workflow. A local ISO build requires the Artix toolchain, root/loop/mount support and disk space; see [ISO foundation](distro/iso/README.md). Do not claim successful testing you did not run. CI is the merge gate for privileged P0 build, boot, install and recovery evidence.

## Test and share an ISO

Only distribute an ISO after matching its build metadata and SHA-512 to the exact artifact and reviewing qualification logs. QEMU success does not imply VirtualBox or hardware qualification. For manual hardware reports, record the device and steps while avoiding serial numbers and personal data. See [hardware qualification](docs/alpha7-qualification.md).
