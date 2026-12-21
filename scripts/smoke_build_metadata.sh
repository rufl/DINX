#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

metadata="$tmp_dir/build-metadata.txt"
iso="$tmp_dir/fixture.iso"
printf 'DINX metadata fixture\n' >"$iso"

iso_bytes=$(stat -c '%s' "$iso")
iso_sha512=$(sha512sum "$iso" | cut -d ' ' -f 1)
profile_sha=$(sha256sum "$root/distro/iso/iso-profiles/dinx/profile.yaml" | cut -d ' ' -f 1)
common_profile_sha=$(sha256sum "$root/distro/iso/iso-profiles/common/common.yaml" | cut -d ' ' -f 1)
feature_groups_sha=$(sha256sum "$root/distro/iso/iso-profiles/dinx/feature-groups.json" | cut -d ' ' -f 1)
deetty_source_env_sha=$(sha256sum "$root/distro/packages/deetty/source.env" | cut -d ' ' -f 1)
compression_wrapper_sha=$(sha256sum "$root/scripts/iso-tools/mksquashfs" | cut -d ' ' -f 1)

fixture_commit=$(git -C "$root" rev-parse HEAD)
source_tree_sha=$("$root/scripts/hash-dinx-source-tree.sh" "$root" "$fixture_commit")
tracked_source_sha=$(git -C "$root" diff --binary "$fixture_commit" -- | sha256sum | cut -d ' ' -f 1)
zero_sha=0000000000000000000000000000000000000000
cat >"$metadata" <<EOF
schema=dinx-build-metadata/v1
repository=rufl/DINX
commit=$fixture_commit
build_context=local-docker
source_tree_sha256=$source_tree_sha
workflow_run=1
artix_image=artixlinux/artixlinux@sha256:0000000000000000000000000000000000000000000000000000000000000000
builder_image_id=sha256:0000000000000000000000000000000000000000000000000000000000000000
builder_image_recipe_sha256=0000000000000000000000000000000000000000000000000000000000000000
builder_pacman_conf_sha256=0000000000000000000000000000000000000000000000000000000000000000
builder_image_refresh_date=2026-01-01
builder_mirrorlist_sha256=0000000000000000000000000000000000000000000000000000000000000000
builder_sync_databases_sha256=0000000000000000000000000000000000000000000000000000000000000000
buildiso_owner=/usr/bin/buildiso is owned by artools-iso 0.40.0-1
zig_version=0.17.0
profile_sha256=$profile_sha
common_profile_sha256=$common_profile_sha
feature_groups_sha256=$feature_groups_sha
deetty_source_env_sha256=$deetty_source_env_sha
compression_schema=dinx-squashfs/v1
compression_algorithm=xz
compression_level=tool-default
compression_block=1M
compression_dictionary=1M
compression_bcj=x86
final_squashfs_prune_candidates=breeze,breeze-cursors,dhcpcd,dhcpcd-dinit,dinx-gtk-themes,ex-vi-compat,linux-headers,man-db,man-pages,pahole,plasma-integration,plasma-workspace,qogir-icon-theme,qqc2-breeze-style,texinfo,vim,vim-runtime,xdg-desktop-portal-kde
compression_excludes=kernel-source,pacman-cache,logs
compression_wrapper_sha256=$compression_wrapper_sha
package_repository_schema=dinx-package-repository/v1
package_repository_channel=ci
package_repository_publication=github-release-assets/v1
package_repository_snapshot=0000000000000000000000000000000000000000000000000000000000000000
package_repository_signing_fingerprint=0000000000000000000000000000000000000000
package_repository_db_sha256=0000000000000000000000000000000000000000000000000000000000000000
package_repository_key_sha256=0000000000000000000000000000000000000000000000000000000000000000
package_signing_mode=ephemeral-ci
iso_name=fixture.iso
iso_bytes=$iso_bytes
iso_sha512=$iso_sha512
[builder-packages]
iso-profiles 2025.09-2
mkinitcpio 42.2-1
[largest-packages]
123 KiB fixture
[all-artix-packages]
fixture 1
EOF

verified=$(GITHUB_SHA="$zero_sha" "$root/scripts/check_build_metadata.sh" "$metadata" "$iso")
grep -Fq 'iso_binding=verified' <<<"$verified"
unchecked=$(GITHUB_SHA="$zero_sha" "$root/scripts/check_build_metadata.sh" "$metadata")
grep -Fq 'iso_binding=not-checked' <<<"$unchecked"
github_metadata="$tmp_dir/github-metadata.txt"
awk '
  /^build_context=/ { print "build_context=github-actions"; next }
  { print }
