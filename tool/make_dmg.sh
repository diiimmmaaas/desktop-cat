#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter build macos

version=$(sed -n 's/^version:[[:space:]]*\([^+]*\).*/\1/p' pubspec.yaml)
app="build/macos/Build/Products/Release/Desktop Cat.app"
dmg="build/Desktop Cat ${version}.dmg"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

ditto "$app" "$stage/Desktop Cat.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname "Desktop Cat" -srcfolder "$stage" -ov -format UDZO "$dmg"

echo "$dmg"
