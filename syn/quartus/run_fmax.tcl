# Quartus Prime 18.1 Full Compile (Fmax) for the 4 adders + behavioral `+` reference at WIDTH=32
# Run from syn/quartus/work/:
#   quartus_sh -t ..\run_fmax.tcl

load_package flow

set adders {
    {wrap_rca          0 3 "../../../4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v"                VERILOG_FILE}
    {wrap_cla          1 3 "../../../4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v"        VERILOG_FILE}
    {wrap_bka          2 3 "../../../4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv"                   SYSTEMVERILOG_FILE}
    {wrap_ksa          3 3 "../../../4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv"                 SYSTEMVERILOG_FILE}
    {wrap_beh          4 3 "../../../4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v"                VERILOG_FILE}
    {wrap_ksa_pipe_c2  5 2 "../../../4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv"        SYSTEMVERILOG_FILE}
    {wrap_ksa_pipe_c3  5 3 "../../../4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv"        SYSTEMVERILOG_FILE}
}

foreach item $adders {
    lassign $item proj arch cut rtl_file ftype
    puts "=== Running full compile: $proj (ARCH=$arch, CUT=$cut, WIDTH=32) ==="

    project_new $proj -overwrite
    set_global_assignment -name FAMILY "Cyclone V"
    set_global_assignment -name DEVICE 5CSXFC6D6F31C6
    set_global_assignment -name TOP_LEVEL_ENTITY wrap_adder
    set_global_assignment -name VERILOG_INPUT_VERSION SYSTEMVERILOG_2005
    set_global_assignment -name SYSTEMVERILOG_FILE "../wrap_adder.sv"
    # wrap_beh (ARCH=4) does not instantiate a DUT; the RCA file is only added so
    # every generate branch of wrap_adder can be resolved by the parser.
    set_global_assignment -name $ftype $rtl_file
    set_global_assignment -name SDC_FILE "../wrap.sdc"
    set_parameter -name WIDTH 32
    set_parameter -name ARCH $arch
    set_parameter -name CUT $cut

    if {[catch {execute_flow -compile} msg]} {
        puts "FIT_FAIL $proj: $msg"
    } else {
        puts "FIT_PASS $proj"
    }
    project_close
}

# Multiplier comparison: v1.2 6-stage Dadda tree
set mults {
    {wrap_dadda_v12 "../../../4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v" VERILOG_FILE}
}
foreach item $mults {
    lassign $item proj rtl_file ftype
    puts "=== Running full compile: $proj (WIDTH=32) ==="
    project_new $proj -overwrite
    set_global_assignment -name FAMILY "Cyclone V"
    set_global_assignment -name DEVICE 5CSXFC6D6F31C6
    set_global_assignment -name TOP_LEVEL_ENTITY wrap_mult
    set_global_assignment -name VERILOG_INPUT_VERSION SYSTEMVERILOG_2005
    set_global_assignment -name SYSTEMVERILOG_FILE "../wrap_mult.sv"
    set_global_assignment -name $ftype $rtl_file
    set_global_assignment -name SDC_FILE "../wrap.sdc"
    set_parameter -name WIDTH 32
    if {[catch {execute_flow -compile} msg]} {
        puts "FIT_FAIL $proj: $msg"
    } else {
        puts "FIT_PASS $proj"
    }
    project_close
}
