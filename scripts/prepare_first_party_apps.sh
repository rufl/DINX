#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_env="$repo_root/distro/packages/deetty/source.env"
package_dir="$repo_root/distro/packages/deetty"
source_dir=${1:-"$repo_root/third_party/deetty"}

fail() {
  printf 'prepare_first_party_apps: %s\n' "$*" >&2
  exit 1
}

read_source_value() {
  local key=$1
  sed -n "s/^${key}=//p" "$source_env" | head -n 1
}

[[ -r "$source_env" ]] || fail "missing source contract: $source_env"
[[ $# -le 1 ]] || fail "usage: $0 [SOURCE_CHECKOUT]"
command -v git >/dev/null 2>&1 || fail 'git is required'
command -v gzip >/dev/null 2>&1 || fail 'gzip is required'
command -v sha256sum >/dev/null 2>&1 || fail 'sha256sum is required'
command -v mktemp >/dev/null 2>&1 || fail 'mktemp is required'
command -v tar >/dev/null 2>&1 || fail 'tar is required'
version=$(read_source_value DEETTY_VERSION)
repository=$(read_source_value DEETTY_REPOSITORY)
ref=$(read_source_value DEETTY_REF)
expected_sha=$(read_source_value DEETTY_SOURCE_SHA256)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "invalid version: $version"
[[ "$repository" == https://github.com/rufl/DEETTY.git ]] || fail "unexpected repository: $repository"
[[ "$ref" =~ ^[0-9a-f]{40}$ ]] || fail "invalid source ref: $ref"
[[ "$expected_sha" =~ ^[0-9a-f]{64}$ ]] || fail "invalid source sha256: $expected_sha"
[[ -d "$source_dir" ]] || fail "source checkout not found: $source_dir"
actual_ref=$(git -C "$source_dir" rev-parse HEAD 2>/dev/null) ||
  fail "not a git checkout: $source_dir"
[[ "$actual_ref" == "$ref" ]] ||
  fail "source ref mismatch expected=$ref actual=$actual_ref"
git -C "$source_dir" diff --quiet HEAD -- ||
  fail "source checkout has tracked changes: $source_dir"
archive="$package_dir/deetty-$version.tar.gz"
tmp_archive=$(mktemp "$package_dir/.deetty-source.XXXXXX")
cleanup() {
  [[ -z "$tmp_archive" ]] || rm -f -- "$tmp_archive"
}
trap cleanup EXIT HUP INT TERM

git -C "$source_dir" archive \
  --format=tar \
  --prefix="deetty-$version/" \
  "$ref" | gzip -n >"$tmp_archive"

actual_sha=$(sha256sum "$tmp_archive" | awk '{print $1}')
[[ "$actual_sha" == "$expected_sha" ]] ||
  fail "source sha256 mismatch expected=$expected_sha actual=$actual_sha"
chmod 0644 "$tmp_archive"
mv -f -- "$tmp_archive" "$archive"
tmp_archive=
if [[ -d "$repo_root/distro/packages/dintor" ]]; then
  cp -f -- "$archive" "$repo_root/distro/packages/dintor/dintor-$version.tar.gz"
  chmod 0644 "$repo_root/distro/packages/dintor/dintor-$version.tar.gz"
fi

printf 'first_party_apps package=deetty source=Deetty version=%s ref=%s sha256=%s archive=%s dintor_included=true\n' \
  "$version" "$ref" "$actual_sha" "$archive"
