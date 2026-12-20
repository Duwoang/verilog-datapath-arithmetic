#!/usr/bin/env bash
# Usage: bash syn/asic/run_yosys.sh <path-to-liberty> [delay_target_ps] [out_dir]
set -euo pipefail

LIB=${1:?usage: run_yosys.sh <liberty.lib> [delay_target_ps] [out_dir]}
DTGT=${2:-5000}
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT=${3:-$ROOT/results/asic}
mkdir -p "$OUT"

SRC="$ROOT/4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v \
     $ROOT/4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v \
     $ROOT/4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv \
     $ROOT/4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv \
     $ROOT/4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv \
     $ROOT/syn/quartus/wrap_adder.sv"

ABC_CMD="abc -D $DTGT -liberty $LIB"
if [ "$DTGT" -le 2000 ]; then
  SCR="/tmp/abc_d${DTGT}.scr"
  printf 'strash; dch -f; map -D %s; buffer; upsize -D %s; dnsize -D %s; stime -p\n' "$DTGT" "$DTGT" "$DTGT" > "$SCR"
  ABC_CMD="abc -D $DTGT -script $SCR -liberty $LIB"
fi

# {name arch cut}
ADDER_CASES=(
  "rca:0:3"
  "cla:1:3"
  "bka:2:3"
  "ksa:3:3"
  "plus:4:3"
  "ksa_pipe_c2:5:2"
  "ksa_pipe_c3:5:3"
)

for entry in "${ADDER_CASES[@]}"; do
  IFS=: read -r N ARCH CUT <<< "$entry"
  yosys -l "$OUT/yosys_$N.log" -p "
    read_liberty -lib $LIB
    read_verilog -sv $SRC
    chparam -set ARCH $ARCH -set WIDTH 32 -set CUT $CUT wrap_adder
    synth -noabc -top wrap_adder -flatten
    dfflibmap -liberty $LIB
    $ABC_CMD
    opt_clean
    check -assert
    tee -o $OUT/stat_$N.txt stat -liberty $LIB
    write_verilog -noattr $OUT/net_$N.v
  " > /dev/null
  if grep -q '\$_' "$OUT/net_$N.v"; then
    echo "UNMAPPED cells in net_$N.v"
    exit 1
  fi
  echo "$N (D=${DTGT}ps): area=$(grep -m1 'Chip area' "$OUT/stat_$N.txt" | awk '{print $NF}') um^2, flops=$(grep -c 'sky130_fd_sc_hd__dfxtp' "$OUT/net_$N.v")"
done
