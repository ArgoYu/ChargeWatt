#!/bin/zsh
set -euo pipefail

SCRIPT_DIR=${0:A:h}
OUTPUT_DIR=${1:-"$SCRIPT_DIR/dist"}
APP_DIR="$OUTPUT_DIR/ChargeWatt.app"

DEPENDENCY_DIR="$SCRIPT_DIR/.build/smc"
UPSTREAM_REV=8288167d8bcfd396120a005ad3528a1e73904f2a
mkdir -p "$DEPENDENCY_DIR"
if [[ ! -f "$DEPENDENCY_DIR/smc" ]]; then
  curl --fail --location "https://raw.githubusercontent.com/actuallymentor/battery/$UPSTREAM_REV/dist/smc" -o "$DEPENDENCY_DIR/smc"
fi
echo "e3b4392c966dee700f3e1d6cc3812c0d487954c3d6d77b91f521a9590aadae44  $DEPENDENCY_DIR/smc" | shasum -a 256 -c -
cp "$SCRIPT_DIR/SMC-LICENSE.txt" "$DEPENDENCY_DIR/LICENSE"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
clang "$SCRIPT_DIR/main.m" \
  -o "$APP_DIR/Contents/MacOS/ChargeWatt" \
  -framework Cocoa -framework IOKit \
  -fobjc-arc -O2
cp "$SCRIPT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$DEPENDENCY_DIR/smc" "$APP_DIR/Contents/Resources/smc"
cp "$DEPENDENCY_DIR/LICENSE" "$APP_DIR/Contents/Resources/SMC-LICENSE.txt"
cp "$SCRIPT_DIR/chargewatt-helper.sh" "$APP_DIR/Contents/Resources/chargewatt-helper.sh"
cp "$SCRIPT_DIR/install-helper.command" "$APP_DIR/Contents/Resources/Install ChargeWatt Helper.command"
cp "$SCRIPT_DIR/uninstall-helper.command" "$APP_DIR/Contents/Resources/Uninstall ChargeWatt Helper.command"
chmod 755 "$APP_DIR/Contents/Resources/smc" "$APP_DIR/Contents/Resources/chargewatt-helper.sh" "$APP_DIR/Contents/Resources/"*.command
xattr -cr "$APP_DIR"
codesign --force --deep --sign - "$APP_DIR"
echo "$APP_DIR"
