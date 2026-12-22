# constraints.sdc - timing constraints for rv32i_core
# CLOCK_PERIOD comes from flow/config.json via the environment
set period $::env(CLOCK_PERIOD)
create_clock -name clk -period $period [get_ports clk]
set_clock_uncertainty 0.25 [get_clocks clk]
set_clock_transition  0.15 [get_clocks clk]

# the memory bus is assumed to use 30% of the cycle on each side
set non_clk [delete_from_list [all_inputs] [get_ports clk]]
set_input_delay  [expr {0.3 * $period}] -clock clk $non_clk
set_output_delay [expr {0.3 * $period}] -clock clk [all_outputs]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $non_clk
set_load 0.0334 [all_outputs]
set_false_path -from [get_ports rst_n]
