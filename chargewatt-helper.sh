#!/bin/zsh
set -euo pipefail

SMC=/Library/PrivilegedHelperTools/com.codex.ChargeWattSMC
MODE=${1:-}

[[ -x "$SMC" ]] || { echo "SMC tool is missing" >&2; exit 10; }

read_key() {
  "$SMC" -k "$1" -r 2>&1
}

write_key() {
  "$SMC" -k "$1" -w "$2" >/dev/null
  local actual actual_bytes expected
  actual=$(read_key "$1")
  actual_bytes=${actual##*bytes }
  actual_bytes=${actual_bytes%%)*}
  actual_bytes=${actual_bytes// /}
  expected=${2:l}
  actual_bytes=${actual_bytes:l}
  [[ "$actual_bytes" == "$expected" ]] || { echo "SMC verification failed for $1: $actual" >&2; exit 12; }
}

battery_percent() {
  /usr/bin/pmset -g batt | /usr/bin/awk -F'[;%]' '/InternalBattery/{gsub(/[^0-9]/,"",$1); print $1}'
}

case "$MODE" in
  hybrid)
    write_key CHTE 00000000
    write_key CHIE 00
    ;;
  power)
    write_key CHIE 00
    write_key CHTE 01000000
    ;;
  battery)
    level=$(battery_percent)
    [[ -n "$level" && "$level" -gt 20 ]] || {
      write_key CHTE 00000000
      write_key CHIE 00
      echo "Battery mode requires more than 20% charge" >&2
      exit 20
    }
    write_key CHTE 01000000
    write_key CHIE 08
    ;;
  status)
    echo "CHTE=$(read_key CHTE)"
    echo "CHIE=$(read_key CHIE)"
    ;;
  *)
    echo "Usage: chargewatt-helper {hybrid|power|battery|status}" >&2
    exit 2
    ;;
esac
