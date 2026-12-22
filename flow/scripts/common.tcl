# common.tcl - helpers shared by every OpenROAD stage script.
# All knobs arrive as environment variables written by flow/run_flow.py.

proc env_or {name default} {
    if {[info exists ::env($name)]} { return $::env($name) }
    return $default
}

set ::RUN    $::env(RUN_DIR)
set ::TOP    $::env(DESIGN_NAME)
set ::RES    $::RUN/results
set ::RPT    $::RUN/reports

# ---------------------------------------------------------------- metrics
# Each stage writes reports/<stage>.metrics.json; the AI agent reads it.
set ::METRICS [dict create]
proc metric {key value} { dict set ::METRICS $key $value }
proc write_metrics {stage} {
    set fh [open $::RPT/$stage.metrics.json w]
    set items {}
    dict for {k v} $::METRICS {
        if {[string is double -strict $v]} {
            lappend items "  \"$k\": $v"
        } else {
            lappend items "  \"$k\": \"[string map {\" '} $v]\""
        }
    }
    puts $fh "\{\n[join $items ",\n"]\n\}"
    close $fh
}

# ---------------------------------------------------------------- loading
proc read_libs {} {
    read_lef $::env(TECH_LEF)
    foreach lef $::env(CELL_LEFS) { read_lef $lef }
    read_liberty $::env(LIB_TYPICAL)
}

proc load_stage {db} {
    read_libs
    read_db $::RES/$db
    read_sdc $::env(SDC_FILE)
    set_wire_rc_layers
}

proc set_wire_rc_layers {} {
    # per-layer RC from the PDK's OpenROAD setup (values from OpenLane sky130)
    set_layer_rc -layer li1  -resistance 7.176e-02 -capacitance 1.499e-04
    set_layer_rc -layer met1 -resistance 8.929e-04 -capacitance 1.72375e-04
    set_layer_rc -layer met2 -resistance 8.929e-04 -capacitance 1.36233e-04
    set_layer_rc -layer met3 -resistance 1.567e-04 -capacitance 1.6578e-04
    set_layer_rc -layer met4 -resistance 1.567e-04 -capacitance 1.3889e-04
    set_layer_rc -layer met5 -resistance 1.781e-05 -capacitance 1.62113e-04
    set_layer_rc -via mcon -resistance 9.249146e-3
    set_layer_rc -via via  -resistance 4.5e-3
    set_layer_rc -via via2 -resistance 3.368786e-3
    set_layer_rc -via via3 -resistance 0.376635e-3
    set_layer_rc -via via4 -resistance 0.00580e-3
    set_wire_rc -signal -layer met2
    set_wire_rc -clock  -layer met5
}

# ---------------------------------------------------------------- timing
proc timing_metrics {prefix} {
    set wns [sta::worst_slack -max]
    set tns [sta::total_negative_slack -max]
    set hws [sta::worst_slack -min]
    set htns [sta::total_negative_slack -min]
    metric ${prefix}setup_wns_ns [format %.4f [expr {$wns > 0 ? 0 : $wns}]]
    metric ${prefix}setup_ws_ns  [format %.4f $wns]
    metric ${prefix}setup_tns_ns [format %.4f $tns]
    metric ${prefix}hold_ws_ns   [format %.4f $hws]
    metric ${prefix}hold_tns_ns  [format %.4f $htns]
    metric ${prefix}max_slew_violations [sta::max_slew_violation_count]
    metric ${prefix}max_cap_violations  [sta::max_capacitance_violation_count]
    metric ${prefix}max_fanout_violations [sta::max_fanout_violation_count]
    # achievable clock: period minus worst setup slack
    metric ${prefix}fmax_mhz [format %.2f [expr {1000.0 / ($::env(CLOCK_PERIOD) - $wns)}]]
}

proc timing_reports {tag} {
    report_checks -path_delay max -group_count 3 -fields {slew cap input_pins fanout} \
        -format full_clock_expanded > $::RPT/$tag.setup.rpt
    report_checks -path_delay min -group_count 3 -format full_clock_expanded \
        > $::RPT/$tag.hold.rpt
    report_check_types -max_slew -max_capacitance -max_fanout -violators \
        > $::RPT/$tag.drv.rpt
}

proc design_metrics {prefix} {
    set block [ord::get_db_block]
    set n 0; set area 0.0
    foreach inst [$block getInsts] {
        set m [$inst getMaster]
        if {[$m isFiller]} continue
        incr n
        set area [expr {$area + [ord::dbu_to_microns [$m getWidth]] * [ord::dbu_to_microns [$m getHeight]]}]
    }
    set core [$block getCoreArea]
    set core_area [expr {[ord::dbu_to_microns [$core dx]] * [ord::dbu_to_microns [$core dy]]}]
    set die [$block getDieArea]
    metric ${prefix}instances $n
    metric ${prefix}cell_area_um2 [format %.1f $area]
    metric ${prefix}utilization_pct [format %.2f [expr {100.0 * $area / $core_area}]]
    metric ${prefix}die_w_um [format %.2f [ord::dbu_to_microns [$die dx]]]
    metric ${prefix}die_h_um [format %.2f [ord::dbu_to_microns [$die dy]]]
}
