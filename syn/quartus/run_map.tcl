# Quartus Prime 18.1 Analysis & Synthesis batch script for 18 datapath modules
# Run from syn/quartus/work/:
#   quartus_sh -t ..\run_map.tcl

load_package flow

# Optional override: set DSP_LOGIC_ONLY=1 in environment to force logic-element multipliers
set dsp_logic_only 0
if {[info exists ::env(DSP_LOGIC_ONLY)] && $::env(DSP_LOGIC_ONLY) eq "1"} {
    set dsp_logic_only 1
}

# {project_name top_entity rel_path file_type width}
set modules {
    {rca_addsub                rca_addsub                "../../../4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v"                       VERILOG_FILE       32}
    {cla_addsub                cla_addsub                "../../../4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v"               VERILOG_FILE       32}
    {bka_addsub                bka_addsub                "../../../4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv"                            SYSTEMVERILOG_FILE 32}
    {ksa_addsub                ksa_addsub                "../../../4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv"                          SYSTEMVERILOG_FILE 32}
    {csa_addsub                csa_addsub                "../../../4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder.v"                             VERILOG_FILE       32}
    {ksa_addsub_pipe           ksa_addsub_pipe           "../../../4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv"              SYSTEMVERILOG_FILE 32}
    {shift_add_multiplier      shift_add_multiplier      "../../../4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add.v"                           VERILOG_FILE       32}
    {booth_radix2              booth_radix2              "../../../4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v"                   VERILOG_FILE       32}
    {booth_radix4              booth_radix4              "../../../4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v"                   VERILOG_FILE       32}
    {array_multiplier          array_multiplier          "../../../4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array.v"                                       VERILOG_FILE       32}
    {radix4_dadda_multiplier   radix4_dadda_multiplier   "../../../4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v"                       VERILOG_FILE       32}
    {vedic_multiplier          vedic_multiplier          "../../../4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic.v"                                       VERILOG_FILE       32}
    {restoring_divider         restoring_divider         "../../../4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v"                                    VERILOG_FILE       32}
    {non_restoring_divider     non_restoring_divider     "../../../4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider.v"                            VERILOG_FILE       32}
    {srt_radix2_divider        srt_radix2_divider        "../../../4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider.v"                                VERILOG_FILE       32}
    {srt_radix4_divider        srt_radix4_divider        "../../../4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v"                                VERILOG_FILE       32}
    {leading_count             leading_count             "../../../4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear.sv" SYSTEMVERILOG_FILE 32}
    {leading_count_tree        leading_count_tree        "../../../4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv"     SYSTEMVERILOG_FILE 32}
    {popcount_lut_csa          popcount_lut_csa          "../../../4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count.sv"                       SYSTEMVERILOG_FILE 64}
    {popcount_lut_csa_w1024    popcount_lut_csa          "../../../4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count.sv"                       SYSTEMVERILOG_FILE 1024}
}

foreach item $modules {
    lassign $item proj top rtl_file ftype width
    if {$dsp_logic_only} {
        set proj "${proj}_nodsp"
    }

    puts "=== Running map: $proj (top=$top, WIDTH=$width) ==="
    project_new $proj -overwrite
    set_global_assignment -name FAMILY "Cyclone V"
    set_global_assignment -name DEVICE 5CSXFC6D6F31C6
    set_global_assignment -name TOP_LEVEL_ENTITY $top
    set_global_assignment -name VERILOG_INPUT_VERSION SYSTEMVERILOG_2005
    set_global_assignment -name $ftype $rtl_file
    set_parameter -name WIDTH $width
    if {$dsp_logic_only} {
        set_global_assignment -name DSP_BLOCK_BALANCING "LOGIC ELEMENTS"
    }

    if {[catch {execute_module -tool map} msg]} {
        puts "MAP_FAIL $proj (WIDTH=$width): $msg"
    } else {
        puts "MAP_PASS $proj (WIDTH=$width)"
    }
    project_close
}
