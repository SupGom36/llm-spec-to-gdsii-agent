# signoff.tcl - RC extraction (OpenRCX), static timing, power, final outputs
source $::env(SCRIPTS_DIR)/common.tcl
read_libs
read_db $::RES/route.odb
read_sdc $::env(SDC_FILE)
set_wire_rc_layers
set_propagated_clock [all_clocks]

# parasitic extraction with OpenRCX (PDK rules) -> SPEF
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $::env(RCX_RULES) -lef_res
write_spef $::RES/$::TOP.spef
read_spef $::RES/$::TOP.spef

timing_reports signoff
timing_metrics sta_tt_
report_power > $::RPT/signoff.power.rpt
# NOTE: typical corner (tt, 25C, 1.80V) only. Multi-corner sign-off (ss/ff) is a next step.

design_metrics final_
write_metrics signoff

# outputs for GDS, LVS and gate-level simulation
global_connect
write_def $::RES/$::TOP.def
write_verilog $::RES/$::TOP.nl.v
write_verilog -include_pwr_gnd $::RES/$::TOP.pnl.v
write_db $::RES/$::TOP.odb
