#!/usr/bin/env bash
# Exercise the fdroiddata substitutions against a clean, committed source tree.
set -euo pipefail

build=false
if [[ ${1:-} == --build ]]; then
  build=true
  shift
fi
if (( $# > 1 )) || [[ ${1:-} == -* ]]; then
  echo "Usage: $0 [--build] [commit-or-tag]" >&2
  exit 2
fi
cd "$(dirname "$0")/.."
revision=$(git rev-parse --verify --end-of-options "${1:-HEAD}^{commit}")
echo "Checking F-Droid inputs at $revision"
work=$(realpath "$(mktemp -d)")
trap 'rm -rf -- "$work"' EXIT
git archive "$revision" | tar -x -C "$work"
cd "$work"

# Match the release.yml extraction in fdroiddata. Quoting matters to its sed.
pin=$(sed -nE "s/.*flutter-version: '(.*)'/\\1/p" .github/workflows/release.yml)
sdk=$(flutter --version --machine | python3 -c 'import json,sys; print(json.load(sys.stdin)["frameworkVersion"])')
if [[ -z "$pin" || "$pin" != "$sdk" || "$pin" != "$(cat .flutter-version)" ]]; then
  echo "Flutter mismatch: release.yml='$pin', installed='$sdk', .flutter-version='$(cat .flutter-version)'" >&2
  exit 1
fi

sed -i -e '/google_mlkit/d' -e '/cunning_document_scanner/d' -e '/pdfrx/d' pubspec.yaml
gradle=android/app/build.gradle.kts
sed -i 's/applicationId = "com.ventouxlabs.paperlessgo"/applicationId = "com.ventouxlabs.paperlessgo.nogoogle"/' "$gradle"
if ! grep -Fq 'applicationId = "com.ventouxlabs.paperlessgo.nogoogle"' "$gradle"; then
  echo 'F-Droid application ID substitution failed' >&2
  exit 1
fi
for feature in processing/mlkit_deskew processing/ocr_extractor document_scanner; do
  cp "lib/features/scanner/${feature}_stub.dart" "lib/features/scanner/$feature.dart"
done
cp lib/features/documents/pdf_viewer_stub.dart lib/features/documents/pdf_viewer.dart
# Pending fdroiddata !46562 strips packages from the normal lockfile.
# Check that route separately if its result differs from the published recipe.
sed -i -e '/mlkit/,/version/d' -e '/cunning_document_scanner/,/version/d' \
  -e '/permission_handler/,/version/d' -e '/pdfrx/,/version/d' \
  -e '/pdfium/,/version/d' -e '/^  code_assets:/,/version/d' \
  -e '/^  hooks:/,/version/d' -e '/^  record_use:/,/version/d' pubspec.lock
if ! cmp -s pubspec.lock pubspec.lock.fdroid; then
  echo 'Checking dependency resolution for fdroiddata !46562'
  flutter pub get --enforce-lockfile
else
  echo 'Both F-Droid recipes produced identical lockfiles'
fi
cp pubspec.lock.fdroid pubspec.lock
echo 'Checking the published F-Droid recipe'
flutter pub get --enforce-lockfile
# F-Droid builds everything from source, and pdfrx brings a prebuilt PDFium.
if grep -nE '^ *"?(name": *")?(pdfrx|pdfium)[a-z_]*"?[:,]' \
      pubspec.yaml pubspec.lock .dart_tool/package_config.json ||
    grep -rnE 'package:(pdfrx|pdfium)' lib; then
  echo 'The F-Droid variant still uses pdfrx or PDFium' >&2
  exit 1
fi
# Compile errors in the stubs would otherwise only show in a full build.
flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings lib
if ! "$build"; then exit 0; fi

tools="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Set ANDROID_HOME or ANDROID_SDK_ROOT}}/build-tools"
aapt=$(find "$tools" -mindepth 2 -maxdepth 2 -name aapt -type f | sort -V | tail -1)
[[ -x "$aapt" ]] || { echo 'Android build-tools aapt is missing' >&2; exit 1; }
version=$(sed -nE 's/^version: ([^+ ]+)\+([0-9]+)$/\1+\2/p' pubspec.yaml)
[[ -n "$version" ]] || { echo 'Expected version: name+code in pubspec.yaml' >&2; exit 1; }
check_abi() {
  local target=$1 abi=$2 suffix=$3 apk badging expected
  # Let Flutter regenerate the release plugin registrant without test plugins.
  flutter build apk --release --split-per-abi --target-platform="$target"
  cmp pubspec.lock.fdroid pubspec.lock
  apk="build/app/outputs/flutter-apk/app-$abi-release.apk"
  badging=$("$aapt" dump badging "$apk")
  expected="package: name='com.ventouxlabs.paperlessgo.nogoogle' versionCode='${version#*+}$suffix' versionName='${version%+*}'"
  if [[ "$badging" != "$expected"* ]] || ! grep -Fxq "native-code: '$abi'" <<<"$badging"; then
    echo "Unexpected package, version or architecture in $apk" >&2
    grep -E '^(package|native-code):' <<<"$badging" >&2 || true
    exit 1
  fi
  if unzip -Z1 "$apk" | grep -iE 'pdfrx|pdfium'; then
    echo "pdfrx or PDFium found in $apk" >&2
    exit 1
  fi
  # Dart keeps the names of the packages it compiled in.
  unzip -p "$apk" "lib/$abi/libapp.so" >"$work/libapp.so"
  if ! grep -aq 'package:pdfx/' "$work/libapp.so"; then
    echo "No pdfx viewer found in $apk" >&2
    exit 1
  fi
  if grep -aoE -m1 'package:(pdfrx|pdfium)[a-z_]*/' "$work/libapp.so"; then
    echo "pdfrx or PDFium code found in $apk" >&2
    exit 1
  fi
  echo "Verified $abi $expected"
}
check_abi android-arm armeabi-v7a 1
check_abi android-arm64 arm64-v8a 2
check_abi android-x64 x86_64 3
