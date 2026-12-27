#!/usr/bin/env bash
# Builds the app and runs its unit and UI tests on one kind of device: iphone, ipad, or mac.
# The pictures the UI tests take are saved in .build/pictures-<device>.
# store-iphone and store-ipad take the App Store screenshots instead, on screens of the sizes Apple asks for.
set -euo pipefail
cd "$(dirname "$0")/.."
device="${1:?usage: scripts/test-app.sh iphone|ipad|mac|store-iphone|store-ipad}"
tests=(-skip-testing:LooseLabelsUITests/StorePictures)

case "$device" in
    iphone) family='iPhone' ;;
    ipad) family='iPad' ;;
    mac) family='' ;;
    store-iphone) family='iPhone.*Pro Max' tests=(-only-testing:LooseLabelsUITests/StorePictures) ;;
    store-ipad) family='iPad Pro 13' tests=(-only-testing:LooseLabelsUITests/StorePictures) ;;
    *) echo "unknown device $device" >&2; exit 2 ;;
esac
if [ -n "$family" ]; then
    id=$(xcrun simctl list devices available | grep -E "^ +$family" | tail -1 | grep -Eo '[A-F0-9-]{36}')
    xcrun simctl boot "$id" 2>/dev/null || true
    xcrun simctl bootstatus "$id" -b >/dev/null
    # The clock and full bars Apple uses in its own pictures.
    xcrun simctl status_bar "$id" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
    destination="platform=iOS Simulator,id=$id"
else
    destination='platform=macOS'
fi

(cd App && xcodegen generate)
result=".build/$device.xcresult"
rm -rf "$result" ".build/pictures-$device"
status=0
# The puzzle generator is far slower without optimization, so the tests build with it on.
xcodebuild test \
    -project App/LooseLabels.xcodeproj -scheme LooseLabels -destination "$destination" \
    -derivedDataPath .build/DerivedData -resultBundlePath "$result" \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 300 "${tests[@]}" \
    SWIFT_OPTIMIZATION_LEVEL=-O CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED="$([ "$device" = mac ] && echo YES || echo NO)" \
    >".build/$device.log" 2>&1 || status=$?
grep -E "error:|Test Case .*(passed|failed)|Test run with|✘|\*\* TEST" ".build/$device.log" | sort -u | tail -60 || true
[ -d "$result" ] && xcrun xcresulttool export attachments --path "$result" --output-path ".build/pictures-$device" || true
# Keep the pictures the tests named, under those names, and any that show a failure, and drop the runner's own recordings.
python3 - ".build/pictures-$device" <<'PY'
import json, pathlib, re, sys

folder = pathlib.Path(sys.argv[1])
manifest = folder / "manifest.json"
if manifest.exists():
    for test in json.loads(manifest.read_text()):
        for item in test["attachments"]:
            file = folder / item["exportedFileName"]
            name = item["suggestedHumanReadableName"].split("_")[0]
            if re.match(r"\d+-", name):
                file.rename(folder / f"{name}.png")
            elif item.get("isAssociatedWithFailure"):
                file.rename(folder / f"failure-{file.name}")
            else:
                file.unlink(missing_ok=True)
    manifest.unlink()
PY
exit "$status"
