#!/usr/bin/env bash
# Line + toggle coverage of ONE module's RTL (testbench excluded).
# Usage: bash scripts/coverage.sh <name> <tb_top> <rtl_file> <tb_file>
set -euo pipefail
NAME=$1; TOP=$2; RTL=$3; TB=$4
ROOT=$(cd "$(dirname "$0")/.." && pwd)
W=/tmp/cov_$NAME; OUT=$ROOT/results/coverage/$NAME
rm -rf "$W" "$OUT"; mkdir -p "$W" "$OUT"

{ echo '/*verilator coverage_off*/'; cat "$ROOT/$TB"; } > "$W/tb_nocov.sv" # count RTL only
sed "s/@TOP@/V$TOP/g" "$ROOT/scripts/cov_main.cpp.in" > "$W/main.cpp"

verilator --cc --exe --build -j 0 --timing --assert -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNOPTFLAT \
  --coverage-line --coverage-toggle --Mdir "$W/obj" --top-module "$TOP" \
  "$ROOT/$RTL" "$W/tb_nocov.sv" "$W/main.cpp" > "$W/build.log" 2>&1

(cd "$W" && ./obj/V"$TOP" > sim.log 2>&1)
grep -q "ALL TESTS PASSED" "$W/sim.log" || { echo "[FAIL] $NAME: testbench did not pass"; exit 1; }
# run from the repo root so the summary prints a relative path, not a local absolute one
(cd "$ROOT" && verilator_coverage --annotate "results/coverage/$NAME" --annotate-min 1 "$W/coverage.dat") | tee "$OUT/summary.txt"
cp "$W/coverage.dat" "$OUT/"
