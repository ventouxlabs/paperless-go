#!/usr/bin/env bash
# Pins the prebuilt PDFium library that pdfrx puts into the app.
#
# The build hook of pdfium_dart downloads it from GitHub without checking it,
# but uses a file that is already in its output directory. So:
#
#   scripts/pdfium.sh fetch [TARGET...]    put verified files there (before building)
#   scripts/pdfium.sh verify APK_OR_AAB... check what a build packaged (after it)
#
# Targets: android-arm android-arm64 android-x64 linux-x64 (tests). Default: all.
# Both commands fail on any file that is not pinned below.
set -euo pipefail

# When pdfium_dart changes in pubspec.lock, read the release name in its
# hook/build.dart and pin the new files here.
package_version=0.2.5
release=7811

archive_sha256() {
  case $1 in
    android-arm) echo bb9250eefb33343f56f27f7e60c81ab3236d932c40e21557bf02ca4c276eb832 ;;
    android-arm64) echo f51539cadeb5135534305b8bdf8685ce2fbe9991dbbc5b35f553108411b9ed14 ;;
    android-x64) echo 23faaf6f993a39524d9dc7fafbb760e295f8bd5e9ffa46139bad2299fb5c80f3 ;;
    linux-x64) echo e76e0a37aefb843d56f04657475ce612157021b1ebc53d801f2fbfcc537ccf64 ;;
    *) echo "No pinned PDFium archive for '$1'" >&2; return 1 ;;
  esac
}
library_sha256() {
  case $1 in
    android-arm) echo 3d67be8a7f8a4f77e5a91530fbab69e0b27a8f4f4db5d4a0df512fbfaf40bd27 ;;
    android-arm64) echo ef8c440d29e2a0820a65554487d23020bd88756ee2d6aad8f8fb59bab3b2eb14 ;;
    android-x64) echo dd8c2880d41baf4c6406d5d2bf0c1beffe42b45e756ff08a9c612ad35d5a5c64 ;;
    linux-x64) echo d106072a29b3689a5d6739948f98a97fe3ec82f5a1c309dc44e86f6c549fb44e ;;
    *) echo "No pinned PDFium library for '$1'" >&2; return 1 ;;
  esac
}
check() { # file, expected SHA-256
  local actual
  actual=$(sha256sum -- "$1" | cut -d' ' -f1)
  [[ "$actual" == "$2" ]] && return
  echo "PDFium checksum mismatch in $1" >&2
  echo "  expected $2" >&2
  echo "  actual   $actual" >&2
  return 1
}

cd "$(dirname "$0")/.."
hook_dir=.dart_tool/hooks_runner/shared/pdfium_dart/build/chromium_$release
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

fetch() { # target
  local target=$1 library=$hook_dir/$1/libpdfium.so archive_sha library_sha
  archive_sha=$(archive_sha256 "$target")
  library_sha=$(library_sha256 "$target")
  if [[ -f "$library" ]] && check "$library" "$library_sha" 2>/dev/null; then
    echo "PDFium $target: already verified"
    return
  fi
  mkdir "$work/$target"
  curl --fail --silent --show-error --location --retry 3 --max-time 300 \
    --output "$work/$target.tgz" \
    "https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F$release/pdfium-$target.tgz"
  check "$work/$target.tgz" "$archive_sha"
  tar -xzf "$work/$target.tgz" -C "$work/$target" lib/libpdfium.so
  check "$work/$target/lib/libpdfium.so" "$library_sha"
  mkdir -p "$(dirname "$library")"
  # Renamed into place, as another process may be reading the old one.
  cp "$work/$target/lib/libpdfium.so" "$library.$$"
  mv -f "$library.$$" "$library"
  echo "PDFium $target: verified and placed in $library"
}

verify() { # APK or AAB
  local package=$1 entries entry abi target
  entries=$(unzip -Z1 "$package" | grep -E '(^|/)libpdfium\.so$' || true)
  [[ -n "$entries" ]] || { echo "No libpdfium.so in $package" >&2; return 1; }
  while IFS= read -r entry; do
    abi=$(basename "$(dirname "$entry")")
    case $abi in
      armeabi-v7a) target=android-arm ;;
      arm64-v8a) target=android-arm64 ;;
      x86_64) target=android-x64 ;;
      *) echo "Unexpected PDFium architecture in $package: $entry" >&2; return 1 ;;
    esac
    unzip -p "$package" "$entry" >"$work/packaged.so"
    check "$work/packaged.so" "$(library_sha256 "$target")"
    echo "$package: $entry is the pinned PDFium"
  done <<<"$entries"
}

locked=$(sed -n '/^  pdfium_dart:$/,/^    version:/s/^    version: "\(.*\)"$/\1/p' pubspec.lock)
if [[ "$locked" != "$package_version" ]]; then
  echo "pubspec.lock has pdfium_dart '$locked', but PDFium is pinned for $package_version" >&2
  exit 1
fi

command=${1:-}
[[ $# -eq 0 ]] || shift
case $command in
  fetch)
    [[ $# -gt 0 ]] || set -- android-arm android-arm64 android-x64 linux-x64
    for target; do fetch "$target"; done
    ;;
  verify)
    [[ $# -gt 0 ]] || { echo 'verify needs an APK or AAB' >&2; exit 2; }
    for package; do verify "$package"; done
    ;;
  *) sed -n '2,13s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