' "$metadata" > "$github_metadata"
github_verified=$(DINX_EXPECTED_SOURCE_TREE_SHA256="$source_tree_sha" \
  DINX_EXPECTED_TRACKED_SOURCE_SHA256="$tracked_source_sha" GITHUB_SHA="$zero_sha" \
  "$root/scripts/check_build_metadata.sh" "$github_metadata")
grep -Fq "source_checksums=true" <<<"$github_verified"
if DINX_EXPECTED_SOURCE_TREE_SHA256="$zero_sha" \
  DINX_EXPECTED_TRACKED_SOURCE_SHA256="$tracked_source_sha" GITHUB_SHA="$zero_sha" \
  "$root/scripts/check_build_metadata.sh" "$github_metadata" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: mismatched pre-build source snapshot unexpectedly passed\n' >&2
  exit 1
fi
if DINX_EXPECTED_SOURCE_TREE_SHA256="$source_tree_sha" \
  DINX_EXPECTED_TRACKED_SOURCE_SHA256= GITHUB_SHA="$zero_sha" \
  "$root/scripts/check_build_metadata.sh" "$github_metadata" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: pre-build snapshot without tracked-source binding unexpectedly passed\n' >&2
  exit 1
fi
if GITHUB_SHA="$zero_sha" awk '
  !/^source_tree_sha256=/ { print }
' "$github_metadata" > "$tmp_dir/missing-source-metadata.txt" \
  && "$root/scripts/check_build_metadata.sh" "$tmp_dir/missing-source-metadata.txt" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: metadata without source-tree binding unexpectedly passed\n' >&2
  exit 1
fi

bad_metadata="$tmp_dir/bad-source-metadata.txt"
awk -v zero_sha="$zero_sha" '
  /^source_tree_sha256=/ { sub(/=.*/, "=" zero_sha) }
  { print }
' "$metadata" > "$bad_metadata"
if GITHUB_SHA="$zero_sha" "$root/scripts/check_build_metadata.sh" "$bad_metadata" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: changed source tree unexpectedly passed metadata validation\n' >&2
  exit 1
fi

printf 'corrupt fixture\n' >>"$iso"
if $root/scripts/check_build_metadata.sh "$metadata" "$iso" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: changed ISO unexpectedly passed metadata binding\n' >&2
  exit 1
fi
snapshot_repo="$tmp_dir/source-snapshot"
mkdir -p "$snapshot_repo/distro/iso" "$snapshot_repo/design/brand" \
  "$snapshot_repo/distro/packages/fixture/src"
for package in dinitui dinxpanel redbean; do
  mkdir -p "$snapshot_repo/distro/packages/$package/src"
  printf 'tracked package source\n' > "$snapshot_repo/distro/packages/$package/src/main.zig"
done
git init --quiet --initial-branch=main "$snapshot_repo" >/dev/null 2>&1
git -C "$snapshot_repo" config user.name 'DINX metadata smoke'
git -C "$snapshot_repo" config user.email 'dinx-metadata-smoke@example.invalid'
cp "$root/.gitignore" "$snapshot_repo/.gitignore"
printf 'base profile\n' > "$snapshot_repo/distro/iso/profile.yaml"
git -C "$snapshot_repo" add -- .gitignore distro/iso/profile.yaml
git -C "$snapshot_repo" add -f -- \
  distro/packages/dinitui/src/main.zig \
  distro/packages/dinxpanel/src/main.zig \
  distro/packages/redbean/src/main.zig
git -C "$snapshot_repo" commit --quiet -m 'source baseline'
snapshot_base=$(git -C "$snapshot_repo" rev-parse HEAD)
printf 'updated profile\n' > "$snapshot_repo/distro/iso/profile.yaml"
printf 'DINX mark\n' > "$snapshot_repo/design/brand/mark.svg"
printf 'generated before build\n' > "$snapshot_repo/distro/packages/fixture/src/source.tar.gz"
for package in dinitui dinxpanel redbean; do
  mkdir -p "$snapshot_repo/distro/packages/$package/src/stage/bin"
  printf 'generated before build\n' > "$snapshot_repo/distro/packages/$package/src/stage/bin/$package"
