# Usage: sta -exit syn/asic/sta_adder.tcl (set env LIB, NET, PERIOD, TOP before)
read_liberty $::env(LIB)
read_verilog $::env(NET)
if {[info exists ::env(TOP)]} {
  link_design $::env(TOP)
} else {
  link_design wrap_adder
}

create_clock -name clk -period $::env(PERIOD) [get_ports clk]
set_input_delay 0 -clock clk [delete_from_list [all_inputs] [get_ports clk]]
set_output_delay 0 -clock clk [all_outputs]

report_checks -path_delay max -digits 3
report_worst_slack -max -digits 3
report_tns -digits 3
