#!/usr/bin/env bash
# Run integration_test/app_flows_device_test.dart on an emulator, and act as
# the other app when the test asks for a share. See docs/device-flow-tests.md.
set -euo pipefail

if [[ ! ${1:-} =~ ^emulator-[0-9]+$ ]]; then
  echo "Usage: $0 emulator-<port>" >&2
  exit 2
fi
export ANDROID_SERIAL=$1
cd "$(dirname "$0")/.."
package=com.ventouxlabs.paperlessgo.debug
name="paperless-go-share-$$.pdf"
remote="/storage/emulated/0/Download/$name"
work=$(mktemp -d)
trap 'rm -rf -- "$work"; adb shell rm -f "$remote" </dev/null || true' EXIT

# A new key for every run, so none is ever committed.
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj '/CN=localhost' \
  -addext 'subjectAltName=DNS:localhost' \
  -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null

printf '%%PDF-1.4\n%% shared by run %s at %s\n%%%%EOF\n' "$$" "$(date +%s%N)" \
  >"$work/$name"
adb push "$work/$name" "$remote" >/dev/null
adb shell content call --uri content://media/ --method scan_file --arg "$remote"
id=$(adb shell "content query --uri content://media/external/file \
  --projection _id --where \"_display_name='$name'\"" |
  tr -d '\r' | sed -n 's/.*_id=\([0-9]*\).*/\1/p')
[[ $id =~ ^[0-9]+$ ]] || { echo "MediaStore did not index $name" >&2; exit 1; }
shared="content://media/external/file/$id"

# The test types with the software keyboard, whatever the host has.
adb shell settings put secure show_ime_with_hard_keyboard 1

# Leave the app, then share the way a file manager does: an implicit SEND
# whose content URI belongs to another app and is readable only through the
# grant. `am` attaches the grant to the data URI but not to EXTRA_STREAM, so
# both are set, as some real apps do.
send_share() {
  adb shell input keyevent KEYCODE_HOME
  sleep 2
  adb shell am start -W -a android.intent.action.SEND -t application/pdf \
    -d "$shared" --eu android.intent.extra.STREAM "$shared" \
    --grant-read-uri-permission -p "$package"
}

flutter test --no-pub -r expanded -d "$ANDROID_SERIAL" \
  --dart-define="DEVICE_TEST_CERTIFICATE=$(base64 -w0 "$work/cert.pem")" \
  --dart-define="DEVICE_TEST_PRIVATE_KEY=$(base64 -w0 "$work/key.pem")" \
  --dart-define="DEVICE_TEST_SHARED_NAME=$name" \
  --dart-define="DEVICE_TEST_SHARED_BYTES=$(base64 -w0 "$work/$name")" \
  integration_test/app_flows_device_test.dart 2>&1 |
  while IFS= read -r line; do
    printf '%s\n' "$line"
    if [[ $line == *'DEVICE_TEST_HOST: share the file now'* ]]; then
      send_share </dev/null
    fi
  done
