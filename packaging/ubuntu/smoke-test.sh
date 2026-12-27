#!/usr/bin/env bash
# Runs a few small netlists and compares the results with known values.
# Usage: smoke-test.sh [xyce-binary]
set -euo pipefail

xyce="${1:-Xyce}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp "$here"/smoke-tests/*.cir "$tmp/"
cd "$tmp"

failed=0

run() {
  if ! "$xyce" "$1" > "$1.log" 2>&1; then
    echo "FAIL $1: Xyce returned an error"
    tail -n 30 "$1.log"
    failed=1
    return 1
  fi
}

# check <name> <actual> <expected> <tolerance>
check() {
  if awk -v a="$2" -v e="$3" -v t="$4" \
      'BEGIN { d = a - e; if (d < 0) d = -d; exit !(a != "" && a == a + 0 && d <= t) }'; then
    echo "ok   $1: $2"
  else
    echo "FAIL $1: got '$2', expected $3 +/- $4"
    failed=1
  fi
}

# Reads the value of ".MEASURE ... RESULT" from a measure file.
measured() { awk 'toupper($1) == "RESULT" { print $3 }' "$1"; }

"$xyce" -v

if run rc_tran.cir;  then check "transient (RC)"     "$(measured rc_tran.cir.mt0)"  0.632121 1e-4; fi
if run rc_ac.cir;    then check "AC (RC low pass)"   "$(measured rc_ac.cir.ma0)"    0.707107 1e-5; fi
if run bsim4_dc.cir; then check "DC (BSIM4 inverter)" "$(measured bsim4_dc.cir.ms0)" 0       1e-3; fi
if run divider_hb.cir; then
  check "harmonic balance" \
    "$(awk '$1 ~ /^[0-9]+$/ && $3 > m { m = $3 } END { print m }' divider_hb.cir.HB.TD.prn)" 0.5 0.03
fi

exit "$failed"
