#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
container='iCloud.dev.kasianov.scout-demo'
profile="${SCOUT_SEED_PROFILE:-}"
identity="${SCOUT_SEED_IDENTITY:-}"

if [[ ! -f "$profile" || -z "$identity" ]]; then
    printf '%s\n' 'Set SCOUT_SEED_PROFILE and SCOUT_SEED_IDENTITY before building ScoutSeed.' >&2
    exit 1
fi

mkdir -p "$root/.build"
scratch="$(mktemp -d "$root/.build/scout-seed.XXXXXXXX")"
trap 'rm -rf "$scratch"' EXIT

profile_plist="$scratch/profile.plist"
security cms -D -i "$profile" > "$profile_plist"
plist_buddy=/usr/libexec/PlistBuddy

profile_value() {
    "$plist_buddy" -c "Print :Entitlements:$1" "$profile_plist"
}

app_id="$(profile_value com.apple.application-identifier)"
team_id="$(profile_value com.apple.developer.team-identifier)"
if [[ "$app_id" != *.* || "$app_id" == *'*'* ]]; then
    printf '%s\n' 'The provisioning profile must specify an explicit macOS app identifier.' >&2
    exit 1
fi
bundle_id="${app_id#*.}"

profile_allows() {
    profile_value "$1" | sed 's/^[[:space:]]*//' | grep -Fx "$2" >/dev/null
}

if ! profile_allows com.apple.developer.icloud-container-identifiers "$container" ||
   ! profile_allows com.apple.developer.icloud-container-environment Development ||
   { ! profile_allows com.apple.developer.icloud-services CloudKit &&
     ! profile_allows com.apple.developer.icloud-services '*'; }; then
    printf 'The profile must permit CloudKit Development for %s.\n' "$container" >&2
    exit 1
fi

swift=(xcrun --sdk macosx swift build --package-path "$root" -c release)
"${swift[@]}" --product scout-seed
binary_path="$("${swift[@]}" --show-bin-path)"

app="$scratch/ScoutSeed.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary_path/scout-seed" "$app/Contents/MacOS/"
cp "$profile" "$app/Contents/embedded.provisionprofile"
for resource in "$binary_path"/*.bundle; do
    [[ -d "$resource" ]] || continue
    cp -R "$resource" "$app/Contents/Resources/"
done

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleIdentifier</key><string>$bundle_id</string>
    <key>CFBundleExecutable</key><string>scout-seed</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleName</key><string>ScoutSeed</string>
</dict></plist>
PLIST

entitlements="$scratch/entitlements.plist"
cat > "$entitlements" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>com.apple.application-identifier</key><string>$app_id</string>
    <key>com.apple.developer.team-identifier</key><string>$team_id</string>
    <key>com.apple.developer.icloud-container-identifiers</key><array><string>$container</string></array>
    <key>com.apple.developer.icloud-container-environment</key><string>Development</string>
    <key>com.apple.developer.icloud-services</key><array><string>CloudKit</string></array>
</dict></plist>
PLIST

codesign --force --sign "$identity" --entitlements "$entitlements" "$app"
codesign --verify --strict "$app"

output="$root/.build/ScoutSeed.app"
rm -rf "$output"
mv "$app" "$output"
printf 'Built %s\n' "$output/Contents/MacOS/scout-seed"
