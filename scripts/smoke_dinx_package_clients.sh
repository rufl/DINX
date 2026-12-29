#!/usr/bin/env bash
set -euo pipefail

repo_dir=${1:-}
fail() { printf 'smoke_dinx_package_clients: %s\n' "$*" >&2; exit 1; }
[[ -n "$repo_dir" ]] || fail "usage: $0 REPOSITORY_DIR"
[[ -d "$repo_dir" ]] || fail "repository directory does not exist: $repo_dir"
[[ $EUID -eq 0 ]] || fail 'root is required for an isolated pacman transaction'
for tool in bsdtar cmp gpg pacman pacman-key; do
  command -v "$tool" >/dev/null 2>&1 || fail "required command not found: $tool"
done

repo_dir=$(cd -- "$repo_dir" && pwd -P)
metadata="$repo_dir/dinx-repository-metadata.txt"
[[ -r "$metadata" ]] || fail 'repository metadata is missing'
fingerprint=$(awk -F= '$1 == "signing_fingerprint" { print toupper($2); exit }' "$metadata")
[[ "$fingerprint" =~ ^[A-F0-9]{40}$ ]] || fail 'repository signing fingerprint is invalid'
mapfile -d '' keyrings < <(find "$repo_dir" -maxdepth 1 -type f -name 'dinx-keyring-*.pkg.tar.zst' -print0)
[[ ${#keyrings[@]} -eq 1 ]] || fail 'expected exactly one packaged DINX keyring'

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT
bsdtar -xOf "${keyrings[0]}" usr/share/pacman/keyrings/dinx.gpg > "$work_dir/dinx.gpg"
[[ -s "$work_dir/dinx.gpg" ]] || fail 'packaged DINX public key is missing'
cmp -s "$work_dir/dinx.gpg" "$repo_dir/dinx-package-signing-key.gpg" \
  || fail 'packaged DINX keyring differs from published signing key'
actual=$(gpg --batch --show-keys --with-colons "$work_dir/dinx.gpg" \
  | awk -F: '$1 == "fpr" { print toupper($10); exit }')
[[ "$actual" == "$fingerprint" ]] || fail 'packaged DINX key fingerprint differs from repository metadata'

pacman_root="$work_dir/root"
pacman_gpg="$work_dir/pacman-gnupg"
install -d -m 700 "$pacman_gpg"
mkdir -p "$pacman_root/etc" "$pacman_root/var/cache/pacman/pkg" "$pacman_root/var/lib/pacman"
pacman-key --gpgdir "$pacman_gpg" --init >/dev/null
pacman-key --gpgdir "$pacman_gpg" --add "$work_dir/dinx.gpg" >/dev/null
pacman-key --gpgdir "$pacman_gpg" --lsign-key "$fingerprint" >/dev/null
cat > "$work_dir/pacman.conf" <<EOF
[options]
Architecture = auto
SigLevel = Required

[dinx]
SigLevel = Required
Server = file://$repo_dir
EOF
pacman_run() {
  pacman --root "$pacman_root" \
    --dbpath "$pacman_root/var/lib/pacman" \
    --cachedir "$pacman_root/var/cache/pacman/pkg" \
    --gpgdir "$pacman_gpg" \
    --config "$work_dir/pacman.conf" "$@"
}
pacman_run -Syy --noconfirm
# --nodeps twice isolates repository authentication from Artix dependency availability.
pacman_run -S --noconfirm --nodeps --nodeps --noscriptlet atlas-pm octopi
pacman_run -Q atlas-pm octopi
printf 'dinx_package_clients keyring=packaged database=verified atlas_pm=installed octopi=installed\n'
