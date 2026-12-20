#!/usr/bin/env bash
set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULTS_DIR="$ROOT_DIR/results"
LOG_FILE="$RESULTS_DIR/mutation_check.log"
TMP_DIR="/tmp/mut_check_$$"
mkdir -p "$RESULTS_DIR" "$TMP_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

VFLAGS="--binary --timing --assert -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNOPTFLAT"

: > "$LOG_FILE"
echo "=== Mutation Verification Check (Verilator) ===" | tee -a "$LOG_FILE"
verilator --version | tee -a "$LOG_FILE"

CAUGHT=0
TOTAL=0

run_mutant() {
    local name="$1"
    local top="$2"
    local rtl="$3"
    local tb="$4"
    local sed_expr="$5"

    TOTAL=$((TOTAL + 1))
    local mut_rtl="$TMP_DIR/$(basename "$rtl")"
    local obj_dir="$TMP_DIR/obj_${name}"
    sed "$sed_expr" "$ROOT_DIR/$rtl" > "$mut_rtl"
    if cmp -s "$ROOT_DIR/$rtl" "$mut_rtl"; then
        echo "[ERROR]   $name (sed pattern did not match; mutant not applied)" | tee -a "$LOG_FILE"
        return 1
    fi

    if verilator $VFLAGS --Mdir "$obj_dir" --top-module "$top" "$mut_rtl" "$ROOT_DIR/$tb" > "$TMP_DIR/${name}_build.log" 2>&1; then
        # outer 2>/dev/null hides the shell's "Aborted" notice when $fatal aborts the sim
        if { "$obj_dir/V${top}" > "$TMP_DIR/${name}_sim.log" 2>&1; } 2>/dev/null && grep -q "ALL TESTS PASSED" "$TMP_DIR/${name}_sim.log"; then
            echo "[ESCAPED] $name (mutant passed unexpectedly)" | tee -a "$LOG_FILE"
            return 1
        else
            echo "[CAUGHT]  $name (mutant failed as expected)" | tee -a "$LOG_FILE"
            CAUGHT=$((CAUGHT + 1))
        fi
    else
        echo "[ERROR]   $name (mutant failed to compile)" | tee -a "$LOG_FILE"
        return 1
    fi
}

# At least 1 mutant per group (4.1 - 4.4); 4.1.5 re-injects the fixed cout bug
run_mutant "4.1.3_BKA_prefix_invert" \
    "tb_bka_addsub" \
    "4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv" \
    "4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder_tb.sv" \
    's/carry\[i+1\] = G\[FINAL\]\[i\] | (P\[FINAL\]\[i\] & ctrl);/carry[i+1] = G[FINAL][i] \& (P[FINAL][i] | ctrl);/'

run_mutant "4.1.5_CSA_cout_single_bit" \
    "tb_csa_addsub" \
    "4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder.v" \
    "4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder_tb.v" \
    's/(|result\[WIDTH+1:WIDTH\])/result[WIDTH]/'

run_mutant "4.1.6_KSA_pipe_valid_not_delayed" \
    "tb_ksa_addsub_pipe" \
    "4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv" \
    "4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined_tb.sv" \
    's/always @(posedge clk or posedge rst) if (rst) valid_out <= 1'\''b0; else valid_out <= valid_in;/always @(*) valid_out = valid_in;/'

run_mutant "4.2.2_Booth_R2_sub_flip" \
    "tb_booth_radix2" \
    "4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v" \
    "4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2_tb.v" \
    's/2'\''b01:   A_next = A_reg + M_reg;/2'\''b01:   A_next = A_reg - M_reg;/'

run_mutant "4.2.5_Dadda_fa_carry_drop" \
    "tb_radix4_dadda_multiplier" \
    "4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v" \
    "4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda_tb.v" \
    's/wire c_w8_s0_c9_0 = (pp\[0\]\[9\] & pp\[1\]\[9\]) | (pp\[0\]\[9\] & pp\[2\]\[9\]) | (pp\[1\]\[9\] & pp\[2\]\[9\]);/wire c_w8_s0_c9_0 = 1'\''b0;/'

run_mutant "4.3.1_Restoring_sign_flip" \
    "tb_restoring_divider" \
    "4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v" \
    "4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider_tb.v" \
    's/if (!rem_sub\[WIDTH\])/if (rem_sub[WIDTH])/'

run_mutant "4.4.2_LZC_Tree_zero_clamp" \
    "tb_leading_count_tree" \
    "4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv" \
    "4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree_tb.sv" \
    's/g_start  = (WIDTH > (g + 1) \* GROUP_W)/g_start  = (WIDTH < (g + 1) * GROUP_W)/'

echo "=== Mutation Summary: CAUGHT=$CAUGHT/$TOTAL ===" | tee -a "$LOG_FILE"
if [ "$CAUGHT" -ne "$TOTAL" ]; then
    exit 1
fi
exit 0
