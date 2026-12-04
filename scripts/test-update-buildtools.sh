#!/usr/bin/env bash
# A late download failure must preserve every previously vendored file.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work"/{scripts,bin,src/main,archive/tools/lib64}
cp "$root/scripts/update-buildtools.sh" "$work/scripts/"
cp -R "$root/src/main/resources" "$work/src/main/"
cd "$work"
cp -R src/main/resources before

printf 'Pkg.Revision=99.0.0\n' > archive/tools/source.properties
for component in zipalign zipalign.exe lib64/apksigner.jar lib64/libc++.so lib64/libwinpthread-1.dll; do
  echo fixture > "archive/tools/$component"
done
(cd archive && zip -qr "$work/fixture.zip" tools)

cat > bin/curl <<'STUB'
#!/usr/bin/env bash
[[ "$2" != *macosx* ]] || exit 22
cp "$PWD/fixture.zip" "$4"
STUB
chmod +x bin/curl
if PATH="$work/bin:$PATH" bash scripts/update-buildtools.sh 99.0.0; then
  echo "Update unexpectedly succeeded without the macOS archive" >&2
  exit 1
fi
diff -qr before src/main/resources
