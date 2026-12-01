#!/bin/zsh
set -euo pipefail

HELPER=/Library/PrivilegedHelperTools/com.codex.ChargeWattHelper
SMC=/Library/PrivilegedHelperTools/com.codex.ChargeWattSMC

if [[ -x "$HELPER" ]]; then sudo "$HELPER" hybrid || true; fi
sudo rm -f /etc/sudoers.d/chargewatt "$HELPER" "$SMC"
echo "ChargeWatt helper removed and Hybrid mode restored."
read -k 1 "?Press any key to close…"
