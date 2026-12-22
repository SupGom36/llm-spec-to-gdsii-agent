# route.tcl - global route, antenna repair, fillers, detailed route
source $::env(SCRIPTS_DIR)/common.tcl
load_stage cts.odb
set_propagated_clock [all_clocks]

# signals stay on met1-met4: met5 is the power grid, and the Sky130 via to met5
# (M4M5_PR, 1.42 um pad) is narrower than met5's 1.6 um minimum width
set_routing_layers -signal met1-met4 -clock met3-met4
# reduce usable capacity of the lower layers (pin access / congestion headroom)
set adj $::env(GRT_ADJUSTMENT)
foreach layer {met2 met3 met4} { set_global_routing_layer_adjustment $layer $adj }
# met1 also carries the cell rails and every pin access (mcon from li1), so the
# global router should leave it lighter than the upper layers
set_global_routing_layer_adjustment met1 $::env(GRT_MET1_ADJUSTMENT)

# No -allow_congestion: if the design does not fit, global_route stops with
# GRT-0118 and the agent reads the congestion table from the log (fail fast,
# before spending many minutes in detailed routing).
global_route -guide_file $::RES/route.guide \
    -congestion_iterations 50 \
    -congestion_report_file $::RPT/grt_congestion.rpt \
    -verbose

# antenna repair with diodes, then fillers in the gaps
if {$::env(ANTENNA_REPAIR)} { repair_antennas sky130_fd_sc_hd__diode_2 -iterations 3 }
filler_placement {sky130_fd_sc_hd__fill_8 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_1}
check_placement
global_connect

detailed_route -output_drc $::RPT/drt.drc.rpt \
    -output_maze $::RPT/drt.maze.log \
    -bottom_routing_layer met1 -top_routing_layer met4 \
    -droute_end_iter $::env(DRT_ITERATIONS) \
    -drc_report_iter_step 1 \
    -or_seed 42 \
    -verbose 1

# count remaining routing DRC violations
set n_drc 0
if {[file exists $::RPT/drt.drc.rpt]} {
    set fh [open $::RPT/drt.drc.rpt r]
    while {[gets $fh line] >= 0} { if {[string match "*violation type*" $line]} { incr n_drc } }
    close $fh
}
metric route_drc_violations $n_drc
check_antennas -report_file $::RPT/antenna.rpt
metric antenna_violations [ant::antenna_violation_count]

design_metrics route_
global_connect
write_metrics route
write_db $::RES/route.odb
