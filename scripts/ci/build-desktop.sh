#!/usr/bin/env bash
# Builds the desktop app from the patched source directory (the current directory).
#   scripts/ci/build-desktop.sh <linux|win|mac> <AppImage|nsis|dmg|dir> [arch]
# Output goes to ../artifacts.
set -euo pipefail

platform="$1"
target="$2"
arch="${3:-x64}"
version="${PKGVER:?set PKGVER to the upstream version, e.g. 0.1.12}"

"$(dirname "${BASH_SOURCE[0]}")/install-toolchain.sh"
export PATH="$(cd .. && pwd)/toolchain/node_modules/.bin:$PATH"

export T3CODE_TELEMETRY_CHANNEL=stable
if [[ "$platform" == win ]]; then
  # Upstream cross-builds Windows on Linux and caps the app at 80-90 files. A native Windows build leaves more
  # native-module files (143 at 0.1.16, 311 at 0.1.17), so allow some headroom while still catching bloat.
  # Match any upstream value: 0.1.18 raised it 80 -> 90 and an exact match failed the build silently.
  sed -i -E 's/^export const WINDOWS_PACKAGED_PAYLOAD_FILE_LIMIT = [0-9]+;/export const WINDOWS_PACKAGED_PAYLOAD_FILE_LIMIT = 400;/' \
    scripts/build-desktop-artifact.ts
  grep -q 'WINDOWS_PACKAGED_PAYLOAD_FILE_LIMIT = 400;' scripts/build-desktop-artifact.ts || {
    echo "build-desktop.sh: could not raise WINDOWS_PACKAGED_PAYLOAD_FILE_LIMIT (upstream renamed it?)" >&2
    exit 1
  }
fi
node scripts/update-release-package-versions.ts "$version"
node scripts/build-desktop-artifact.ts \
  --platform "$platform" --target "$target" --arch "$arch" \
  --build-version "$version" \
  --output-dir "$(cd .. && pwd)/artifacts"
