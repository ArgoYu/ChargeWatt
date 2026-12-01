#!/bin/zsh
set -euo pipefail

SCRIPT_DIR=${0:A:h}
APP_DIR=${SCRIPT_DIR:h}
SMC_SOURCE="$APP_DIR/Resources/smc"
HELPER_SOURCE="$APP_DIR/Resources/chargewatt-helper.sh"
HELPER=/Library/PrivilegedHelperTools/com.codex.ChargeWattHelper
SMC=/Library/PrivilegedHelperTools/com.codex.ChargeWattSMC
SUDOERS=/etc/sudoers.d/chargewatt
CURRENT_USER=$(id -un)
TMP_RULES=$(mktemp)
trap 'rm -f "$TMP_RULES"' EXIT

echo "ChargeWatt Advanced Mode Installer"
echo "This installs a restricted root helper for battery power-path control."
echo "macOS will ask for your administrator password."
sudo -v

sudo install -d -o root -g wheel -m 755 /Library/PrivilegedHelperTools
sudo install -o root -g wheel -m 755 "$SMC_SOURCE" "$SMC"
sudo install -o root -g wheel -m 755 "$HELPER_SOURCE" "$HELPER"

{
  echo "# ChargeWatt: fixed, validated power-mode commands only"
  echo "$CURRENT_USER ALL=(root) NOPASSWD: $HELPER hybrid"
  echo "$CURRENT_USER ALL=(root) NOPASSWD: $HELPER power"
  echo "$CURRENT_USER ALL=(root) NOPASSWD: $HELPER battery"
  echo "$CURRENT_USER ALL=(root) NOPASSWD: $HELPER status"
} > "$TMP_RULES"
chmod 440 "$TMP_RULES"
sudo visudo -cf "$TMP_RULES"
sudo install -o root -g wheel -m 440 "$TMP_RULES" "$SUDOERS"

echo "Testing read-only SMC access…"
sudo -n "$HELPER" status
echo
echo "Installation complete. Choose a mode from the ChargeWatt menu."
read -k 1 "?Press any key to close…"
