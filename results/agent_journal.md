# Agent journal

Brain: Claude (claude-sonnet-5-5)
Start config: {"DESIGN_NAME": "rv32i_core", "VERILOG_FILES": ["rtl/rv32i_core.v"], "CLOCK_PERIOD": 10.0, "SYNTH_STRATEGY": "AREA", "CORE_UTIL": 55, "ASPECT_RATIO": 1.0, "CORE_MARGIN": 12, "PDN_PITCH": 50, "PLACE_DENSITY": 0.7, "CELL_PAD": 0, "DPL_PAD": 0, "TIMING_DRIVEN_PLACEMENT": 0, "ROUTABILITY_DRIVEN_PLACEMENT": 0, "MAX_FANOUT": 16, "CTS_CLUSTER_SIZE": 25, "CTS_CLUSTER_DIAMETER": 50, "REPAIR_TIMING": 0, "SETUP_MARGIN": 0.0, "HOLD_MARGIN": 0.05, "GRT_ADJUSTMENT": 0.3, "DRT_ITERATIONS": 64, "ANTENNA_REPAIR": 1, "GRT_MET1_ADJUSTMENT": 0.3, "DRV_MARGIN": 20, "DRT_STALL_MINUTES": 90}

## Stage 0: RTL generation from spec/rv32i_core_spec.md
  RTL generation: brain = claude, spec = spec/rv32i_core_spec.md
  attempt 1: PASS all gates (234 lines) -> runs/full_ai/rtl_gen/rv32i_core.v
  the flow now uses the generated RTL: /home/admin_123/riscv-asic-agent/runs/full_ai/rtl_gen/rv32i_core.v

  note [place] setup: setup slack -0.875 ns, TNS -98.2131 ns (fmax ~91.95 MHz) (not blocking)

## Fix 1: cts failed check 'setup'
  observed: setup slack -1.035 ns, TNS -138.712 ns (fmax ~90.62 MHz)
  diagnosis (claude): The design misses setup at a 10 ns target (WNS -1.035 ns, about 11 ns critical path). It was synthesized with the AREA strategy, and timing-driven placement and post-CTS repair are both off. The violation was already -0.875 ns at placement, and CTS skew and clock-tree insertion delay added about 0.16 ns. This is a real logic-depth/timing-effort problem, not a CTS structure problem.
  action: {'REPAIR_TIMING': 1, 'TIMING_DRIVEN_PLACEMENT': 1, 'SYNTH_STRATEGY': 'DELAY', 'SETUP_MARGIN': 0.1} -> restart from synth
  expected: DELAY mapping and timing-driven placement should cut the critical path by roughly 0.5-1 ns. Post-CTS resizer repair (upsizing and buffering) should recover most of the remaining violation. WNS should reach >= 0 at 10 ns, and TNS should drop from -138 ns to near 0. Area will grow a few percent. Clock period stays at 10 ns, so performance is kept. If it still fails, the next step would be raising CLOCK_PERIOD to about 11.5 ns.
  note [place] setup: setup slack -1.169 ns, TNS -185.2145 ns (fmax ~89.53 MHz) (not blocking)
  outcome of fix 1: -1.0351 -> -0.4073

## Fix 2: cts failed check 'setup'
  observed: setup slack -0.407 ns, TNS -24.6077 ns (fmax ~96.09 MHz)
  diagnosis (claude): The critical path is about 10.4 ns against a 10 ns target. Post-CTS repair already ran with REPAIR_TIMING=1 and DELAY synthesis, and it still reports 'Unable to repair all setup violations'. The previous fix cut WNS from -1.03 to -0.41 ns, so the remaining gap is real logic depth. Utilization also grew from 57% to 76% as the resizer upsized cells, which leaves little placement slack. Raising the clock period is the only knob that reliably closes a gap this size.
  action: {'CLOCK_PERIOD': 11.0} -> restart from synth
  expected: A 1 ns longer period should turn WNS from -0.41 ns into roughly +0.5 ns and bring TNS to 0. That is enough to absorb the 0.1 ns setup margin and the post-route degradation (CTS was already about 0.16 ns worse than placement). The relaxed target also lets synthesis and the resizer use smaller cells, so area and utilization should drop slightly. The result is fmax of about 91 MHz at the new target, with the design closing at around 96 MHz or better.
  outcome of fix 2: fixed

