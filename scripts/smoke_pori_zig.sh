#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
source "$root/distro/packages/pori/source.env"
zig_bin=${ZIG:-zig}
command -v "$zig_bin" >/dev/null 2>&1 || {
  printf 'smoke_pori_zig: missing Zig compiler: %s\n' "$zig_bin" >&2
  exit 1
}
expected_zig_version=0.17.0
zig_version=$("$zig_bin" version)
[[ "$zig_version" == "$expected_zig_version" ]] || {
  printf 'smoke_pori_zig: expected Zig %s, found %s\n' "$expected_zig_version" "$zig_version" >&2
  exit 1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"$zig_bin" test "$root/distro/packages/pori/pori-i18n.zig" \
  --cache-dir "$tmp/zig-cache" \
  --global-cache-dir "$tmp/zig-global-cache"

archive="$tmp/pori-${PORI_VERSION}.tar.gz"
curl --fail --silent --show-error --location --retry 3 \
  --output "$archive" \
  "${PORI_REPOSITORY}/archive/refs/tags/v${PORI_VERSION}.tar.gz"
printf '%s  %s\n' "$PORI_SOURCE_SHA256" "$archive" | sha256sum -c - >/dev/null
tar -xzf "$archive" -C "$tmp"

# Exercise the exact local inputs and patch sequence used by makepkg.
(
  startdir="$root/distro/packages/pori"
  source "$startdir/PKGBUILD"
  for index in "${!source[@]}"; do
    case "${source[index]}" in
      *'::'*) continue ;;
    esac
    printf '%s  %s\n' "${sha256sums[index]}" "$startdir/${source[index]}" | sha256sum -c - >/dev/null
  done
  cd "$tmp/Pori-${PORI_VERSION}"
  for component in units privops watch; do
    cp "$startdir/$component-dinit.zig" "Pori.Ui/src/services/$component.zig"
  done
  cp "$startdir/pori-i18n.zig" Pori.Ui/src/helpers/i18n.zig
  for patch_file in pori-dinit.patch pori-refresh.patch pori-memory.patch pori-i18n.patch pori-dark.patch; do
    patch --fuzz=0 --forward --strip=1 < "$startdir/$patch_file" >/dev/null
  done
)

mkdir -p "$tmp/src/services" "$tmp/src/helpers"
cp -a "$tmp/Pori-${PORI_VERSION}/Pori.Ui/src/helpers/." "$tmp/src/helpers/"
install -Dm644 "$root/distro/packages/pori/pori-i18n.zig" "$tmp/src/helpers/i18n.zig"
for source in privops-dinit units-dinit watch-dinit; do
  install -Dm644 "$root/distro/packages/pori/${source}.zig" "$tmp/src/services/${source}.zig"
done
cat > "$tmp/src/services/devices.zig" <<'EOF'
pub const Device = struct {
    name: []const u8,
    path: []const u8,
    dev: []const u8,
    fs_type: []const u8,
    fs_version: []const u8,
    label: []const u8,
    uuid: []const u8,
    size: u64,
    read_only: bool,
    mount_points: []const []const u8,
    parent: []const u8,
    parent_size: u64,
    table_type: []const u8,
    partition_number: u32,
    partition_count: u32,
};
EOF

cat > "$tmp/src/main.zig" <<'EOF'
const std = @import("std");
const env = @import("helpers/env.zig");
const i18n = @import("helpers/i18n.zig");
const privops = @import("services/privops-dinit.zig");
const units = @import("services/units-dinit.zig");
const watch = @import("services/watch-dinit.zig");

test "Pori follows DINX language selection" {
  env.set("DINX_APP_LANGUAGE", "pt-BR", true);
  try std.testing.expectEqualStrings("Cancelar", i18n.translate("Cancel"));
  const pt = try i18n.translateFormatted(std.testing.allocator, "Mount {s}", "Mount sda1");
  defer std.testing.allocator.free(pt);
  try std.testing.expectEqualStrings("Montar sda1", pt);

  env.set("DINX_APP_LANGUAGE", "pt-PT", true);
  try std.testing.expectEqualStrings("Cancelar", i18n.translate("Cancel"));

  env.set("DINX_APP_LANGUAGE", "es", true);
  try std.testing.expectEqualStrings("Cancelar", i18n.translate("Cancel"));
  const es = try i18n.translateFormatted(std.testing.allocator, "Mount {s}", "Mount sda1");
  defer std.testing.allocator.free(es);
  try std.testing.expectEqualStrings("Montar sda1", es);
}

comptime {
  _ = privops;
  _ = units;
  _ = watch;
}
EOF

"$zig_bin" test "$tmp/src/main.zig" -lc \
  --cache-dir "$tmp/zig-cache" \
  --global-cache-dir "$tmp/zig-global-cache"
printf 'pori_zig_smoke version=%s source_pinned=true privops=true units=true watch=true i18n=true package_sources=true\n' "$PORI_VERSION"
