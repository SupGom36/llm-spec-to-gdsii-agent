# netgen_lvs.tcl - layout-vs-schematic: Magic extracted SPICE vs powered netlist
# run: netgen -batch source netgen_lvs.tcl
set run  $::env(RUN_DIR)
set top  $::env(DESIGN_NAME)

set layout [readnet spice $run/results/$top.ext.spice]
# cell netlist with diodes written as X-calls, the same form Magic extracts
set source [readnet spice $run/results/cells_lvs.spice]
readnet verilog $run/results/$top.pnl.v $source
lvs "$layout $top" "$source $top" $::env(NETGEN_SETUP) $run/reports/lvs.rpt -json
quit
