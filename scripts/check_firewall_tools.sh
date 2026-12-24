#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'firewall_tools_contract: %s\n' "$*" >&2
  exit 1
}

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
cd "$repo_root"
profile=distro/iso/iso-profiles/dinx/profile.yaml
groups=distro/iso/iso-profiles/dinx/feature-groups.json
common=distro/iso/iso-profiles/common/common.yaml
builder=scripts/build-iso-container.sh
panel_pkg=distro/packages/dinxpanel/PKGBUILD
panel_src=distro/packages/dinxpanel/src/main.zig
iso_check=scripts/check-iso-content.sh
services_config=distro/iso/iso-profiles/dinx/root-overlay/etc/calamares/modules/services-artix.conf
boot_pkgbuild=distro/packages/dinx-boot-services/PKGBUILD
boot_rules=distro/packages/dinx-boot-services/dinx.nft

# firewalld stays installed for its on-demand GUI (firewall-config
# D-Bus-activates it); the always-on boot firewall is the nftables
# dinx-boot-services package instead of the resident Python daemon.
for package in firewalld firewall-config; do
  grep -Fqx "    - $package" "$profile" || fail "$package is missing from the rootfs profile"
  grep -Fq "\"$package\"" "$groups" || fail "$package is missing from the ISO feature groups"
done
[[ $(grep -Fxc '      - dinx-boot-services' "$profile") -eq 2 ]] \
  || fail 'DINX boot-services package is not installed for both rootfs and livefs'
[[ $(jq '[.inputs.profile_init[], .inputs.livefs[]] | map(select(. == "dinx-boot-services")) | length' "$groups") -eq 2 ]] \
  || fail 'DINX boot-services package is missing from profile_init/livefs input inventories'
for retired_init in firewalld-dinit dinx-firewalld-dinit bluez-dinit pipewire-dinit wireplumber-dinit pipewire-pulse-dinit tailscale-dinit; do
  [[ $(grep -Fxc "      - $retired_init" "$profile") -eq 0 ]] \
    || fail "$retired_init must not be boot-enabled anymore (D-Bus-activated or lazy instead)"
done
grep -Fqx 'pkgname=dinx-boot-services' "$boot_pkgbuild" \
  || fail 'DINX boot-services package name is incorrect'
grep -Fqx "depends=('dinit' 'nftables' 'kmod' 'util-linux')" "$boot_pkgbuild" \
  || fail 'DINX boot-services package dependencies are incorrect'
grep -Fq '  ln -s ../dinx-firewall "$pkgdir/etc/dinit.d/boot.d/dinx-firewall"' "$boot_pkgbuild" \
  || fail 'DINX boot-services package does not boot-enable the nftables firewall'
grep -Fq '  ln -s ../dinx-zram "$pkgdir/etc/dinit.d/boot.d/dinx-zram"' "$boot_pkgbuild" \
  || fail 'DINX boot-services package does not boot-enable zram swap'
grep -Fq 'build_package dinx-boot-services' "$builder" \
  || fail 'ISO builder does not build the DINX boot-services package'
firewalld_boot_overlay=distro/iso/iso-profiles/dinx/root-overlay/etc/dinit.d/boot.d/firewalld
[[ ! -L "$firewalld_boot_overlay" ]] \
  || fail 'Firewalld boot link is still in the dereferencing root overlay'
grep -Fq 'name: "dinx-firewall"' "$services_config" \
  || fail 'installed service policy does not enable the DINX nftables firewall'
if grep -Fq 'name: "firewalld"' "$services_config"; then
  fail 'installed service policy enables Firewalld instead of on-demand D-Bus activation'
fi
grep -Fq 'table inet dinx {' "$boot_rules" \
  || fail 'DINX nftables ruleset does not declare the dinx table'
grep -Fq 'type filter hook input priority 0; policy drop;' "$boot_rules" \
  || fail 'DINX nftables ruleset does not default-drop inbound traffic'

if grep -Fq 'iptables' "$profile" "$common" "$groups"; then
  fail 'iptables is an explicit ISO input; iproute2 may require it transitively for libxtables'
fi
if grep -Eq 'portmaster|libayatana-appindicator' "$profile" "$groups" "$common" "$builder" "$panel_pkg" "$panel_src"; then
  fail 'Portmaster or an exclusive runtime dependency remains in the active ISO inputs'
fi
if grep -Fqx '    - dinxpanel' "$profile"; then
  grep -Fq 'build_package dinxpanel' "$builder" || fail 'ISO builder does not build DINXPanel'
  grep -Fq 'firewalld firewall-config firewalld-dinit' "$panel_pkg" || fail 'DINXPanel does not require Firewalld, its GUI and Dinit service'
  grep -Fq 'Manage network access with Firewalld' "$panel_src" || fail 'DINXPanel firewall action is not labeled for Firewalld'
  grep -Fq 'launch(&.{"firewall-config"})' "$panel_src" || fail 'DINXPanel does not launch firewall-config'
fi

for required_path in \
  'usr/bin/firewalld' \
  'usr/bin/firewall-cmd' \
  'usr/bin/firewall-config' \
  'etc/dinit.d/boot.d/dinx-firewall -> ../dinx-firewall' \
  'etc/dinit.d/boot.d/dinx-zram -> ../dinx-zram' \
  'usr/local/libexec/dinx-nft-firewall' \
  'usr/local/libexec/dinx-zram-setup' \
  'etc/nftables.d/dinx.nft' \
  'usr/share/dbus-1/system-services/org.bluez.service'; do
  grep -Fq "$required_path" "$iso_check" || fail "ISO content checker does not require $required_path"
done
for retired_path in \
  'usr/bin/portmaster' \
  'usr/lib/portmaster/portmaster-core' \
  'etc/dinit.d/portmaster' \
  'usr/share/applications/portmaster.desktop' \
  'usr/bin/opensnitchd' \
  'usr/bin/opensnitch-ui' \
  'etc/opensnitchd/default-config.json' \
  'etc/dinit.d/opensnitchd' \
  'etc/dinit.d/boot.d/opensnitchd' \
  'etc/xdg/autostart/opensnitch-ui.desktop'; do
  grep -Fq "$retired_path" "$iso_check" || fail "ISO content checker does not reject $retired_path"
done
printf 'firewall_tools_contract firewalld=true firewall_config=true service=nftables+dinit boot_enabled=dinx-boot-services(rootfs+livefs) firewalld_boot_enabled=false bluetooth=dbus-activated audio=socket-activated zram=true opensnitch=removed explicit_inputs_exclude=portmaster,iptables,libayatana-appindicator,webkit2gtk\n'