## Fix 3: route failed check 'congestion'
  observed: global router gave up (GRT-0119): 3264 congested regions in grt_congestion.rpt
  diagnosis (claude): Placement utilization is 74-75% after the resizer upsized cells, up from 57% at floorplan. Placement density is 0.7, routability-driven placement is off, and there is no cell padding. Combined with a dense 50 um PDN pitch, this leaves too little routing capacity: met1 is derated by 51% and met4 by 48%. Global routing therefore overflows with 3264 congested regions.
  action: {'CORE_UTIL': 42, 'PLACE_DENSITY': 0.55, 'ROUTABILITY_DRIVEN_PLACEMENT': 1, 'CELL_PAD': 1, 'PDN_PITCH': 90.0} -> restart from floorplan
  expected: Lowering CORE_UTIL from 55 to 42 gives a die about 15% wider per side, which brings post-CTS utilization down from about 75% to roughly 55-58%. Lower placement density, routability-driven inflation and 1 site of padding spread the cells in hot spots. A wider PDN pitch frees met4 tracks, which should recover most of the 48% met4 loss. Together these should reduce congested regions by an order of magnitude, ideally to zero overflow so global routing completes. The clock period and synthesis strategy are unchanged, so timing should stay close to its current 0.1 ns slack, with only a small wire-RC penalty from the larger die. GRT_ADJUSTMENT stays at 0.3 to avoid reserving more capacity while overflow is the problem.

## Fix 4: place failed check 'tool_error'
  observed: place exited with code 1
  diagnosis (claude): Global placement aborted with GPL-0302 because the target density of 0.55 is below the actual core utilization of 58.95%. After synthesis and floorplan the std-cell area is about 104,000 um2 (including tap/fixed cells), which is larger than the 42% CORE_UTIL assumed at floorplan. The previous congestion fix lowered PLACE_DENSITY to 0.55 without accounting for this, so cells cannot fit at that density.
  action: {'PLACE_DENSITY': 0.62, 'CORE_UTIL': 38} -> restart from floorplan
  expected: A target density of 0.62 is above the 0.59 minimum GPL suggests, so global placement should complete. Dropping CORE_UTIL to 38 enlarges the die by about 10-15% (to roughly 470 um per side), which lowers real utilization to about 53-55% and leaves headroom under the density target. Cells spread more, which also reduces the 3264 congested regions seen at route. The larger die adds only a little wirelength, so timing stays near the 0.1 ns positive slack at an 11 ns clock.
  outcome of fix 4: fixed
  note [route] antenna: 5 antenna violations (not blocking)

## Fix 5: signoff failed check 'setup'
  observed: setup slack -0.222 ns, TNS -6.8232 ns (fmax ~89.11 MHz)
  diagnosis (claude): Signoff STA uses extracted post-route parasitics, which add about 0.6 ns of wire delay over the CTS estimate (CTS slack +0.31 ns, signoff -0.22 ns). The 11 ns period leaves no margin for this. The design already uses DELAY synthesis, timing-driven placement and post-CTS repair, and the CTS-stage repair was satisfied with real parasitics unavailable. The remaining knobs that help are a slightly longer period or a larger setup margin.
  action: {'CLOCK_PERIOD': 11.5} -> restart from synth
  expected: Gives about 0.5 ns more budget, which turns the -0.22 ns signoff WNS into roughly +0.25 ns of slack and clears the -6.8 ns TNS. Fmax stays near 89 MHz or better, and the 87 MHz target is met with margin. Area and routing should change little, since the earlier congestion fix settings are kept.
  note [route] antenna: 6 antenna violations (not blocking)
  outcome of fix 5: fixed

## Fix 6: gds_drc failed check 'drc'
  observed: Magic sign-off DRC errors: 5
  diagnosis (claude): Magic sign-off DRC reports 5 errors, but the router finished clean (0 DRC violations, violation trend ended at 0). 245 min-area violations were already patched by the ECO step and 1 was left unpatched. The remaining errors are most likely min-area or spacing slivers on met1 or via-adjacent shapes, plus antenna-diode and pin-access artifacts. Antenna repair left 6 antenna violations at route. These are fine-geometry issues that Magic sees and TritonRoute does not. The log tail shows only extraction output, with no knob-addressable cause. The DRC error list itself is not available.
  action: {'GRT_MET1_ADJUSTMENT': 0.5, 'DPL_PAD': 1, 'DRV_MARGIN': 30} -> restart from place
  expected: Moving more wiring off met1 (adjustment 0.3 to 0.5) and adding one site of detailed-placement padding for pin access should reduce the small met1 min-area and spacing slivers around pins and diodes. Magic DRC errors should drop from 5 toward 0, and the unpatched min-area count from 1 toward 0. The higher DRV margin leaves room for the antenna diodes, which may also cut the 6 antenna violations. Timing should be unaffected: setup slack has about 0.48 ns of headroom at signoff, and the small utilization increase is minor. The clock period stays at 11.5 ns.
  note [route] antenna: 21 antenna violations (not blocking)

