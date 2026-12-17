#!/bin/bash
#
# Builds Utilities for Apple silicon and Intel, signs it with your Developer ID, has Apple notarize
# it, and zips it for direct download.
#
#     scripts/release.sh [--skip-notarization]
#
# It writes build/release/<version>/:
#
#     Utilities-<version>.zip   The file to distribute
#     Utilities.app             The app in the zip
#     Utilities.xcarchive       The debug symbols for crash reports from this version; keep it
#
# Before the first release:
#
#   1. Set DEVELOPMENT_TEAM in Configs/Signing.local.xcconfig, as Configs/Signing.xcconfig describes.
#   2. Install a Developer ID Application certificate for that team, in Xcode > Settings > Accounts >
#      Manage Certificates.
#   3. Save your notarization credentials in the keychain, with an app-specific password from
#      https://account.apple.com:
#
#          xcrun notarytool store-credentials Utilities --apple-id <Apple ID> --team-id <team ID>
#
#      To use credentials saved under another name, set NOTARY_PROFILE to that name.
#
# --skip-notarization tries the build and signing without notarizing. Gatekeeper blocks that build
# on other Macs, so its zip is named Utilities-<version>-unnotarized.zip.

set -euo pipefail

notarize=true
if [[ $# -eq 1 && $1 == --skip-notarization ]]; then
    notarize=false
elif [[ $# -ne 0 ]]; then
    echo "usage: scripts/release.sh [--skip-notarization]" >&2
    exit 64
fi
notary_profile=${NOTARY_PROFILE:-Utilities}

step() { printf '\n==> %s\n' "$*"; }
fail() { printf 'error: %s\n' "$*" >&2; exit 1; }

# ditto, unlike zip, keeps the symbolic links that the signature covers. The app needs no extended
# attributes, which other unzip tools would show as a __MACOSX folder.
zip_app() { ditto -c -k --norsrc --noextattr --keepParent "$1" "$2"; }

cd "$(dirname "$0")/.."

# MARK: - Checks

build_settings=$(xcodebuild -project Utilities.xcodeproj -target Utilities -configuration Release -showBuildSettings 2>/dev/null) \
    || fail "Couldn't read the build settings of Utilities.xcodeproj."
build_setting() {
    awk -F ' = ' -v name="$1" '$1 ~ "^ *" name "$" { print $2; exit }' <<<"$build_settings"
}
team_id=$(build_setting DEVELOPMENT_TEAM)
version=$(build_setting MARKETING_VERSION)
build_number=$(build_setting CURRENT_PROJECT_VERSION)

[[ -n $team_id ]] || fail "Set DEVELOPMENT_TEAM in Configs/Signing.local.xcconfig, as Configs/Signing.xcconfig describes."
[[ -n $version ]] || fail "The Utilities target has no version (MARKETING_VERSION)."

identities=$(security find-identity -v -p codesigning)
grep -q "\"Developer ID Application: .* ($team_id)\"" <<<"$identities" \
    || fail "The keychain has no Developer ID Application certificate for team $team_id. Create one in Xcode > Settings > Accounts > Manage Certificates."

if $notarize; then
    # Fails in seconds, rather than after the build, when the credentials are missing or wrong.
    xcrun notarytool history --keychain-profile "$notary_profile" >/dev/null \
        || fail "Can't notarize with the credentials saved as \"$notary_profile\". Save them with: xcrun notarytool store-credentials $notary_profile --apple-id <Apple ID> --team-id $team_id"
fi

if [[ -n $(git status --porcelain --untracked-files=no 2>/dev/null) ]]; then
    echo "warning: there are uncommitted changes, so this build won't match a commit" >&2
fi

# MARK: - Build

output=build/release/$version
archive=$output/Utilities.xcarchive
app=$output/Utilities.app
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rm -rf "$output"
mkdir -p "$output"

step "Building Utilities $version ($build_number)"
xcodebuild archive \
    -project Utilities.xcodeproj \
    -scheme Utilities \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -archivePath "$archive" \
    -derivedDataPath "$work/DerivedData" \
    -disableAutomaticPackageResolution \
    -quiet

step "Signing with Developer ID"
cat >"$work/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>signingStyle</key>
    <string>manual</string>
    <key>signingCertificate</key>
    <string>Developer ID Application</string>
    <key>teamID</key>
    <string>$team_id</string>
</dict>
</plist>
EOF
xcodebuild -exportArchive \
    -archivePath "$archive" \
    -exportPath "$work/export" \
    -exportOptionsPlist "$work/ExportOptions.plist" \
    -quiet
mv "$work/export/Utilities.app" "$app"

codesign --verify --strict --deep "$app"
signature=$(codesign --display --verbose=2 "$app" 2>&1)
grep -q "^Authority=Developer ID Application: .* ($team_id)$" <<<"$signature" \
    || fail "Utilities.app isn't signed with the Developer ID of team $team_id."
grep -q "^CodeDirectory .*(runtime)" <<<"$signature" \
    || fail "Utilities.app doesn't use the hardened runtime, which notarization requires."

# MARK: - Notarize

if $notarize; then
    step "Notarizing, which usually takes a few minutes"
    zip_app "$app" "$work/Utilities.zip"
    # The result's status, not the exit status, says whether Apple accepted the app.
    xcrun notarytool submit "$work/Utilities.zip" --keychain-profile "$notary_profile" \
        --wait --timeout 1h --output-format plist >"$work/notarization.plist" || true
    status=$(plutil -extract status raw -o - "$work/notarization.plist" 2>/dev/null || true)
    if [[ $status != Accepted ]]; then
        cat "$work/notarization.plist" >&2
        if submission_id=$(plutil -extract id raw -o - "$work/notarization.plist" 2>/dev/null); then
            xcrun notarytool log "$submission_id" --keychain-profile "$notary_profile" >&2 || true
        fi
        fail "Apple didn't notarize Utilities; the output above says why."
    fi

    # The ticket in the app lets Gatekeeper accept it without asking Apple, as when offline.
    xcrun stapler staple "$app"
    spctl --assess --type execute --verbose=2 "$app" || fail "Gatekeeper doesn't accept Utilities.app."
    zip=$output/Utilities-$version.zip
else
    zip=$output/Utilities-$version-unnotarized.zip
fi

# MARK: - Zip

step "Zipping"
zip_app "$app" "$zip"

step "Done"
echo "$zip"
echo "SHA-256: $(shasum -a 256 "$zip" | cut -d ' ' -f 1)"
if ! $notarize; then
    echo "This build isn't notarized, so Gatekeeper blocks it on other Macs. Don't distribute it."
fi
