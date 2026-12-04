#!/usr/bin/env bash
#
# Fetches a specific Android SDK build-tools release and vendors the pieces
# uber-apk-signer needs (apksigner.jar + its lib deps, zipalign binaries for
# win/linux/mac) into src/main/resources, using the file-naming convention
# the code in ZipAlignExecutor.java / pom.xml expects.
#
# Run this on a machine with internet access (not needed inside the app's
# own sandbox/CI) before building:
#
#   ./scripts/update-buildtools.sh 37.0.0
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
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected major.minor.patch" >&2; exit 1; }
VERSION_US="${VERSION//./_}"   # 36.0.0 -> 36_0_0 (matches project's naming)

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES_DIR="$ROOT_DIR/src/main/resources"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

BASE_URL="https://dl.google.com/android/repository"

STAGE="$WORK_DIR/resources"
mkdir -p "$STAGE/lib" "$STAGE/binary-lib/linux-lib64-${VERSION_US}" "$STAGE/binary-lib/windows-${VERSION_US}"
short_version="${VERSION%.0}"
[[ "$short_version" == "$VERSION" ]] || short_version="${short_version%.0}"

echo "==> Vendoring Android SDK build-tools ${VERSION} (suffix ${VERSION_US})"

for os in linux windows macosx; do
  dest="${WORK_DIR}/build-tools_${os}.zip"
  downloaded=false

  candidates=(
    "build-tools_r${VERSION}-${os}.zip"
    "build-tools_r${short_version}_${os}.zip"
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
    echo "    on each OS and copy the files manually."
    exit 1
  fi

  extract_dir="${WORK_DIR}/${os}"
  mkdir -p "$extract_dir"
  unzip -q "$dest" -d "$extract_dir"
  dirs=("$extract_dir"/*/)
  [[ ${#dirs[@]} == 1 ]] || { echo "Unexpected archive layout for $os" >&2; exit 1; }
  bt_dir="${dirs[0]}"
  revision=$(sed -n 's/^Pkg.Revision[[:space:]]*=[[:space:]]*//p' "$bt_dir/source.properties" | tr -d '\r')
  [[ "$revision" == "$VERSION" ]] || { echo "Expected $VERSION for $os, got $revision" >&2; exit 1; }

  case "$os" in
    linux)
      cp "$bt_dir/lib64/apksigner.jar" "$STAGE/lib/apksigner_${VERSION_US}.jar" 2>/dev/null \
        || cp "$bt_dir/lib/apksigner.jar" "$STAGE/lib/apksigner_${VERSION_US}.jar"
      cp "$bt_dir/zipalign" "$STAGE/linux-zipalign-${VERSION_US}"
      chmod +x "$STAGE/linux-zipalign-${VERSION_US}"
      cp "$bt_dir/lib64/libc++.so" "$STAGE/binary-lib/linux-lib64-${VERSION_US}/libc++.so"
      ;;
    windows)
      cp "$bt_dir/zipalign.exe" "$STAGE/win-zipalign_${VERSION_US}.exe"
      cp "$bt_dir/lib64/libwinpthread-1.dll" "$STAGE/binary-lib/windows-${VERSION_US}/libwinpthread-1.dll" 2>/dev/null \
        || cp "$bt_dir/libwinpthread-1.dll" "$STAGE/binary-lib/windows-${VERSION_US}/libwinpthread-1.dll"
      ;;
    macosx)
      cp "$bt_dir/zipalign" "$STAGE/mac-zipalign-${VERSION_US}"
      chmod +x "$STAGE/mac-zipalign-${VERSION_US}"
      ;;
  esac
done

if [[ -n "$(find "$STAGE" -type f -empty -print)" ]]; then
  echo "Empty build-tools component in downloaded archives" >&2
  exit 1
fi
cp -R "$STAGE/." "$RES_DIR/"

# Remove the now-superseded versioned files so the resources dir doesn't
# accumulate every historical build-tools version.
echo "==> Cleaning up old versioned resources (keeping ${VERSION_US})"
find "$RES_DIR" -maxdepth 1 -type f \( -name 'mac-zipalign-[0-9]*' -o -name 'linux-zipalign-[0-9]*' -o -name 'win-zipalign_[0-9]*.exe' \) \
  ! -name "mac-zipalign-${VERSION_US}" ! -name "linux-zipalign-${VERSION_US}" ! -name "win-zipalign_${VERSION_US}.exe" -exec rm -f {} +
find "$RES_DIR/lib" -maxdepth 1 -name 'apksigner_*.jar' ! -name "apksigner_${VERSION_US}.jar" -exec rm -f {} +
for dir in "$RES_DIR"/binary-lib/{linux-lib64,windows}-[0-9]*; do
  [[ -d "$dir" && "$dir" != *-"${VERSION_US}" ]] || continue
  case "${dir##*/}" in
    linux-lib64-*) rm -f "$dir/libc++.so" ;;
    windows-*) rm -f "$dir/libwinpthread-1.dll" ;;
  esac
  find "$dir" -maxdepth 0 -type d -empty -delete
done

cat <<EOF

Done. Update the build and runtime version references to match:

  pom.xml:
    <buildtools.version>${VERSION_US}</buildtools.version>
    <buildtools.version.dotted>${VERSION}</buildtools.version.dotted>

  ZipAlignExecutor.java:
    private static final String BUILT_IN_VERSION = "${VERSION_US}";

Then build with: ./mvnw clean verify -DcommonConfig.jarSign.skip=true
EOF
