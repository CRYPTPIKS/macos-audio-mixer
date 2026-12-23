#!/bin/bash
# Bikin "build/MacOs Audio Mixer.app". Cukup butuh Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSI=$(sed -n 's/.*version = "\(.*\)".*/\1/p' Sources/MixerCore/AppInfo.swift)
APP="build/MacOs Audio Mixer.app"

swift build -c release --product MacOsAudioMixer
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/MacOsAudioMixer" "$APP/Contents/MacOS/"
sed "s/__VERSI__/$VERSI/g" Resources/Info.plist > "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist"
# Tanda tangan ad-hoc (gratis, tanpa akun Apple Developer). Syarat identitasnya ditulis sendiri pakai nama
# bundle; bawaannya hash isi app, jadi macOS nganggep tiap versi app beda dan izin audionya ilang tiap update.
ID=$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")
codesign --force --sign - --requirements "=designated => identifier \"$ID\"" "$APP"
codesign --verify --strict "$APP"
echo "Jadi: $APP (v$VERSI)"
