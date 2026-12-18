#!/usr/bin/env bash
set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULTS_DIR="$ROOT_DIR/results/iverilog"
mkdir -p "$RESULTS_DIR"

SUMMARY_LOG="$RESULTS_DIR/summary.log"
: > "$SUMMARY_LOG"

PASS_CNT=0
FAIL_CNT=0

run_iverilog() {
    local name="$1"
    local extra_flags="$2"
    shift 2
    local log_file="$RESULTS_DIR/${name}.log"
    local vvp_file="/tmp/${name}.vvp"

    echo "=== Running $name (iverilog) ==="
    if iverilog -g2012 -Wall $extra_flags -o "$vvp_file" "$@" > "$log_file" 2>&1; then
        if vvp "$vvp_file" >> "$log_file" 2>&1; then
            if grep -q "ALL TESTS PASSED" "$log_file"; then
                echo "[PASS] $name" | tee -a "$SUMMARY_LOG"
                PASS_CNT=$((PASS_CNT + 1))
            else
                echo "[FAIL] $name (missing ALL TESTS PASSED in log)" | tee -a "$SUMMARY_LOG"
                FAIL_CNT=$((FAIL_CNT + 1))
            fi
        else
            echo "[FAIL] $name (vvp exit != 0)" | tee -a "$SUMMARY_LOG"
            FAIL_CNT=$((FAIL_CNT + 1))
        fi
    else
        echo "[FAIL] $name (compile error)" | tee -a "$SUMMARY_LOG"
        FAIL_CNT=$((FAIL_CNT + 1))
    fi
    rm -f "$vvp_file"
}

cd "$ROOT_DIR"

# 4.1 Adder / Subtractor
run_iverilog "4.1.1_Ripple_Carry_Adder"     "" "4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v"         "4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder_tb.v"
run_iverilog "4.1.2_Carry_Look_Ahead_Adder" "" "4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v" "4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder_tb.v"
run_iverilog "4.1.3_Brent_Kung_Adder"       "" "4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv"            "4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder_tb.sv"
run_iverilog "4.1.4_Kogge_Stone_Adder"      "" "4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv"          "4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder_tb.sv"
run_iverilog "4.1.5_Carry_Save_Adder"       "" "4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder.v"             "4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder_tb.v"
run_iverilog "4.1.6_Kogge_Stone_Pipelined"  "" "4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv" "4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined_tb.sv"

# 4.2 Multiplier
run_iverilog "4.2.1_Sequential_Shift_Add"    "" "4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add.v"         "4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add_tb.v"
run_iverilog "4.2.2_Sequential_Booth_Radix2" "" "4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v" "4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2_tb.v"
run_iverilog "4.2.3_Sequential_Booth_Radix4" "" "4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v" "4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4_tb.v"
run_iverilog "4.2.4_Parallel_Array"          "" "4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array.v"                     "4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array_tb.v"
run_iverilog "4.2.5_Parallel_Radix4_Dadda"   "" "4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v"     "4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda_tb.v"
run_iverilog "4.2.6_Parallel_Vedic"          "" "4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic.v"                     "4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic_tb.v"

# 4.3 Divider
run_iverilog "4.3.1_Restoring_Divider"     "" "4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v"         "4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider_tb.v"
run_iverilog "4.3.2_Non_Restoring_Divider" "" "4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider.v" "4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider_tb.v"
run_iverilog "4.3.3_SRT_Radix2_Divider"    "" "4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider.v" "4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider_tb.v"
run_iverilog "4.3.4_SRT_Radix4_Divider"    "" "4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v" "4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider_tb.v"

# 4.4 Parameterized Combinational Datapath
run_iverilog "4.4.1_Leading_Count_Linear" "" "4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear.sv" "4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear_tb.sv"
run_iverilog "4.4.2_Leading_Count_Tree"   "" "4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv"     "4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree_tb.sv"
run_iverilog "4.4.3_Pop_Count"            "-pRECURSIVE_MOD_LIMIT=20" "4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count.sv" "4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count_tb.sv"

echo ""
echo "========================================" | tee -a "$SUMMARY_LOG"
echo "TOTAL: PASS=$PASS_CNT  FAIL=$FAIL_CNT"   | tee -a "$SUMMARY_LOG"
echo "========================================" | tee -a "$SUMMARY_LOG"

if [ "$FAIL_CNT" -ne 0 ]; then
    exit 1
fi
exit 0
