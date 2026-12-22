# synth.tcl - Yosys logic synthesis to sky130_fd_sc_hd (run: yosys -c synth.tcl)
# Inputs from the environment (set by flow/run_flow.py):
#   DESIGN_NAME VERILOG_FILES LIB_SYNTH DONT_USE_CELLS CLOCK_PERIOD
#   SYNTH_STRATEGY (AREA|DELAY) RUN_DIR
# Latch / cell counts are parsed by the agent from reports/synth_stat.rpt.
yosys -import

set top     $::env(DESIGN_NAME)
set lib     $::env(LIB_SYNTH)
set run     $::env(RUN_DIR)
set period_ps [expr {int($::env(CLOCK_PERIOD) * 1000)}]

# standard cells as black boxes with known pin directions (needed by `check`)
read_liberty -lib -ignore_miss_dir -setattr blackbox $lib
foreach f $::env(VERILOG_FILES) { read_verilog -sv $f }
hierarchy -check -top $top

# generic synthesis; keep the FSM extraction and memory->DFF mapping
synth -top $top -flatten
opt -purge

# flip-flops: skip the cells OpenLane marks as do-not-use
set dont_use_args {}
foreach c $::env(DONT_USE_CELLS) { lappend dont_use_args -dont_use $c }
dfflibmap -liberty $lib {*}$dont_use_args
opt

# combinational mapping. DELAY targets the clock period, AREA minimises area
set abc_args [list -liberty $lib {*}$dont_use_args]
if {$::env(SYNTH_STRATEGY) eq "DELAY"} {
    # ABC sees gate delay only (no wires, no clock-to-q, no setup), so asking it
    # for the full period is a no-op: target ~60% and leave the rest for physics
    lappend abc_args -D [expr {int($period_ps * 0.6)}]
}
abc {*}$abc_args

# tie cells, buffer the ports, clean up names
hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
setundef -zero
splitnets
insbuf -buf sky130_fd_sc_hd__buf_2 A X
opt_clean -purge

check -assert
tee -o $run/reports/synth_stat.rpt stat -liberty $lib
write_verilog -noattr -noexpr -nohex -nodec $run/results/$top.synth.v

