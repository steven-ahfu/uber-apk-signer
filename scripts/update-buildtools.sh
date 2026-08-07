#!/usr/bin/env bash
#
# Fetches a specific Android SDK build-tools release and vendors the pieces
# moesigner needs (apksigner.jar + its lib deps, zipalign binaries for
# win/linux/mac) into src/main/resources, using the file-naming convention
# the code in ZipAlignExecutor.java / pom.xml expects.
#
# Run this on a machine with internet access (not needed inside the app's
# own sandbox/CI) before building:
#
#   ./scripts/update-buildtools.sh 36.0.0
#
# It downloads the Linux, Windows and macOS build-tools archives from
# Google's package repository (dl.google.com), so it needs to fetch all
# three regardless of your host OS, since the jar produced by this project
# ships binaries for every platform.
#
# After running, verify with `git status` / `git diff` and update
# CHANGELOG + README before committing.

set -euo pipefail

VERSION="${1:?Usage: $0 <build-tools-version, e.g. 36.0.0>}"
VERSION_US="${VERSION//./_}"   # 36.0.0 -> 36_0_0 (matches project's naming)

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES_DIR="$ROOT_DIR/src/main/resources"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

BASE_URL="https://dl.google.com/android/repository"

VERSION_MAJOR="${VERSION%%.*}"

echo "==> Vendoring Android SDK build-tools ${VERSION} (suffix ${VERSION_US})"

for os in linux windows macosx; do
  dest="${WORK_DIR}/build-tools_${os}.zip"
  downloaded=false

  candidates=(
    "build-tools_r${VERSION}-${os}.zip"
    "build-tools_r${VERSION_MAJOR}_${os}.zip"
    "build-tools_r${VERSION_US}_${os}.zip"
    "build-tools_r${VERSION}_${os}.zip"
  )

  for archive in "${candidates[@]}"; do
    url="${BASE_URL}/${archive}"
    echo "--> Trying ${url}"
    if curl -fsSL "$url" -o "$dest"; then
      downloaded=true
      break
    fi
  done

  if [[ "$downloaded" != "true" ]]; then
    echo "    Direct download failed for ${os}. Google occasionally retires the"
    echo "    legacy dl.google.com zip endpoint for newer revisions - in that"
    echo "    case, install this version via 'sdkmanager \"build-tools;${VERSION}\"'"
    echo "    on each OS and copy the files manually (see comments below)."
    continue
  fi

  extract_dir="${WORK_DIR}/${os}"
  mkdir -p "$extract_dir"
  unzip -q "$dest" -d "$extract_dir"
  bt_dir=$(find "$extract_dir" -maxdepth 1 -mindepth 1 -type d | head -1)

  case "$os" in
    linux)
      mkdir -p "$RES_DIR/binary-lib/linux-lib64-${VERSION_US}"
      cp "$bt_dir/lib64/apksigner.jar" "$RES_DIR/lib/apksigner_${VERSION_US}.jar" 2>/dev/null \
        || cp "$bt_dir/lib/apksigner.jar" "$RES_DIR/lib/apksigner_${VERSION_US}.jar"
      cp "$bt_dir/zipalign" "$RES_DIR/linux-zipalign-${VERSION_US}"
      chmod +x "$RES_DIR/linux-zipalign-${VERSION_US}"
      cp "$bt_dir/lib64/libc++.so" "$RES_DIR/binary-lib/linux-lib64-${VERSION_US}/libc++.so"
      ;;
    windows)
      mkdir -p "$RES_DIR/binary-lib/windows-${VERSION_US}"
      cp "$bt_dir/zipalign.exe" "$RES_DIR/win-zipalign_${VERSION_US}.exe"
      cp "$bt_dir/lib64/libwinpthread-1.dll" "$RES_DIR/binary-lib/windows-${VERSION_US}/libwinpthread-1.dll" 2>/dev/null \
        || cp "$bt_dir/libwinpthread-1.dll" "$RES_DIR/binary-lib/windows-${VERSION_US}/libwinpthread-1.dll"
      ;;
    macosx)
      cp "$bt_dir/zipalign" "$RES_DIR/mac-zipalign-${VERSION_US}"
      chmod +x "$RES_DIR/mac-zipalign-${VERSION_US}"
      ;;
  esac
done

# Remove the now-superseded versioned files so the resources dir doesn't
# accumulate every historical build-tools version.
echo "==> Cleaning up old versioned resources (keeping ${VERSION_US})"
find "$RES_DIR" -maxdepth 1 \( -name 'mac-zipalign-*' -o -name 'linux-zipalign-*' -o -name 'win-zipalign_*' \) \
  ! -name "*${VERSION_US}*" -exec rm -f {} +
find "$RES_DIR/lib" -maxdepth 1 -name 'apksigner_*.jar' ! -name "apksigner_${VERSION_US}.jar" -exec rm -f {} +
find "$RES_DIR/binary-lib" -maxdepth 1 -mindepth 1 -type d ! -name "*${VERSION_US}" -exec rm -rf {} +

cat <<EOF

Done. Now update these two spots to match (should already be set if you
used the version this script defaults to):

  pom.xml:
    <buildtools.version>${VERSION_US}</buildtools.version>
    <buildtools.version.dotted>${VERSION}</buildtools.version.dotted>

  ZipAlignExecutor.java:
    private static final String BUILT_IN_VERSION = "${VERSION_US}";

Then build with: ./mvnw clean package
EOF