done
dirty_snapshot_hash=$("$root/scripts/hash-dinx-source-tree.sh" "$snapshot_repo" "$snapshot_base")
git -C "$snapshot_repo" add -- distro/iso/profile.yaml
git -C "$snapshot_repo" commit --quiet -m 'commit source snapshot'
printf 'generated after clean\n' > "$snapshot_repo/distro/packages/fixture/src/source.tar.gz"
for package in dinitui dinxpanel redbean; do
  printf 'generated after build\n' > "$snapshot_repo/distro/packages/$package/src/stage/bin/$package"
done
committed_snapshot_hash=$("$root/scripts/hash-dinx-source-tree.sh" "$snapshot_repo" "$snapshot_base")
[[ "$dirty_snapshot_hash" == "$committed_snapshot_hash" ]] || {
  printf 'smoke_build_metadata: commit movement, generated source caches, or Zig staging output changed the source snapshot\n' >&2
  exit 1
}
printf 'changed DINX mark\n' > "$snapshot_repo/design/brand/mark.svg"
changed_snapshot_hash=$("$root/scripts/hash-dinx-source-tree.sh" "$snapshot_repo" "$snapshot_base")
[[ "$changed_snapshot_hash" != "$committed_snapshot_hash" ]] || {
  printf 'smoke_build_metadata: changed untracked source did not change the source snapshot\n' >&2
  exit 1
}

# Exercise validation in an isolated checkout, including a tracked change that
# is not one of the individually checksummed profile/configuration inputs.
validation_repo="$tmp_dir/metadata-validation"
validation_paths=(
  scripts/check_build_metadata.sh
  scripts/hash-dinx-source-tree.sh
  scripts/iso-tools/mksquashfs
  distro/iso/iso-profiles/dinx/profile.yaml
  distro/iso/iso-profiles/common/common.yaml
  distro/iso/iso-profiles/dinx/feature-groups.json
  distro/packages/deetty/source.env
)
mkdir -p "$validation_repo"
for path in "${validation_paths[@]}"; do
  mkdir -p "$validation_repo/$(dirname -- "$path")"
  cp -- "$root/$path" "$validation_repo/$path"
done
git init --quiet --initial-branch=main "$validation_repo"
git -C "$validation_repo" config user.name 'DINX metadata smoke'
git -C "$validation_repo" config user.email 'dinx-metadata-smoke@example.invalid'
git -C "$validation_repo" add -- .
git -C "$validation_repo" commit --quiet -m 'metadata validation baseline'
validation_commit=$(git -C "$validation_repo" rev-parse HEAD)
validation_source_sha=$("$validation_repo/scripts/hash-dinx-source-tree.sh" "$validation_repo" "$validation_commit")
validation_tracked_sha=$(git -C "$validation_repo" diff --binary "$validation_commit" -- | sha256sum | cut -d ' ' -f 1)
validation_metadata="$tmp_dir/validation-metadata.txt"
awk -v commit="$validation_commit" -v source_sha="$validation_source_sha" '
  /^commit=/ { print "commit=" commit; next }
  /^source_tree_sha256=/ { print "source_tree_sha256=" source_sha; next }
  { print }
' "$github_metadata" > "$validation_metadata"
validation_env=(
  "GITHUB_SHA=$zero_sha"
  "DINX_EXPECTED_COMMIT=$validation_commit"
  "DINX_EXPECTED_SOURCE_TREE_SHA256=$validation_source_sha"
  "DINX_EXPECTED_TRACKED_SOURCE_SHA256=$validation_tracked_sha"
)
env "${validation_env[@]}" "$validation_repo/scripts/check_build_metadata.sh" "$validation_metadata" >/dev/null
printf 'generated build diagnostic\n' > "$validation_repo/build-diagnostic.txt"
env "${validation_env[@]}" "$validation_repo/scripts/check_build_metadata.sh" "$validation_metadata" >/dev/null
printf '\n# tracked source corruption\n' >> "$validation_repo/scripts/hash-dinx-source-tree.sh"
if env "${validation_env[@]}" "$validation_repo/scripts/check_build_metadata.sh" "$validation_metadata" >/dev/null 2>&1; then
  printf 'smoke_build_metadata: pre-build snapshot hid tracked source corruption\n' >&2
  exit 1
fi


printf 'build_metadata_smoke binding=true local_source=true source_mismatch_rejected=true iso_mismatch_rejected=true expected_commit_snapshot=true tracked_corruption_rejected=true generated_untracked_outputs_allowed=true source_baseline_stable=true generated_caches_and_zig_staging_ignored=true untracked_sources_bound=true\n'