## Fix 7: signoff failed check 'setup'
  observed: setup slack -2.070 ns, TNS -5.7391 ns (fmax ~73.69 MHz)
  diagnosis (claude): The CTS-stage slack was +0.89 ns, but signoff with extracted parasitics shows -2.07 ns. TNS is only -5.7 ns, so just a few endpoints fail. Signoff also has 56 max-slew and 8 max-cap violations, so the few failing paths probably run through long or high-fanout nets whose weak drivers were sized without wire RC. This looks like a DRV-margin problem, not a clock-period problem.
  action: {'DRV_MARGIN': 50, 'MAX_FANOUT': 10} -> restart from place
  expected: The resizer will buffer and upsize with more headroom, leaving room for post-route wire RC. This should remove most of the 56 slew and 8 cap violations and recover most of the 3 ns gap on the few failing paths, bringing signoff WNS to roughly 0 ns or better at the 11.5 ns period. The cost is a small area increase of about 1-2%, and the clock period stays unchanged.

## Fix 8: route failed check 'congestion'
  observed: global router gave up (GRT-0119): 968 congested regions in grt_congestion.rpt
  diagnosis (claude): Global routing runs out of capacity because the router reserves too much of it. Met1 is derated 63.9% (GRT_MET1_ADJUSTMENT=0.5 plus rails and blockages), met4 46.5%, and the per-layer GRT_ADJUSTMENT of 0.3 takes more off met2 and met3. Utilization is only 54%, so the placement is not the problem; the 968 overflow regions come from the self-imposed derating. The met1 setting dates from the earlier DRC fix.
  action: {'GRT_ADJUSTMENT': 0.15, 'GRT_MET1_ADJUSTMENT': 0.4} -> restart from route
  expected: Met1 reduction should fall from about 64% to about 57%, and met2-met4 should regain roughly 15% of their capacity. That should bring the 968 congested regions down to zero so global routing completes. Only route-stage knobs change, so placement and timing stay as they are. A modest met1 reservation is kept to limit the Magic DRC and short risk. If congestion persists, the next step would be lowering PLACE_DENSITY or CORE_UTIL slightly.
  outcome of fix 8: fixed

## Fix 9: route failed check 'route_drc'
  observed: detailed routing stopped (time budget 90 min used, 127 violations left); breakdown: Short on met1: 94; Metal Spacing on met1: 26; Short on met2: 6; Metal Spacing on met2: 1
  ! Claude unavailable (Expecting ',' delimiter: line 1 column 547 (char 546)); using rules
  diagnosis (rules): Detailed-route violations are mostly met1 shorts/spacing (Short on met1: 94; Metal Spacing on met1: 26; Short on met2: 6; Metal Spacing on met2: 1). met1 carries the cell rails and every pin access, but global routing also loaded it like any other layer.
  action: {'GRT_MET1_ADJUSTMENT': 0.6} -> restart from route
  expected: Global routes move to met2-met4 and one-site gaps between cells free pin access; met1 shorts should fall sharply.
  outcome of fix 9: fixed

