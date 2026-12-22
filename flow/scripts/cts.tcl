# cts.tcl - clock tree synthesis, then timing repair with a propagated clock
source $::env(SCRIPTS_DIR)/common.tcl
load_stage place.odb
set_dont_use $::env(DONT_USE_CELLS)

estimate_parasitics -placement
clock_tree_synthesis -root_buf sky130_fd_sc_hd__clkbuf_16 \
    -buf_list {sky130_fd_sc_hd__clkbuf_8 sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_2} \
    -sink_clustering_enable \
    -sink_clustering_size $::env(CTS_CLUSTER_SIZE) \
    -sink_clustering_max_diameter $::env(CTS_CLUSTER_DIAMETER)
set_propagated_clock [all_clocks]

set_placement_padding -global -left $::env(DPL_PAD) -right $::env(DPL_PAD)
detailed_placement
estimate_parasitics -placement
repair_clock_nets

# setup / hold repair (upsizing, buffering, hold buffers)
if {$::env(REPAIR_TIMING)} {
    repair_timing -setup -setup_margin $::env(SETUP_MARGIN) -max_utilization 85
    repair_timing -hold  -hold_margin  $::env(HOLD_MARGIN)  -max_utilization 85
}
detailed_placement
check_placement -verbose

estimate_parasitics -placement
report_clock_skew > $::RPT/cts.skew.rpt
timing_reports cts
timing_metrics cts_
design_metrics cts_
# cells added in this stage (buffers, clock buffers, diodes, fillers) need
# their VPWR/VGND/VPB/VNB pins tied to the power nets, or LVS fails
global_connect
write_metrics cts
write_db $::RES/cts.odb
