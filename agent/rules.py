"""rules.py - deterministic expert rules (the agent's fallback 'brain').

Each rule mirrors what a physical-design engineer does first for that symptom,
and escalates when an earlier fix has already been tried. Used when no LLM is
configured, or when the LLM's answer fails validation.
"""
from __future__ import annotations

import math


def _round_up(x, step=0.5):
    return math.ceil(x / step) * step


def diagnose(issue, cfg: dict, metrics: dict, history: list) -> dict:
    """Return {"diagnosis", "changes", "expected_effect"}; empty changes = give up."""
    k = issue.kind
    tried = [h["changes"] for h in history]

    def was_tried(key, val=None):
        return any(key in t and (val is None or t[key] == val) for t in tried)

    if k == "setup":
        ws = issue.value or 0.0
        if not cfg.get("REPAIR_TIMING"):
            return dict(diagnosis=f"Setup fails by {-ws:.2f} ns and post-CTS timing repair is off.",
                        changes={"REPAIR_TIMING": 1},
                        expected_effect="Resizer upsizes/buffers critical paths after CTS.")
        if cfg.get("SYNTH_STRATEGY") != "DELAY" and -ws < 0.15 * cfg["CLOCK_PERIOD"]:
            return dict(diagnosis="Repair is on but the path is still slow; logic was mapped for area.",
                        changes={"SYNTH_STRATEGY": "DELAY"},
                        expected_effect="ABC maps for the clock period, shortening logic depth.")
        if not cfg.get("TIMING_DRIVEN_PLACEMENT") and -ws < 0.1 * cfg["CLOCK_PERIOD"]:
            return dict(diagnosis="Remaining slack loss is likely wire delay on critical nets.",
                        changes={"TIMING_DRIVEN_PLACEMENT": 1},
                        expected_effect="Placer pulls critical-path cells closer together.")
        new = _round_up((cfg["CLOCK_PERIOD"] - ws) * 1.05)
        return dict(diagnosis=f"Logic depth limits fmax: optimisation tried, still {-ws:.2f} ns short.",
                    changes={"CLOCK_PERIOD": new},
                    expected_effect=f"Relax the clock to {new} ns (~{1000/new:.0f} MHz) with 5% margin.")

    if k == "hold":
        return dict(diagnosis="Hold violations: data arrives too soon after the clock edge.",
                    changes={"REPAIR_TIMING": 1,
                             "HOLD_MARGIN": round(min(cfg.get("HOLD_MARGIN", 0) + 0.1, 0.5), 2)},
                    expected_effect="Resizer inserts delay buffers on short paths.")

    if k == "drv":
        if cfg.get("DRV_MARGIN", 20) < 40 and issue.stage == "signoff":
            return dict(diagnosis="Slew/cap limits are exceeded only with extracted wire RC: the resizer "
                                  "sized drivers against placement estimates, before routing detours "
                                  "and antenna diodes added load.",
                        changes={"DRV_MARGIN": min(60, cfg.get("DRV_MARGIN", 20) + 20)},
                        expected_effect="Resizer fixes nets to a tighter internal limit, leaving headroom.")
        return dict(diagnosis="Max slew/capacitance/fanout violations: nets drive too much load.",
                    changes={"MAX_FANOUT": max(4, int(cfg.get("MAX_FANOUT", 16) * 0.6))},
                    expected_effect="More buffering of high-fanout nets.")

    if k == "congestion":
        usage = metrics.get("route", {}).get("grt_usage_pct") or 100
        util = cfg["CORE_UTIL"]
        dens = cfg["PLACE_DENSITY"]
        # placed utilisation is what actually reaches the router (resizer adds area)
        placed = (metrics.get("cts", {}).get("cts_utilization_pct") or util) / 100.0
        last = history[-1] if history else {}
        worse = last.get("issue", {}).get("kind") == "congestion" and \
            isinstance(last.get("after"), (int, float)) and last["after"] > (last["issue"]["value"] or 0)
        # Global placement packs cells to PLACE_DENSITY *locally*. When the core is much
        # emptier than that target, cells clump into a dense island and a bigger die
        # only adds empty space around it. Spread them to match the real utilisation.
        if dens > placed + 0.15 or (worse and "CORE_UTIL" in last.get("changes", {})):
            new = round(min(dens - 0.05, max(placed + 0.10, 0.30)), 2)
            ch = {"PLACE_DENSITY": new}
            if not cfg.get("ROUTABILITY_DRIVEN_PLACEMENT"):
                ch["ROUTABILITY_DRIVEN_PLACEMENT"] = 1
            return dict(diagnosis=f"Cells are clustered: placement density target {dens} on a core that "
                                  f"is only {placed:.0%} full packs them into a hotspot"
                                  + (" (the last die enlargement made congestion worse)" if worse else "")
                                  + ".",
                        changes=ch,
                        expected_effect=f"Density {new} spreads cells over the whole core, so wires "
                                        f"share the full routing capacity.")
        target = int(max(20, min(util - 5, util * min(0.8 / (usage / 100.0), 0.9))))
        ch = {"CORE_UTIL": target, "PLACE_DENSITY": round(max(0.3, min(dens, target / 100 + 0.25)), 2)}
        if was_tried("CORE_UTIL") and not cfg.get("ROUTABILITY_DRIVEN_PLACEMENT"):
            ch["ROUTABILITY_DRIVEN_PLACEMENT"] = 1
        return dict(diagnosis=f"Routing demand is {usage}% of capacity with cells evenly spread at "
                              f"{placed:.0%} placed utilisation: the die itself is too small for this "
                              f"wiring-heavy design (31x32 register file, two 32:1 read muxes).",
                    changes=ch,
                    expected_effect=f"Bigger die at {target}% utilisation spreads wires below capacity.")

    if k == "placement":
        return dict(diagnosis="Legaliser ran out of free sites: the core is too full for the requested "
                              "padding after the resizer upsized cells.",
                    changes={"CORE_UTIL": max(20, cfg["CORE_UTIL"] - 5),
                             "PLACE_DENSITY": round(max(0.3, cfg["PLACE_DENSITY"] - 0.05), 2)},
                    expected_effect="More free sites for legalisation.")

    if k == "route_drc":
        brk = metrics.get("route", {}).get("route_drc_breakdown", "")
        met1_heavy = "on met1" in brk.split(";")[0] if brk else True
        if met1_heavy and cfg.get("GRT_MET1_ADJUSTMENT", 0) < 0.6:
            return dict(diagnosis=f"Detailed-route violations are mostly met1 shorts/spacing ({brk}). "
                                  "met1 carries the cell rails and every pin access, but global routing "
                                  "also loaded it like any other layer.",
                        changes={"GRT_MET1_ADJUSTMENT": 0.6, "DPL_PAD": max(1, cfg.get("DPL_PAD", 0))},
                        expected_effect="Global routes move to met2-met4 and one-site gaps between cells "
                                        "free pin access; met1 shorts should fall sharply.")
        if not cfg.get("DPL_PAD"):
            return dict(diagnosis=f"Remaining detailed-route DRCs ({brk}) look like pin access between "
                                  "abutting cells.",
                        changes={"DPL_PAD": 1},
                        expected_effect="One-site gaps between cells give the router access to pins.")
        return dict(diagnosis=f"DRCs persist ({brk}) after layer and padding fixes; lower density.",
                    changes={"CORE_UTIL": max(20, cfg["CORE_UTIL"] - 5),
                             "PLACE_DENSITY": round(max(0.3, cfg["PLACE_DENSITY"] - 0.05), 2)},
                    expected_effect="More whitespace for the router.")

    if k == "drc":
        # A clean router plus a few Magic errors means slivers or notches the router's
        # rule deck does not model. Changing the floorplan to chase them costs a full
        # re-route and is a guess, so hand the exact locations to a human instead.
        return dict(diagnosis=f"{issue.detail}. Router DRC was clean, so these are local slivers or "
                              "notches; see reports/magic_drc.rpt for coordinates and fix them by hand "
                              "(or re-route with a different seed).",
                    changes={}, expected_effect="")

    # latch, lvs, tool_error: not fixable by turning flow knobs
    return dict(diagnosis=f"'{k}' at {issue.stage} needs a human: {issue.detail}",
                changes={}, expected_effect="")