## Fix 10: route failed check 'congestion'
  observed: global router gave up (GRT-0119): 637 congested regions in grt_congestion.rpt
  ! Claude unavailable (no JSON in reply: {
  "diagnosis": "Global routing overflows (637 regions) because met1 capacity is cut 73.65% (GRT_MET1_ADJUSTMENT=0.6 plus rails and blockages), while met2-met4 are only 21-33% derated. Met1 was lower); using rules
  diagnosis (rules): Routing demand is 100% of capacity with cells evenly spread at 54% placed utilisation: the die itself is too small for this wiring-heavy design (31x32 register file, two 32:1 read muxes).
  action: {'CORE_UTIL': 30, 'PLACE_DENSITY': 0.55} -> restart from floorplan
  expected: Bigger die at 30% utilisation spreads wires below capacity.
  note [route] antenna: 4 antenna violations (not blocking)
  outcome of fix 10: fixed

## Fix 11: signoff failed check 'setup'
  observed: setup slack -0.376 ns, TNS -5.7249 ns (fmax ~84.21 MHz)
  diagnosis (claude): Signoff STA with extracted parasitics misses setup by 0.376 ns (TNS -5.7 ns, so only a few endpoints fail). CTS-stage slack was +0.445 ns, so post-route wire RC costs about 0.8 ns. The enlarged die (CORE_UTIL 30) lengthens wires, and the 11.5 ns period leaves too little margin. DELAY synthesis, timing-driven placement and post-CTS repair are already on, so only the period or repair margin remains.
  action: {'CLOCK_PERIOD': 12.5} -> restart from synth
  expected: A 1 ns longer period should cover the 0.376 ns signoff deficit with about 0.5-0.6 ns to spare, giving signoff WNS >= 0 and TNS 0 (fmax target ~80 MHz). I'm changing only the clock period, because the SETUP_MARGIN, DRV_MARGIN and GRT settings were tuned for other failures and changing them risks reopening route or DRC problems. A restart from synth will change the netlist, so the 4 antenna violations and 5 Magic DRC errors may shift.
  note [route] antenna: 5 antenna violations (not blocking)
  outcome of fix 11: fixed

## Fix 12: gds_drc failed check 'drc'
  observed: Magic sign-off DRC errors: 1
  diagnosis (claude): Magic reports 1 sign-off DRC error while TritonRoute finished clean (violation trend ends at 0). All 238 min-area shapes were patched by the ECO step and none are left unpatched. The 5 antenna violations at route are not what Magic counts as DRC. The log tail shows only extraction output and the error list is not available, so the cause cannot be confirmed. The likeliest source is a single pin-access or spacing sliver next to a tightly packed cell.
  action: {'DPL_PAD': 2} -> restart from place
  expected: Extra detailed-placement padding (1 to 2 sites) gives pin access more room and should remove the single Magic spacing sliver, taking the error count from 1 to 0. Cost is a small utilization increase, about 0.5% or less. Timing should hold, since sign-off setup slack is +0.68 ns at 12.5 ns, and routing capacity has headroom (met1 usage 55%, 0 overflow). This is a low-confidence perturbation rather than a targeted fix; if a rerun still shows an error, the knobs are exhausted and the remaining error has to be looked at in the Magic error list directly.
  note [route] antenna: 7 antenna violations (not blocking)
  outcome of fix 12: 1 -> 5

## Fix 13: gds_drc failed check 'drc'
  observed: Magic sign-off DRC errors: 5
  diagnosis (claude): Magic finds 5 fine-geometry errors, probably a min-area or spacing sliver near tightly packed cells, while TritonRoute finished clean (violation trend ends at 0). The last change, DPL_PAD 1 -> 2, made things worse (1 -> 5 errors). More detailed-placement padding is not helping here, and the same run still has 1 unpatched min-area shape. The Magic error list is not available, so the cause cannot be confirmed.
  stop: {'DPL_PAD': 1} returns to a config already tried (oscillation)

## Result: STOPPED after 12 fixes, 261.4 min
Config changes: {"VERILOG_FILES": [["rtl/rv32i_core.v"], ["/home/admin_123/riscv-asic-agent/runs/full_ai/rtl_gen/rv32i_core.v"]], "CLOCK_PERIOD": [10.0, 12.5], "SYNTH_STRATEGY": ["AREA", "DELAY"], "CORE_UTIL": [55, 30], "PDN_PITCH": [50, 90.0], "PLACE_DENSITY": [0.7, 0.55], "CELL_PAD": [0, 1], "DPL_PAD": [0, 1], "TIMING_DRIVEN_PLACEMENT": [0, 1], "ROUTABILITY_DRIVEN_PLACEMENT": [0, 1], "MAX_FANOUT": [16, 10], "REPAIR_TIMING": [0, 1], "SETUP_MARGIN": [0.0, 0.1], "GRT_ADJUSTMENT": [0.3, 0.15], "GRT_MET1_ADJUSTMENT": [0.3, 0.6], "DRV_MARGIN": [20, 50]}
