# P0 trigger: force workflow dispatch via path-match
# P0 full build trigger: 2026-11-18-3
#!/usr/bin/env bash
set -euo pipefail

host_uid=${DINX_HOST_UID:-}
host_gid=${DINX_HOST_GID:-}
build_uid=
build_gid=
repo_pid=
optional_build_pids=()
builder_started=$SECONDS
finish() {
  local status=$?
  local elapsed=$((SECONDS - builder_started))
  local path pid
  trap - EXIT
  for pid in "${optional_build_pids[@]}"; do
    if kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
    fi
    wait "$pid" 2>/dev/null || true
  done
  if [[ -n "$repo_pid" ]]; then
    kill "$repo_pid" 2>/dev/null || true
  fi
  if [[ "$host_uid" =~ ^[0-9]+$ && "$host_gid" =~ ^[0-9]+$ ]]; then
    for path in "${DINX_ISO_OUTPUT:-}" "${DINX_PACKAGE_OUTPUT:-}" /var/lib/artools/buildiso /var/cache/dinx /workspace/distro/packages; do
      [[ -n "$path" && -e "$path" ]] || continue
      if [[ "$path" == /var/lib/artools/buildiso \
        && ( ( "$status" -eq 0 && "${DINX_REMOVE_CHROOTS_AFTER_BUILD:-false}" == true ) \
          || "${DINX_PACKAGE_REPOSITORY_ONLY:-false}" == true ) ]]; then
        continue
      fi
      if [[ "$host_uid" == "$build_uid" && "$host_gid" == "$build_gid" \
        && ( "$path" == /var/cache/dinx || "$path" == /workspace/distro/packages ) ]]; then
        continue
      fi
      local chown_started=$SECONDS
      if ! chown -R -- "$host_uid:$host_gid" "$path"; then
        printf 'build-iso-container: failed to restore ownership of %s\n' "$path" >&2
        (( status != 0 )) || status=1
      else
        printf 'dinx-build-timing phase=ownership-restore path=%s elapsed_seconds=%s exit_status=0\n' \
          "$path" "$((SECONDS - chown_started))"
      fi
    done
  fi
  printf 'dinx-build-timing phase=container-total elapsed_seconds=%s exit_status=%s\n' "$elapsed" "$status"
  exit "$status"
}
trap finish EXIT
              set -euxo pipefail
              package_repository_only=${DINX_PACKAGE_REPOSITORY_ONLY:-false}
              [[ "$package_repository_only" == true || "$package_repository_only" == false ]]
              DINX_ARTIX_IMAGE="${DINX_ARTIX_IMAGE:-artixlinux/artixlinux@sha256:e746e31ffe48f9526759711de0a3bc4cb7a8f61d7339dc9b11fe6bee4a722507}"
              export DINX_ARTIX_IMAGE
              : "${DINX_BUILDER_RECIPE_SHA256:?builder recipe checksum was not forwarded}"
              : "${DINX_BUILDER_IMAGE_ID:?builder image ID was not forwarded}"
              : "${DINX_BUILDER_REFRESH_DATE:?builder refresh date was not forwarded}"
              [[ "$DINX_BUILDER_RECIPE_SHA256" =~ ^[0-9a-f]{64}$ ]]
              [[ "$DINX_BUILDER_IMAGE_ID" =~ ^sha256:[0-9a-f]{64}$ ]]
              [[ "$DINX_BUILDER_REFRESH_DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]
              artix_mirrorlist_source=official-artix-https-tier1
              {
                printf '%s\n' '# DINX official Artix HTTPS mirrors'
                printf '%s\n' 'Server = https://mirror2.artixlinux.org/$repo/os/$arch'
                printf '%s\n' 'Server = https://mirror3.artixlinux.org/repos/$repo/os/$arch'
              } > /etc/pacman.d/mirrorlist
              grep -Eq '^Server = https://' /etc/pacman.d/mirrorlist
              builder_mirrorlist_source="$artix_mirrorlist_source"
              pacman_retry() {
                local attempt
                for attempt in 1 2 3; do
                  if pacman "$@"; then
                    return 0
                  fi
                  if [[ "$attempt" -lt 3 ]]; then
                    sleep 15
                  fi
                done
                return 1
              }
              source /workspace/scripts/lib/pacman-local-install.sh
              source /workspace/scripts/lib/dinx-package-artifact-cache.sh
              builder_image_verify_started=$SECONDS
              builder_image_marker=/etc/dinx-builder-image/metadata
              grep -Fqx "artix_image=$DINX_ARTIX_IMAGE" "$builder_image_marker"
              grep -Fqx "recipe_sha256=$DINX_BUILDER_RECIPE_SHA256" "$builder_image_marker"
              grep -Fqx "refresh_date=$DINX_BUILDER_REFRESH_DATE" "$builder_image_marker"
              command -v buildiso >/dev/null
              scripts/check_iso_builder_packages.sh /workspace/scripts/iso-builder/packages.txt
              scripts/check_artix_initcpio_patch.sh --check-installed
              printf 'dinx-build-timing phase=builder-image-verify elapsed_seconds=%s exit_status=0 image_id=%s\n' \
                "$((SECONDS - builder_image_verify_started))" "$DINX_BUILDER_IMAGE_ID"
              update-mime-database /usr/share/mime
              mkdir -p /usr/lib/gdk-pixbuf-2.0/2.10.0
              gdk-pixbuf-query-loaders --update-cache
              toolchain_started=$SECONDS
              zig_version=0.17.0
              zig_archive="zig-x86_64-linux-${zig_version}.tar.xz"
              zig_sha256=1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026
              toolchain_cache="${DINX_BUILD_CACHE_DIR:-/var/cache/dinx}/toolchains"
              toolchain_extraction_cache="$toolchain_cache/extracted"
              mkdir -p "$toolchain_cache" "$toolchain_extraction_cache"
              toolchain_dirty_marker=${DINX_TOOLCHAIN_CACHE_DIRTY_MARKER:-${DINX_CACHE_DIRTY_MARKER:-}}
              zig_archive_path="$toolchain_cache/$zig_archive"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-download.sh \
                  "$zig_archive_path" \
                  "https://ziglang.org/download/${zig_version}/${zig_archive}" \
                  "$zig_sha256"
              zig_root="$toolchain_extraction_cache/zig-${zig_version}-${zig_sha256}"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-extract.sh \
                  "$zig_archive_path" "$zig_sha256" "$zig_version" zig "$zig_root"
              export PATH="$zig_root:$PATH"
              printf "zig_version=%s\n" "$(zig version)"
              # Zig 0.16 is required by phyto, dome, kwm and kwim. The pin
              # lives here rather than in a package's source.env because it is
              # a builder toolchain, not a package source.
              zig016_version=0.16.0
              zig016_archive="zig-x86_64-linux-${zig016_version}.tar.xz"
              zig016_sha256=70e49664a74374b48b51e6f3fdfbf437f6395d42509050588bd49abe52ba3d00
              zig016_archive_path="$toolchain_cache/$zig016_archive"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-download.sh \
                  "$zig016_archive_path" \
                  "https://ziglang.org/download/${zig016_version}/${zig016_archive}" \
                  "$zig016_sha256"
              zig016_root="$toolchain_extraction_cache/zig-${zig016_version}-${zig016_sha256}"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-extract.sh \
                  "$zig016_archive_path" "$zig016_sha256" \
                  "$zig016_version" zig "$zig016_root"
              bun_version=1.4.5
              bun_archive="bun-linux-x64-${bun_version}.zip"
              bun_sha256=94559b3b528995a49452f9f2404cec74f2efd7d06e0a000a8cd214b02c3666eb
              bun_archive_path="$toolchain_cache/$bun_archive"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-download.sh \
                  "$bun_archive_path" \
                  "https://github.com/oven-sh/bun/releases/download/bun-v${bun_version}/bun-linux-x64.zip" \
                  "$bun_sha256"
              bun_root="$toolchain_extraction_cache/bun-${bun_version}-${bun_sha256}"
              if [[ ! -x "$bun_root/bun" ]] \
                || [[ "$("$bun_root/bun" --version 2>/dev/null)" != "$bun_version" ]]; then
                rm -rf -- "$bun_root"
                bun_extract_root=$(mktemp -d "$toolchain_extraction_cache/.bun.XXXXXXXX")
                bsdtar -xf "$bun_archive_path" -C "$bun_extract_root"
                install -d -- "$bun_root"
                install -m 0755 "$bun_extract_root/bun-linux-x64/bun" "$bun_root/bun"
                rm -rf -- "$bun_extract_root"
              fi
              export PATH="$bun_root:$PATH"
              printf "bun_version=%s\n" "$(bun --version)"

              # KWM and KWIM build.zig still read the Build.build_root field that
              # Zig 0.17 removed, so they compile against a verified 0.16 toolchain.
              kwm_zig_version=0.16.0
              kwm_zig_archive="zig-x86_64-linux-${kwm_zig_version}.tar.xz"
              kwm_zig_sha256=70e49664a74374b48b51e6f3fdfbf437f6395d42509050588bd49abe52ba3d00
              kwm_zig_archive_path="$toolchain_cache/$kwm_zig_archive"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-download.sh \
                  "$kwm_zig_archive_path" \
                  "https://ziglang.org/download/${kwm_zig_version}/${kwm_zig_archive}" \
                  "$kwm_zig_sha256"
              kwm_zig_root="$toolchain_extraction_cache/zig-${kwm_zig_version}-${kwm_zig_sha256}"
              DINX_CACHE_DIRTY_MARKER="$toolchain_dirty_marker" \
                scripts/cache-verified-extract.sh \
                  "$kwm_zig_archive_path" "$kwm_zig_sha256" "$kwm_zig_version" zig "$kwm_zig_root"

              package_repo=${DINX_PACKAGE_OUTPUT:-/workspace/dist/packages}
              rm -rf "$package_repo"
              mkdir -p "$package_repo"
              makepkg_base_conf=/tmp/dinx-makepkg-base.conf
              cp /etc/makepkg.conf "$makepkg_base_conf"
              makepkg_base_conf_sha256=$(sha256sum "$makepkg_base_conf" | cut -d " " -f 1)
              makepkg_source_cache=/var/cache/dinx/makepkg-sources
              cargo_cache=/var/cache/dinx/cargo
              cargo_target_cache=/var/cache/dinx/cargo-target
              zig_cache=/var/cache/dinx/zig
              package_artifact_cache=/var/cache/dinx/package-artifacts
              mkdir -p "$makepkg_source_cache" "$cargo_cache" "$cargo_target_cache" \
                "$zig_cache" "$package_artifact_cache"
              chmod 644 "$makepkg_base_conf"
              useradd --create-home --user-group dinxbuild
              build_uid=$(id -u dinxbuild)
              build_gid=$(id -g dinxbuild)
              if [[ "$build_uid" == "$host_uid" && "$build_gid" == "$host_gid" ]]; then
                chown dinxbuild:dinxbuild \
                  "$package_repo" "$makepkg_source_cache" "$cargo_cache" "$cargo_target_cache" "$zig_cache" "$package_artifact_cache"
              else
                chown -R dinxbuild:dinxbuild \
                  /workspace/distro/packages "$package_repo" "$makepkg_source_cache" "$cargo_cache" \
                  "$cargo_target_cache" "$zig_cache" "$package_artifact_cache"
              fi
              signing_home=/tmp/dinx-package-signing
              rm -rf "$signing_home"
              install -d -m 700 "$signing_home"
              package_repository_channel=ci
              package_signing_mode=ephemeral-ci
              if [[ "${DINX_REQUIRE_PERSISTENT_PACKAGE_SIGNING:-false}" == true ]]; then
                set +x
                package_key_present=false
                if [[ -n "${DINX_PACKAGE_SIGNING_KEY:-}" ]]; then
                  package_key_present=true
                fi
                set -x
                if [[ "$package_key_present" != true ]]; then
                  printf 'A persistent DINX_PACKAGE_SIGNING_KEY is required for this release build.\n' >&2
                  exit 1
                fi
                package_repository_channel=stable
                package_signing_mode=persistent
                signing_key_file="$signing_home/private.asc"
                set +x
                printf '%s\n' "$DINX_PACKAGE_SIGNING_KEY" > "$signing_key_file"
                gpg --batch --homedir "$signing_home" --import "$signing_key_file" >/dev/null
                rm -f "$signing_key_file"
                set -x
              else
                printf '%s\n' \
                  '%no-protection' \
                  'Key-Type: RSA' \
                  'Key-Length: 3072' \
                  'Name-Real: DINX CI package repository' \
                  'Name-Email: ci@dinx.invalid' \
                  'Expire-Date: 0' \
                  '%commit' \
                  > "$signing_home/keyparams"
                gpg --batch --homedir "$signing_home" --generate-key "$signing_home/keyparams" >/dev/null
              fi
              signing_key=$(gpg --batch --homedir "$signing_home" --with-colons --list-secret-keys \
                | awk -F: '$1 == "fpr" { print $10; exit }')
              [[ "$signing_key" =~ ^[A-Fa-f0-9]{40}$ ]]
              if [[ -n "${DINX_PACKAGE_SIGNING_FINGERPRINT:-}" ]]; then
                [[ "${signing_key,,}" == "${DINX_PACKAGE_SIGNING_FINGERPRINT,,}" ]] \
                  || { printf 'DINX_PACKAGE_SIGNING_FINGERPRINT does not match the imported key.\n' >&2; exit 1; }
              fi
              gpg --batch --homedir "$signing_home" --export "$signing_key" \
                > "$package_repo/dinx-package-signing-key.gpg"
              chown -R dinxbuild:dinxbuild "$signing_home"
              pacman-key --init
              pacman-key --add "$package_repo/dinx-package-signing-key.gpg"
              pacman-key --lsign-key "$signing_key"
              package_cache_as_build_user() {
                local operation="$1"
                shift
                runuser -u dinxbuild -- bash -c '
                  set -euo pipefail
                  source "$1"
                  operation=$2
                  shift 2
                  "$operation" "$@"
                ' _ /workspace/scripts/lib/dinx-package-artifact-cache.sh "$operation" "$@"
              }


              prepare_wizp_lean() {
                local wizp_source_root=/tmp/dinx-wizp-source
                local wizp_runtime_root=/tmp/dinx-eurooffice-runtime
                local wizp_output_root=/tmp/dinx-wizp-lean-package
                local wizp_source_archive
                local wizp_source_stage
                source /workspace/distro/packages/wizp-lean/source.env
                : "${DINX_EUROOFFICE_SQUASHFS:?EuroOffice squashfs is required for wizp-lean}"
                [[ -s "$DINX_EUROOFFICE_SQUASHFS" ]] || {
                  printf 'build-iso-container: EuroOffice squashfs is missing: %s\n' \
                    "$DINX_EUROOFFICE_SQUASHFS" >&2
                  return 1
                }
                wizp_source_stage="$makepkg_source_cache/wizp-lean"
                wizp_source_archive="$wizp_source_stage/${WIZP_VERSION}-${WIZP_SOURCE_COMMIT}.tar.gz"
                scripts/cache-verified-download.sh \
                  "$wizp_source_archive" "$WIZP_SOURCE_URL" "$WIZP_SOURCE_SHA256"
                rm -rf -- "$wizp_source_root" "$wizp_runtime_root" "$wizp_output_root"
                mkdir -p -- "$wizp_source_root"
                tar -xzf "$wizp_source_archive" --strip-components=1 -C "$wizp_source_root"
                unsquashfs -no-progress -d "$wizp_runtime_root" "$DINX_EUROOFFICE_SQUASHFS" >/dev/null
                [[ -f "$wizp_runtime_root/opt/eurooffice/libcef.so" ]] || {
                  printf 'build-iso-container: EuroOffice squashfs lacks /opt/eurooffice/libcef.so\n' >&2
                  return 1
                }
                chown -R dinxbuild:dinxbuild "$wizp_source_root" "$wizp_runtime_root"
                runuser -u dinxbuild -- env \
                  WIZP_SOURCE_DIR="$wizp_source_root" \
                  WIZP_SOURCE_COMMIT="$WIZP_SOURCE_COMMIT" \
                  WIZP_LEAN_OUTPUT_DIR="$wizp_output_root" \
                  EUROOFFICE_ROOT="$wizp_runtime_root/opt/eurooffice" \
                  bash /workspace/distro/packages/wizp-lean/build.sh
                [[ -x "$wizp_output_root/bin/launcher" ]]
              }

              build_package() {
                local package_name="$1"
                local package_dir="/workspace/distro/packages/$package_name"
                local package_started=$SECONDS
                local package_output="/tmp/dinx-package-output/$package_name"
                local package_source_cache="$makepkg_source_cache/$package_name"
                local package_makepkg_conf="/tmp/dinx-makepkg-$package_name.conf"
                local status archive archive_name installed_packages_sha256 cache_key force_source_build
                local -a extra_env=(
                  "CARGO_HOME=/var/cache/dinx/cargo"
                  "CARGO_TARGET_DIR=/var/cache/dinx/cargo-target/$package_name"
                  "ZIG_GLOBAL_CACHE_DIR=/var/cache/dinx/zig/$package_name"
                )
                local -a makepkg_options=(--nodeps --nocheck --noconfirm)
                local -a package_archives=()
                case "$package_name" in
                  dinitui|dinxpanel|redbean|dinx-dock|dinx-first-run)
                    # These packages build directly from checked-in source trees.
                    ;;
                  *)
                    makepkg_options+=(--clean)
                    ;;
                esac
                force_source_build=${DINX_FORCE_REBUILD:-false}
                if [[ "$package_name" == dinx-live-autologin ]]; then
                  force_source_build=true
                fi
                if [[ "$package_name" == deetty ]]; then
                  extra_env+=(GLYCIN_DISABLE_SANDBOX=i-know-the-risks)
                  makepkg_options+=(--cleanbuild)
                fi
                if [[ "$package_name" == cyan-skillfish-governor-smu ]]; then
                  extra_env+=(CARGO_BUILD_JOBS=1)
                fi
                if [[ "$package_name" == kwm || "$package_name" == kwim ]]; then
                  extra_env+=("ZIG=$zig016_root/zig")
                elif [[ "$package_name" == pori ]]; then
                  extra_env+=("ZIG=$zig_root/zig")
                elif [[ "$package_name" == wizp-lean ]]; then
                  extra_env+=("WIZP_PACKAGE_DIR=/tmp/dinx-wizp-lean-package")
                fi

                installed_packages_sha256=$(pacman -Q | LC_ALL=C sort | sha256sum)
                installed_packages_sha256=${installed_packages_sha256%% *}
                cache_key=$(dinx_package_cache_key \
                  "$package_name" "$package_dir" "$makepkg_base_conf_sha256" \
                  "$package_cache_recipe_sha256" "$installed_packages_sha256" /workspace \
                  "${makepkg_options[@]}" -- "${extra_env[@]}")
                if [[ "$precompiled_only" != true ]]; then
                  if package_cache_as_build_user dinx_package_cache_restore \
                    "$package_artifact_cache" "$package_name" "$cache_key" "$package_repo" "$signing_home"; then
                    printf 'dinx-build-timing package=%s elapsed_seconds=%s exit_status=0 cache=hit\n' \
                      "$package_name" "$((SECONDS - package_started))"
                    return 0
                  else
                    status=$?
                    if [[ "$status" -ne 1 ]]; then
                      printf 'dinx-build-timing package=%s elapsed_seconds=%s exit_status=%s cache=error\n' \
                        "$package_name" "$((SECONDS - package_started))" "$status"
                      return "$status"
                    fi
                  fi
                fi
                if [[ "$force_source_build" != true ]]; then
                  local -a precompiled_candidates=()
                  local all_candidates_found=true
                  local candidate_archive expected_path
                  if [[ "$precompiled_only" == true ]]; then
                    mapfile -t precompiled_candidates < <(find /var/cache/pacman/pkg -maxdepth 1 -type f -name "$package_name-*.pkg.tar.zst" -print)
                    [[ "${#precompiled_candidates[@]}" -eq 1 ]] || all_candidates_found=false
                  else
                    while IFS= read -r expected_path; do
                      [[ -n "$expected_path" ]] || continue
                      candidate_archive="/var/cache/pacman/pkg/$(basename -- "$expected_path")"
                      if [[ -f "$candidate_archive" && ! -L "$candidate_archive" ]]; then
                        precompiled_candidates+=("$candidate_archive")
                      else
                        all_candidates_found=false
                        break
                      fi
                    done < <(cd "$package_dir" && runuser -u dinxbuild -- makepkg --packagelist 2>/dev/null || true)
                  fi

                  if [[ "$all_candidates_found" == true && ${#precompiled_candidates[@]} -gt 0 ]]; then
                    if package_cache_as_build_user dinx_package_cache_store \
                      "$package_artifact_cache" "$package_name" "$cache_key" "${precompiled_candidates[@]}" \
                      && package_cache_as_build_user dinx_package_cache_restore \
                        "$package_artifact_cache" "$package_name" "$cache_key" "$package_repo" "$signing_home"; then
                      printf 'dinx-build-timing package=%s elapsed_seconds=%s exit_status=0 cache=precompiled-hit\n' \
                        "$package_name" "$((SECONDS - package_started))"
                      return 0
                    fi
                  fi
                fi
                if [[ "$precompiled_only" == true ]]; then
                  printf 'build-iso-container: required precompiled package unavailable: %s\n' "$package_name" >&2
                  return 1
                fi
                if [[ -n ${DINX_CACHE_DIRTY_MARKER:-} ]]; then
                  touch -- "$DINX_CACHE_DIRTY_MARKER"
                fi
                if [[ "$package_name" == wizp-lean ]]; then
                  prepare_wizp_lean
                fi
                rm -rf -- "$package_output"
                mkdir -p -- "$package_output" "$package_source_cache" \
                  "$cargo_target_cache/$package_name" "$zig_cache/$package_name"
                chown -R dinxbuild:dinxbuild \
                  "$package_output" "$package_source_cache" \
                  "$cargo_target_cache/$package_name" "$zig_cache/$package_name"
                cp -- "$makepkg_base_conf" "$package_makepkg_conf"
                printf '%q\n' "PKGDEST=$package_output" "SRCDEST=$package_source_cache" \
                  >> "$package_makepkg_conf"
                chmod 644 "$package_makepkg_conf"
                if (
                  cd "$package_dir"
                  runuser -u dinxbuild -- env "${extra_env[@]}" \
                    MAKEPKG_CONF="$package_makepkg_conf" \
                    GNUPGHOME="$signing_home" \
                    makepkg "${makepkg_options[@]}" \
                    --sign --key "$signing_key"
                ); then
                  mapfile -d '' package_archives < <(
                    find "$package_output" -maxdepth 1 -type f -name '*.pkg.tar.zst' -print0
                  )
                  if ((${#package_archives[@]} == 0)); then
                    printf 'build-iso-container: makepkg produced no package archive for %s\n' "$package_name" >&2
                    return 1
                  fi
                  for archive in "${package_archives[@]}"; do
                    [[ -f "$archive.sig" && ! -L "$archive.sig" ]] || {
                      printf 'build-iso-container: makepkg produced no signature for %s\n' "$archive" >&2
                      return 1
                    }
                  done
                  if package_cache_as_build_user dinx_package_cache_store \
                    "$package_artifact_cache" "$package_name" "$cache_key" "${package_archives[@]}"; then
                    if [[ -n ${DINX_PACKAGE_CACHE_DIRTY_MARKER:-} ]]; then
                      touch -- "$DINX_PACKAGE_CACHE_DIRTY_MARKER"
                    fi
                  else
                    printf 'dinx-package-cache: store skipped package=%s key=%s\n' "$package_name" "$cache_key" >&2
                  fi
                  for archive in "${package_archives[@]}"; do
                    archive_name=$(basename -- "$archive")
                    mv -- "$archive" "$package_repo/$archive_name"
                    mv -- "$archive.sig" "$package_repo/$archive_name.sig"
                  done
                  rm -rf -- "$package_output"
                  printf 'dinx-build-timing package=%s elapsed_seconds=%s exit_status=0 cache=miss\n' \
                    "$package_name" "$((SECONDS - package_started))"
                else
                  status=$?
                  printf 'dinx-build-timing package=%s elapsed_seconds=%s exit_status=%s cache=miss\n' \
                    "$package_name" "$((SECONDS - package_started))" "$status"
                  return "$status"
                fi
              }
              package_cache_recipe_sha256=$(
                { declare -f package_cache_as_build_user; declare -f prepare_wizp_lean; \
                  declare -f build_package; } | sha256sum
              )
              package_cache_recipe_sha256=${package_cache_recipe_sha256%% *}
              repository_seed_started=$SECONDS
              build_package ghostty-vt-runtime
              ghostty_vt_package=$(find "$package_repo" -maxdepth 1 -type f -name 'ghostty-vt-runtime-*.pkg.tar.zst' -print -quit)
              [[ -n "$ghostty_vt_package" ]]
              pacman -Rdd --noconfirm ghostty
              pacman_install_local "$ghostty_vt_package"
              scripts/check_ghostty_vt_runtime.sh "$ghostty_vt_package"
              source /workspace/distro/packages/deetty/source.env
              [[ -n "$DEETTY_VERSION" ]]
              icon_svg=/tmp/dinx-dintor-icon.svg
              icon_png=/usr/share/icons/hicolor/128x128/apps/org.dinx.Dintor.png
              tar -xOf \
                "/workspace/distro/packages/deetty/deetty-${DEETTY_VERSION}.tar.gz" \
                "deetty-${DEETTY_VERSION}/resources/com.deetty.NoctEd.svg" \
                > "$icon_svg"
              mkdir -p "$(dirname "$icon_png")"
              rsvg-convert -w 128 -h 128 -o "$icon_png" "$icon_svg"
              gtk-update-icon-cache -f /usr/share/icons/hicolor
              rm -f "$icon_svg"
              # Artix btop ships file capabilities. The disposable builder's restricted makepkg
              # environment rejects that executable; the ISO installs its own btop package.
              btop_path=$(command -v btop)
              btop_capability=$(getcap "$btop_path")
              if [[ -n "$btop_capability" ]]; then
                setcap -r "$btop_path"
              fi
              [[ -z $(getcap "$btop_path") ]] || {
                printf 'build-iso-container: could not clear builder btop file capabilities: %s\n' "$btop_path" >&2
                exit 1
              }
              build_package turnstile
              build_package dinx-plymouth-theme
              pacman_install_local "$package_repo"/dinx-plymouth-theme-*.pkg.tar.zst
              build_package dinx-live-autologin
              pacman_install_local "$package_repo"/dinx-live-autologin-*.pkg.tar.zst
              build_package dinx-firewalld-dinit
              pacman_install_local "$package_repo"/dinx-firewalld-dinit-*.pkg.tar.zst
              build_package deetty
              pacman_install_local "$package_repo"/deetty-*.pkg.tar.zst
              build_package paru
              build_package dinitui
              pacman_install_local "$package_repo"/dinitui-*.pkg.tar.zst
              DINITUI_BIN=/usr/bin/dinitui scripts/dinitui_dinit_qualification.sh
              build_package calamares
              pacman_install_local "$package_repo"/calamares-*.pkg.tar.zst
              if pacman -Qq plasma-integration >/dev/null 2>&1; then
                pacman -Rns --noconfirm plasma-integration
              fi
              scripts/smoke_calamares_startup.sh
              build_package pori
              pacman_install_local "$package_repo"/pori-*.pkg.tar.zst
              build_package dinxpanel
              pacman_install_local "$package_repo"/dinxpanel-*.pkg.tar.zst
              build_package shikane
              pacman_install_local "$package_repo"/shikane-*.pkg.tar.zst
              pacman_sync_install wdisplays qt6ct
              build_package kwm
              build_package kwim
              pacman_install_local \
                "$package_repo"/kwm-*.pkg.tar.zst \
                "$package_repo"/kwim-*.pkg.tar.zst
              # Redbean is a Zig backend plus a Quickshell Qt6 layer-shell UI.
              # The Qt6 dock is a complementary KWM task surface.
              # Explicit dependencies are required because makepkg runs --nodeps.
              pacman_sync_install quickshell layer-shell-qt pcmanfm-qt qt6-declarative qt6-wayland
              build_package redbean
              pacman_install_local "$package_repo"/redbean-*.pkg.tar.zst
              build_package dinx-dock
              pacman_install_local "$package_repo"/dinx-dock-*.pkg.tar.zst
              build_package zenkai
              pacman_install_local "$package_repo"/zenkai-*.pkg.tar.zst
              # Octopi and TuxManager use the Qt6 toolchain, which is fetched
              # explicitly because makepkg runs --nodeps.
              pacman_sync_install \
                cmake ninja qt6-tools qt6-5compat qt6-multimedia qt6-svg \
                qtermwidget pacman-contrib
              build_package octopi
              pacman_install_local "$package_repo"/octopi-*.pkg.tar.zst
              build_package tuxmanager
              pacman_install_local "$package_repo"/tuxmanager-*.pkg.tar.zst
              # Blender packages are generated on the blender branch and pinned on main.
              # Bootstrap builds keep the old source recipe until the first generated
              # release has been published and pinned.
              blender_stage_dir=$(scripts/lib/stage-blender.sh)
              if [[ -n "$blender_stage_dir" ]]; then
                blender_package=$(awk -F= '$1 == "package" { print $2; exit }' /workspace/distro/graphics/blender/blender.pin)
                blender_full_package=$(awk -F= '$1 == "full_package" { print $2; exit }' /workspace/distro/graphics/blender/blender.pin)
                cp -- "$blender_stage_dir/$blender_package" "$blender_stage_dir/$blender_full_package" "$package_repo/"
                GNUPGHOME="$signing_home" gpg --batch --yes --detach-sign "$package_repo/$blender_package"
                GNUPGHOME="$signing_home" gpg --batch --yes --detach-sign "$package_repo/$blender_full_package"
                pacman_install_local "$package_repo/$blender_package"
                printf 'dinx-build-timing phase=blender-staged lean=%s full=%s\n' \
                  "$blender_package" "$blender_full_package"
              else
                pacman_sync_install \
                  alembic boost boost-libs bullet bzip2 ceres-solver cmake cython draco \
                  eigen fftw fmt freetype2 fribidi gmp git harfbuzz hip-runtime-amd \
                  libdecor libgl libpng libtiff libwebp libxcursor \
                  libxml2 libx11 libxi libxrandr llvm ninja manifold ncurses openal \
                  opencolorio openexr openimageio openjpeg2 openpgl \
                  patch pkgconf potrace pugixml python python-numpy rubberband \
                  sdl2 speexdsp tbb wayland wayland-protocols xxd zlib zstd
                build_package blender
                blender_package=$(basename -- "$(find "$package_repo" -maxdepth 1 -type f -name 'blender-*.pkg.tar.zst' -print -quit)")
                blender_full_package=
                pacman_install_local "$package_repo/$blender_package"
                printf 'dinx-build-timing phase=blender-source-bootstrap package=%s\n' "$blender_package"
              fi
              # The first-run wizard is built from checked-in sources.
              build_package dinx-first-run
              pacman_install_local "$package_repo"/dinx-first-run-*.pkg.tar.zst
              build_package pori
              pacman_sync_install python-fonttools vala gst-plugins-base gst-plugins-good
              build_package dinx-noto-latin
              build_package dinx-gtk-themes
              build_package dinx-plymouth-theme
              build_package dinx-live-autologin
              live_autologin_package=$(find "$package_repo" -maxdepth 1 -type f \
                -name 'dinx-live-autologin-*.pkg.tar.zst' -print -quit)
              [[ -n "$live_autologin_package" ]]
              live_autologin_service=$(bsdtar -xOf "$live_autologin_package" \
                etc/dinit.d/dinx-live-autologin)
              live_session_service=$(bsdtar -xOf "$live_autologin_package" \
                etc/dinit.d/dinx-live-session)
              ! grep -Fq 'waits-for = firewalld' <<<"$live_autologin_service"
              ! grep -Fq 'waits-for = firewalld' <<<"$live_session_service"
              build_package swayimg
              pacman_install_local "$package_repo"/swayimg-*.pkg.tar.zst
              # Build Haruna against its Artix runtime/build dependencies.
              pacman_sync_install \
                extra-cmake-modules ffmpeg kcolorscheme kconfig kcoreaddons kcrash \
                kdeclarative kdsingleapplication kfilemetadata ki18n kio kirigami \
                kitemmodels kservice kwindowsystem mpvqt qqc2-desktop-style \
                qt6-5compat qt6-declarative
              # Custom packages referenced directly by the ISO profile.
              build_package dinx-keyring
              build_package dinx-gtk-themes
              build_package gapless
              build_package haruna
              eurooffice_stage_dir=$(scripts/lib/stage-eurooffice.sh)
              [[ -n "$eurooffice_stage_dir" ]] || {
                printf 'build-iso-container: EuroOffice staging is required by the DINX profile\n' >&2
                exit 1
              }
              eurooffice_package=$(awk -F= '$1 == "package" { print $2; exit }' /workspace/distro/office/eurooffice.pin)
              eurooffice_squashfs=$(awk -F= '$1 == "squashfs" { print $2; exit }' /workspace/distro/office/eurooffice.pin)
              cp -- "$eurooffice_stage_dir/$eurooffice_package" "$package_repo/"
              GNUPGHOME="$signing_home" gpg --batch --yes --detach-sign "$package_repo/$eurooffice_package"
              export DINX_EUROOFFICE_SQUASHFS="$eurooffice_stage_dir/$eurooffice_squashfs"
              printf 'dinx-build-timing phase=eurooffice-staged package=%s\n' "$eurooffice_package"
              if [[ "${DINX_ENABLE_WIZP_LEAN:-false}" == true ]]; then
                build_package wizp-lean
              fi
              if [[ "$package_repository_only" != true ]]; then
              repository_seed_started=$SECONDS
              GNUPGHOME="$signing_home" repo-add --include-sigs --sign --key "$signing_key" \
                "$package_repo/dinx.db.tar.gz" "$package_repo"/*.pkg.tar.zst
              rm -f "$package_repo/dinx.db" "$package_repo/dinx.db.sig"
              cp -- "$package_repo/dinx.db.tar.gz" "$package_repo/dinx.db"
              cp -- "$package_repo/dinx.db.tar.gz.sig" "$package_repo/dinx.db.sig"
              printf 'dinx-build-timing phase=package-repository-seed elapsed_seconds=%s exit_status=0\n' \
                "$((SECONDS - repository_seed_started))"

              pacman_conf=$(find /usr/share/artools -type f \
                -path "*/pacman.conf.d/iso-x86_64.conf" -print -quit)
              test -n "$pacman_conf"
              scripts/iso-tools/prioritize-dinx-pacman-repo.sh \
                "$pacman_conf" http://127.0.0.1:8765
              # Pacman 7's alpm downloader cannot write basestrap's root-owned alternate-root sync DB.
              pacman_options_tmp="$pacman_conf.dinx"
              awk '
                /^[[:space:]]*DownloadUser[[:space:]]*=/ { next }
                /^\[options\][[:space:]]*$/ && !injected {
                  print
                  print "DownloadUser = root"
                  print "NoExtract = usr/lib/systemd"
                  print "NoExtract = usr/lib/systemd/*"
                  print "NoExtract = etc/systemd"
                  print "NoExtract = etc/systemd/*"
                  print "NoExtract = usr/share/uwsm"
                  print "NoExtract = usr/share/uwsm/*"
                  print "NoExtract = usr/bin/systemd"
                  print "NoExtract = usr/bin/systemctl"
                  print "NoExtract = usr/share/wayland-sessions/plasma.desktop"
                  print "NoExtract = usr/share/wayland-sessions/river.desktop"
                  print "NoExtract = usr/bin/uwsm"
                  print "NoExtract = etc/calamares-config-switcher.conf"
                  print "NoExtract = usr/bin/calamares-config-switcher"
                  print "NoExtract = usr/share/applications/calamares-config-switcher.desktop"
                  print "NoExtract = usr/lib/calamares/modules/basestrap/*"
                  print "NoExtract = usr/share/calamares/modules/basestrap.conf"
                  print "NoExtract = usr/share/calamares/branding/artix/*"
                  print "NoExtract = usr/share/calamares/branding/artix-next/*"
                  print "NoExtract = usr/share/doc/*"
                  print "NoExtract = usr/share/info/*"
                  print "NoExtract = usr/share/man/*"
                  print "NoExtract = usr/lib/modules/*/build"
                  print "NoExtract = usr/share/gtk-doc/*"
                  injected = 1
                  next
                }
                { print }
                END {
                  if (!injected) exit 1
                }
              ' "$pacman_conf" > "$pacman_options_tmp"
              mv -- "$pacman_options_tmp" "$pacman_conf"
              [[ $(grep -Ec '^[[:space:]]*DownloadUser[[:space:]]*=' "$pacman_conf") -eq 1 ]]
              grep -Fqx 'DownloadUser = root' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/lib/systemd/*' "$pacman_conf"
              grep -Fqx 'NoExtract = etc/systemd/*' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/uwsm/*' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/wayland-sessions/river.desktop' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/doc/*' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/info/*' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/man/*' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/lib/modules/*/build' "$pacman_conf"
              grep -Fqx 'NoExtract = usr/share/gtk-doc/*' "$pacman_conf"
              for excluded_path in \
                'NoExtract = etc/calamares-config-switcher.conf' \
                'NoExtract = usr/bin/calamares-config-switcher' \
                'NoExtract = usr/share/applications/calamares-config-switcher.desktop' \
                'NoExtract = usr/lib/calamares/modules/basestrap/*' \
                'NoExtract = usr/share/calamares/modules/basestrap.conf' \
                'NoExtract = usr/share/calamares/branding/artix/*' \
                'NoExtract = usr/share/calamares/branding/artix-next/*'; do
                grep -Fqx "$excluded_path" "$pacman_conf"
              done
              builder_pacman_conf_sha256=$(sha256sum "$pacman_conf" | cut -d " " -f 1)
              builder_mirrorlist=/etc/pacman.d/mirrorlist
              test -r "$builder_mirrorlist"
              builder_mirrorlist_sha256=$(sha256sum "$builder_mirrorlist" | cut -d " " -f 1)
              builder_mirrorlist_source="$artix_mirrorlist_source"
              python -m http.server 8765 \
                --bind 127.0.0.1 \
                --directory "$package_repo" \
                >/tmp/dinx-package-repo.log 2>&1 &
              repo_pid=$!
              repo_ready=false
              for _ in {1..30}; do
                if curl --fail --silent --show-error --max-time 2 \
                  http://127.0.0.1:8765/dinx.db --output /dev/null; then
                  repo_ready=true
                  break
                fi
                if ! kill -0 "$repo_pid" 2>/dev/null; then
                  break
                fi
                sleep 1
              done
              if [[ "$repo_ready" != true ]]; then
                cat /tmp/dinx-package-repo.log >&2 || true
                printf 'build-iso-container: signed package repository HTTP server did not become ready\n' >&2
                exit 1
              fi
              fi
              optional_build_started=$SECONDS
              build_package cyan-skillfish-governor-smu &
              optional_build_pids+=("$!")
              build_package cyan-skillfish-governor-smu-dinit &
              optional_build_pids+=("$!")
              build_package bc250-control-center &
              optional_build_pids+=("$!")

              if [[ "$package_repository_only" != true ]]; then
              mksquashfs_path=$(command -v mksquashfs)
              real_mksquashfs=$(readlink -f "$mksquashfs_path")
              test -x "$real_mksquashfs"
              install -D -m 0755 "$real_mksquashfs" /usr/local/libexec/dinx-mksquashfs.real
              install -m 0755 /workspace/scripts/iso-tools/mksquashfs /usr/bin/mksquashfs
              export DINX_MKSQUASHFS_REAL=/usr/local/libexec/dinx-mksquashfs.real
              hash -r
              mksquashfs_path=$(command -v mksquashfs)
              test "$(readlink -f "$mksquashfs_path")" = /usr/bin/mksquashfs
              printf 'dinx_mksquashfs_wrapper=%s real=%s\n' "$mksquashfs_path" "$DINX_MKSQUASHFS_REAL"
              scripts/smoke_final_squashfs_package_exclusions.sh
              dinx_invalidate_pacman_package_cache "$package_repo" /var/cache/pacman/pkg

              iso_assembly_started=$SECONDS
              if scripts/build-iso.sh; then
                printf 'dinx-build-timing phase=iso-assembly elapsed_seconds=%s exit_status=0\n' \
                  "$((SECONDS - iso_assembly_started))"
              else
                status=$?
                printf 'dinx-build-timing phase=iso-assembly elapsed_seconds=%s exit_status=%s\n' \
                  "$((SECONDS - iso_assembly_started))" "$status"
                exit "$status"
              fi
              fi
              optional_build_status=0
              for optional_pid in "${optional_build_pids[@]}"; do
                if wait "$optional_pid"; then
                  :
                else
                  optional_build_status=$?
                fi
              done
              optional_build_pids=()
              printf 'dinx-build-timing phase=optional-hardware-packages elapsed_seconds=%s exit_status=%s\n' \
                "$((SECONDS - optional_build_started))" "$optional_build_status"
              (( optional_build_status == 0 )) || exit "$optional_build_status"
              if [[ -n "$repo_pid" ]]; then
                kill "$repo_pid" 2>/dev/null || true
                wait "$repo_pid" 2>/dev/null || true
                repo_pid=
              fi
              repository_finalize_started=$SECONDS
              GNUPGHOME="$signing_home" repo-add --include-sigs --sign --key "$signing_key" \
                "$package_repo/dinx.db.tar.gz" "$package_repo"/*.pkg.tar.zst
              rm -f "$package_repo/dinx.db" "$package_repo/dinx.db.sig"
              cp -- "$package_repo/dinx.db.tar.gz" "$package_repo/dinx.db"
              cp -- "$package_repo/dinx.db.tar.gz.sig" "$package_repo/dinx.db.sig"
              package_count=$(find "$package_repo" -maxdepth 1 -type f \
                -name "*.pkg.tar.zst" | awk 'END { print NR }')
              package_repository_snapshot=$(
                find "$package_repo" -maxdepth 1 -type f -name "*.pkg.tar.zst" -printf "%f\n" \
                  | LC_ALL=C sort \
                  | while IFS= read -r package_name; do
                      digest=$(sha256sum "$package_repo/$package_name" | cut -d " " -f 1)
                      printf "%s  %s\n" "$digest" "$package_name"
                    done \
                  | LC_ALL=C sort \
                  | sha256sum \
                  | cut -d " " -f 1
              )
              package_repository_db_sha256=$(sha256sum "$package_repo/dinx.db.tar.gz" | cut -d " " -f 1)
              package_repository_key_sha256=$(sha256sum "$package_repo/dinx-package-signing-key.gpg" | cut -d " " -f 1)
              {
                printf "schema=dinx-package-repository/v1\n"
                printf "channel=%s\n" "$package_repository_channel"
                printf "snapshot=%s\n" "$package_repository_snapshot"
                printf "signing_fingerprint=%s\n" "$signing_key"
                printf "package_count=%s\n" "$package_count"
                printf "publication=github-release-assets/v1\n"
                printf "database_sha256=%s\n" "$package_repository_db_sha256"
                printf "key_sha256=%s\n" "$package_repository_key_sha256"
              } > "$package_repo/dinx-repository-metadata.txt"
              repository_checks_started=$SECONDS
              scripts/check_dinx_package_repository.sh "$package_repo"
              scripts/smoke_dinx_update.sh "$package_repo"
              printf 'dinx-build-timing phase=package-repository-validation elapsed_seconds=%s exit_status=0\n' \
                "$((SECONDS - repository_checks_started))"
              printf 'dinx-build-timing phase=package-repository-finalize elapsed_seconds=%s exit_status=0\n' \
                "$((SECONDS - repository_finalize_started))"
              if [[ "$package_repository_only" == true ]]; then
                printf 'dinx-package-repository channel=%s snapshot=%s packages=%s output=%s\n' \
                  "$package_repository_channel" "$package_repository_snapshot" "$package_count" "$package_repo"
                printf 'dinx-build-timing phase=package-repository-only elapsed_seconds=%s exit_status=0\n' \
                  "$((SECONDS - builder_started))"
                exit 0
              fi
              mapfile -t iso_paths < <(find "$DINX_ISO_OUTPUT" -type f -name '*.iso' -print | LC_ALL=C sort)
              [[ ${#iso_paths[@]} -eq 1 ]] || {
                printf 'build-iso-container: expected exactly one ISO, found %s\n' "${#iso_paths[@]}" >&2
                exit 1
              }
              iso_path=${iso_paths[0]}
              metadata_path="$(dirname "$iso_path")/build-metadata.txt"
              mkdir -p "$(dirname "$metadata_path")"
              iso_size=$(stat -c "%s" "$iso_path")
              iso_sha512=$(sha512sum "$iso_path" | cut -d " " -f 1)
              buildiso_owner=$(pacman -Qo "$(command -v buildiso)")
              mapfile -t builder_sync_databases < <(find /var/lib/pacman/sync -maxdepth 1 -type f -name '*.db' -print | LC_ALL=C sort)
              ((${#builder_sync_databases[@]} > 0)) || {
                printf 'build-iso-container: refreshed Artix sync databases are missing\n' >&2
                exit 1
              }
              builder_sync_databases_sha256=$(
                for sync_db in "${builder_sync_databases[@]}"; do
                  digest=$(sha256sum -- "$sync_db")
                  printf '%s  %s\n' "${digest%% *}" "$(basename -- "$sync_db")"
                done | sha256sum | cut -d ' ' -f 1
              )
              deetty_source_env_sha256=$(sha256sum -- /workspace/distro/packages/deetty/source.env | cut -d " " -f 1)
              package_snapshot=$(pacman -Q iso-profiles mkinitcpio)
              {
                printf "schema=dinx-build-metadata/v1\n"
                printf "repository=%s\n" "$DINX_REPOSITORY"
                printf "commit=%s\n" "$DINX_COMMIT"
                printf "build_context=%s\n" "${DINX_BUILD_CONTEXT:-github-actions}"
                : "${DINX_SOURCE_TREE_SHA256:?build is missing its source-tree checksum}"
                printf "source_tree_sha256=%s\n" "$DINX_SOURCE_TREE_SHA256"
                printf "deetty_source_env_sha256=%s\n" "$deetty_source_env_sha256"
                printf "workflow_run=%s\n" "$DINX_RUN_ID"
                printf "artix_image=%s\n" "$DINX_ARTIX_IMAGE"
                printf "builder_image_id=%s\n" "$DINX_BUILDER_IMAGE_ID"
                printf "builder_image_recipe_sha256=%s\n" "$DINX_BUILDER_RECIPE_SHA256"
                printf "builder_image_refresh_date=%s\n" "$DINX_BUILDER_REFRESH_DATE"
                printf "builder_pacman_conf_sha256=%s\n" "$builder_pacman_conf_sha256"
                printf "builder_mirrorlist_sha256=%s\n" "$builder_mirrorlist_sha256"
                printf "builder_mirrorlist_source=%s\n" "$builder_mirrorlist_source"
                printf "buildiso_owner=%s\n" "$buildiso_owner"
                printf "zig_version=%s\n" "$(zig version)"
                printf "profile_sha256=%s\n" "$(sha256sum /workspace/distro/iso/iso-profiles/dinx/profile.yaml | cut -d " " -f 1)"
                printf "common_profile_sha256=%s\n" "$(sha256sum /workspace/distro/iso/iso-profiles/common/common.yaml | cut -d " " -f 1)"
                printf "feature_groups_sha256=%s\n" "$(sha256sum /workspace/distro/iso/iso-profiles/dinx/feature-groups.json | cut -d " " -f 1)"
                if [[ -f /workspace/distro/office/eurooffice.pin ]]; then
                  printf "eurooffice_tag=%s\n" "$(awk -F= '$1 == "tag" { print $2; exit }' /workspace/distro/office/eurooffice.pin)"
                  printf "eurooffice_package_sha256=%s\n" "$(sha256sum "$package_repo/$eurooffice_package" | cut -d " " -f 1)"
                  printf "eurooffice_squashfs_sha256=%s\n" "$(sha256sum "$DINX_EUROOFFICE_SQUASHFS" | cut -d " " -f 1)"
                fi
                printf "builder_sync_databases_sha256=%s\n" "$builder_sync_databases_sha256"
                printf "compression_schema=dinx-squashfs/v1\n"
                printf "compression_algorithm=xz\n"
                printf "compression_level=tool-default\n"
                printf "compression_block=1M\n"
                printf "compression_dictionary=1M\n"
                printf "compression_bcj=x86\n"
                printf "compression_excludes=kernel-source,pacman-cache,logs\n"
                printf "final_squashfs_prune_candidates=breeze,breeze-cursors,dhcpcd,dhcpcd-dinit,ex-vi-compat,linux-headers,man-db,man-pages,pahole,plasma-integration,plasma-workspace,qogir-icon-theme,qqc2-breeze-style,texinfo,vim,vim-runtime,xdg-desktop-portal-kde\n"
                printf "compression_wrapper_sha256=%s\n" "$(sha256sum /workspace/scripts/iso-tools/mksquashfs | cut -d " " -f 1)"
                printf "package_repository_schema=dinx-package-repository/v1\n"
                printf "package_repository_channel=%s\n" "$package_repository_channel"
                printf "package_repository_publication=github-release-assets/v1\n"
                printf "package_repository_snapshot=%s\n" "$package_repository_snapshot"
                printf "package_repository_signing_fingerprint=%s\n" "$signing_key"
                printf "package_repository_db_sha256=%s\n" "$package_repository_db_sha256"
                printf "package_repository_key_sha256=%s\n" "$package_repository_key_sha256"
                printf "package_signing_mode=%s\n" "$package_signing_mode"
                printf "iso_name=%s\n" "$(basename "$iso_path")"
                printf "iso_bytes=%s\n" "$iso_size"
                printf "iso_sha512=%s\n" "$iso_sha512"
                printf "[builder-packages]\n"
                printf "%s\n" "$package_snapshot"
                printf "[largest-packages]\n"
                LC_ALL=C pacman -Qi \
                  | awk '
                    /^Name[[:space:]]*:/ { name = $3 }
                    /^Installed Size[[:space:]]*:/ {
                      value = $4 + 0
                      unit = $5
                      factor = unit == "KiB" ? 1 : unit == "MiB" ? 1024 : unit == "GiB" ? 1048576 : 0
                      if (name != "" && factor > 0) printf "%d KiB\t%s\n", value * factor, name
                    }
                  ' \
                  | sort -nrk1,1 \
                  | awk 'NR <= 20'
                printf "[all-artix-packages]\n"
                pacman -Q
              } > "$metadata_path"
