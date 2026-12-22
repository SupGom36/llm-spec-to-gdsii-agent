# magic_gds_drc.tcl - stream out GDSII, run full sign-off DRC, extract for LVS
# run: magic -dnull -noconsole -rcfile <sky130A.magicrc> magic_gds_drc.tcl
set run  $::env(RUN_DIR)
set top  $::env(DESIGN_NAME)
set res  $run/results
set rpt  $run/reports

# 1. real standard-cell layouts from the PDK GDS (read-only), then the routed DEF
drc off
gds readonly true
gds rescale false
gds read $::env(CELL_GDS)
lef read $::env(TECH_LEF)
foreach lef $::env(CELL_LEFS) { lef read $lef }
# routed DEF after the min-area ECO (flow/tools/def_minarea.py)
def read $res/$top.eco.def
load $top
select top cell
cellname filepath $top $res

# 2. GDSII
gds compress 0
gds write $res/$top.gds
puts "GDS written: $res/$top.gds"

# 3. full DRC on the flattened top cell
drc on
drc style drc(full)
drc euclidean on
drc check
drc catchup
set count [drc list count total]
set fh [open $rpt/magic_drc.rpt w]
puts $fh "total_drc_errors $count"
set scale [expr {[cif scale out] * 1.0}]
foreach {why boxes} [drc listall why] {
    puts $fh "[llength $boxes]\t$why"
    # first few error boxes in microns, so a human or the agent can find them
    foreach b [lrange $boxes 0 9] {
        set um {}
        foreach v $b { lappend um [format %.3f [expr {$v * $scale}]] }
        puts $fh "\tat $um"
    }
}
close $fh
puts "MAGIC_DRC_COUNT $count"

# 4. extraction for LVS (devices + connectivity, no parasitics)
extract no all
extract do local
extract unique
extract all
ext2spice lvs
ext2spice -o $res/$top.ext.spice
puts "EXTRACT_DONE"
quit -noprompt
