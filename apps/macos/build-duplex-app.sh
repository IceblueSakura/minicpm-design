#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 3 || -z ${OMNI_SIGN_IDENTITY:-} ]]; then
    printf 'Usage: OMNI_SIGN_IDENTITY=<Apple Development identity> bash %s BUILT_HELPER REFERENCE_WAV NEW_OUTPUT_DIR\n' "$0" >&2
    exit 2
fi

mac=$(cd "$(dirname "$0")" && pwd)
omni=$(cd "$mac/../../../omni-duplex" && pwd)
helper=$1 voice=$2 dest=$3
[[ -x $helper && -f $voice ]] || { printf 'Build omni-duplex-helper and provide the preset reference WAV first.\n' >&2; exit 2; }
mkdir "$dest"
dest=$(cd "$dest" && pwd)

xcodebuild -quiet -project "$mac/MiniCPM.xcodeproj" -scheme MiniCPM -configuration Debug \
    -destination 'platform=macOS' -derivedDataPath "$dest/DerivedData" \
    CODE_SIGNING_ALLOWED=NO ENABLE_DEBUG_DYLIB=NO 'SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG OMNI_DUPLEX' build

app="$dest/MiniCPM.app"
ditto "$dest/DerivedData/Build/Products/Debug/MiniCPM.app" "$app"
contents="$app/Contents"
identifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$contents/Info.plist")
worker_id="$identifier.omni-duplex-helper"
stage="$dest/HelperStage"
cmake -DHELPER="$helper" -DSTAGE="$stage" -DAPP_HELPER_IDENTIFIER="$worker_id" \
    -P "$omni/cmake/stage-macos-helper.cmake"
cp -R "$stage/Helpers" "$contents/"
ditto "$stage/Frameworks" "$contents/Frameworks"
cp "$voice" "$contents/Resources/default_ref_audio.wav"

sign=(codesign --force --sign "$OMNI_SIGN_IDENTITY" --timestamp=none)
for lib in "$stage/Frameworks/"*.dylib; do
    [[ -L $lib ]] || "${sign[@]}" "$contents/Frameworks/${lib##*/}"
done
"${sign[@]}" --options runtime --identifier "$worker_id" --entitlements "$omni/macos/Helper/Helper.entitlements" \
    "$contents/Helpers/omni-duplex-helper"
"${sign[@]}" --options runtime --entitlements "$mac/Duplex.entitlements" "$app"
codesign --verify --strict --deep "$app"
printf 'Verified signed duplex development App: %s\n' "$app"
