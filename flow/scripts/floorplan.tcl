# floorplan.tcl - die/core size, rows, tracks, IO pins, tap cells, power grid
source $::env(SCRIPTS_DIR)/common.tcl

read_libs
read_verilog $::RES/$::TOP.synth.v
link_design $::TOP
read_sdc $::env(SDC_FILE)
set_wire_rc_layers

# Core sized from the target utilisation (CORE_UTIL, %) and aspect ratio
initialize_floorplan -utilization $::env(CORE_UTIL) \
    -aspect_ratio $::env(ASPECT_RATIO) \
    -core_space $::env(CORE_MARGIN) \
    -site $::env(PLACE_SITE)

# routing tracks from the PDK's tracks.info
set trk [dict create]
set fh [open $::env(TRACKS_INFO) r]
while {[gets $fh line] >= 0} {
    if {[llength $line] != 4} continue
    lassign $line layer dir offset pitch
    dict set trk $layer $dir [list $offset $pitch]
}
close $fh
dict for {layer d} $trk {
    lassign [dict get $d X] xo xp
    lassign [dict get $d Y] yo yp
    make_tracks $layer -x_offset $xo -x_pitch $xp -y_offset $yo -y_pitch $yp
}

# IO pins on met2 (vertical) / met3 (horizontal), spread around the die
place_pins -hor_layers met3 -ver_layers met2 -random

# well taps + end caps (latch-up rules)
tapcell -distance 13 \
    -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1 \
    -endcap_master sky130_fd_sc_hd__decap_3

# power distribution network: met1 rails, met4/met5 straps, core ring
add_global_connection -net VPWR -pin_pattern {^VPWR$} -power
add_global_connection -net VPWR -pin_pattern {^VPB$}
add_global_connection -net VGND -pin_pattern {^VGND$} -ground
add_global_connection -net VGND -pin_pattern {^VNB$}
global_connect
set_voltage_domain -name CORE -power VPWR -ground VGND
# -pins: the met4/met5 grid becomes top-level VPWR/VGND pins, so LVS and the
# layout extractor see named power nets
define_pdn_grid -name core -voltage_domains CORE -pins {met4 met5}
add_pdn_ring -grid core -layers {met4 met5} -widths 1.6 -spacings 1.7 -core_offsets 4
add_pdn_stripe -grid core -layer met1 -width 0.48 -followpins
# -extend_to_core_ring: without it the straps stop at the core edge and the
# ring floats (LVS sees it as a separate VPWR_uq0 / VGND_uq0 port)
add_pdn_stripe -grid core -layer met4 -width 1.6 -pitch $::env(PDN_PITCH) -offset 13.6 -extend_to_core_ring
add_pdn_stripe -grid core -layer met5 -width 1.6 -pitch $::env(PDN_PITCH) -offset 13.6 -extend_to_core_ring
add_pdn_connect -grid core -layers {met1 met4}
add_pdn_connect -grid core -layers {met4 met5}
pdngen

design_metrics fp_
write_metrics floorplan
write_db $::RES/floorplan.odb
