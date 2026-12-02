#!/usr/bin/env bash
# Usage: build-appimage.sh <flutter linux bundle dir> <output .AppImage>
# Used by CI (.github/workflows/release.yml) and docker/build.sh. Tools are pinned by version and sha256.
set -euo pipefail

TOOL_VERSION=1.9.1
TOOL_SHA256=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
RUNTIME_VERSION=20251108
RUNTIME_SHA256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d

bundle=$(realpath "$1")
out=$(realpath -m "$2")
here=$(cd "$(dirname "$0")" && pwd)
cache=${APPIMAGE_TOOLS_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/pl-test-prep-appimage}
mkdir -p "$cache"

fetch() { # url sha256 file
  if [ -f "$cache/$3" ] && echo "$2  $cache/$3" | sha256sum -c - >/dev/null 2>&1; then return 0; fi
  curl -fsSLo "$cache/$3" "$1"
  echo "$2  $cache/$3" | sha256sum -c -
}
fetch "https://github.com/AppImage/appimagetool/releases/download/$TOOL_VERSION/appimagetool-x86_64.AppImage" "$TOOL_SHA256" appimagetool
fetch "https://github.com/AppImage/type2-runtime/releases/download/$RUNTIME_VERSION/runtime-x86_64" "$RUNTIME_SHA256" runtime-x86_64
chmod +x "$cache/appimagetool"

appdir=$(mktemp -d)
trap 'rm -rf "$appdir"' EXIT
mkdir -p "$appdir/usr/bin"
cp -a "$bundle"/. "$appdir/usr/bin/"   # Flutter finds lib/ and data/ next to the executable
cp "$here/pl-test-prep.desktop" "$here/pl-test-prep.png" "$appdir/"
cp "$here/pl-test-prep.png" "$appdir/.DirIcon"
printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/usr/bin/pl_test_prep" "$@"\n' > "$appdir/AppRun"
chmod +x "$appdir/AppRun"

# The tool is itself an AppImage; extract-and-run avoids needing FUSE (absent on runners and in containers).
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$cache/appimagetool" --no-appstream \
  --runtime-file "$cache/runtime-x86_64" "$appdir" "$out"
