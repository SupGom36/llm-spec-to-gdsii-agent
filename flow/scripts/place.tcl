# place.tcl - global placement, electrical repair (resizer), detailed placement
source $::env(SCRIPTS_DIR)/common.tcl
load_stage floorplan.odb

set_dont_use $::env(DONT_USE_CELLS)

# 1. global placement (timing-driven when TIMING_DRIVEN_PLACEMENT=1)
# a quick IO-less placement first, so pins can be placed next to their logic
global_placement -skip_io -density $::env(PLACE_DENSITY)
place_pins -hor_layers met3 -ver_layers met2
# global padding must cover the detailed-placement padding, or legalisation
# runs out of room in dense spots (DPL-0036)
set gpad [expr {max($::env(CELL_PAD), $::env(DPL_PAD))}]
set gpl_args [list -density $::env(PLACE_DENSITY) -pad_left $gpad -pad_right $gpad]
if {$::env(TIMING_DRIVEN_PLACEMENT)} { lappend gpl_args -timing_driven }
if {$::env(ROUTABILITY_DRIVEN_PLACEMENT)} { lappend gpl_args -routability_driven }
global_placement {*}$gpl_args

# 2. electrical repair: buffer long wires, fix slew/cap/fanout
estimate_parasitics -placement
set_max_fanout $::env(MAX_FANOUT) [current_design]
# margins leave headroom for wire RC and antenna diodes added after this point
repair_design -slew_margin $::env(DRV_MARGIN) -cap_margin $::env(DRV_MARGIN)

# 3. legalise
set_placement_padding -global -left $::env(DPL_PAD) -right $::env(DPL_PAD)
detailed_placement
optimize_mirroring
check_placement -verbose

estimate_parasitics -placement
timing_reports place
timing_metrics place_
design_metrics place_
# cells added in this stage (buffers, clock buffers, diodes, fillers) need
# their VPWR/VGND/VPB/VNB pins tied to the power nets, or LVS fails
global_connect
write_metrics place
write_db $::RES/place.odb
