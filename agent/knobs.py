"""knobs.py - every flow setting the agent may change, with safe ranges.

This table is the agent's guardrail: an LLM or rule may only propose changes
to knobs listed here, inside these ranges. `stage` is the earliest stage that
reads the knob, so a change restarts the flow from there.
"""
KNOBS = {
    "CLOCK_PERIOD": dict(type=float, min=5.0, max=40.0, stage="synth",
                         doc="Target clock period in ns. Larger = easier timing, slower chip."),
    "SYNTH_STRATEGY": dict(type=str, choices=["AREA", "DELAY"], stage="synth",
                           doc="ABC mapping goal. DELAY maps for the clock period (bigger, faster)."),
    "CORE_UTIL": dict(type=int, min=20, max=70, stage="floorplan",
                      doc="Cell area / core area at floorplan, %. Lower = bigger die, easier routing."),
    "ASPECT_RATIO": dict(type=float, min=0.5, max=2.0, stage="floorplan",
                         doc="Core height / width."),
    "PDN_PITCH": dict(type=float, min=30, max=150, stage="floorplan",
                      doc="Power-strap pitch on met4/met5 in um. Smaller = stronger grid, less routing room."),
    "PLACE_DENSITY": dict(type=float, min=0.30, max=0.95, stage="place",
                          doc="Global-placement target density. Lower spreads cells (less congestion)."),
    "CELL_PAD": dict(type=int, min=0, max=4, stage="place",
                     doc="Global-placement padding per cell side, in sites."),
    "DPL_PAD": dict(type=int, min=0, max=2, stage="place",
                    doc="Detailed-placement padding per cell side, in sites (pin access)."),
    "TIMING_DRIVEN_PLACEMENT": dict(type=int, min=0, max=1, stage="place",
                                    doc="Weight critical nets during global placement."),
    "ROUTABILITY_DRIVEN_PLACEMENT": dict(type=int, min=0, max=1, stage="place",
                                         doc="Inflate cells in congested regions during placement."),
    "MAX_FANOUT": dict(type=int, min=4, max=32, stage="place",
                       doc="Resizer max fanout before buffering."),
    "DRV_MARGIN": dict(type=int, min=0, max=60, stage="place",
                       doc="Resizer slew/cap margin, % of the library limit. Higher leaves room for "
                           "real wire RC and antenna diodes added later."),
    "CTS_CLUSTER_SIZE": dict(type=int, min=10, max=40, stage="cts", doc="Sinks per CTS cluster."),
    "CTS_CLUSTER_DIAMETER": dict(type=int, min=20, max=100, stage="cts", doc="CTS cluster diameter, um."),
    "REPAIR_TIMING": dict(type=int, min=0, max=1, stage="cts",
                          doc="Run resizer setup/hold repair after CTS (upsizing, buffering)."),
    "SETUP_MARGIN": dict(type=float, min=0.0, max=1.0, stage="cts", doc="Extra setup slack target, ns."),
    "HOLD_MARGIN": dict(type=float, min=0.0, max=0.5, stage="cts", doc="Extra hold slack target, ns."),
    "GRT_ADJUSTMENT": dict(type=float, min=0.0, max=0.6, stage="route",
                           doc="Fraction of routing capacity reserved per layer. Higher = global "
                               "router spreads wires more, but may overflow sooner."),
    "GRT_MET1_ADJUSTMENT": dict(type=float, min=0.0, max=0.8, stage="route",
                                doc="Routing capacity reserved on met1 only. met1 also holds cell rails and "
                                    "pin access, so raising this moves wires to met2+ and cuts met1 shorts."),
    "DRT_STALL_MINUTES": dict(type=int, min=20, max=240, stage="route",
                              doc="Wall-clock budget for detailed routing before it is stopped."),
    "ANTENNA_REPAIR": dict(type=int, min=0, max=1, stage="route", doc="Insert antenna diodes."),
    "DRT_ITERATIONS": dict(type=int, min=8, max=64, stage="route", doc="Max detailed-route iterations."),
}

STAGES = ["synth", "floorplan", "place", "cts", "route", "signoff", "gds_drc", "lvs"]


def validate(changes: dict, cfg: dict) -> tuple[dict, list[str]]:
    """Clamp/clean a proposed change set. Returns (clean_changes, warnings)."""
    clean, warn = {}, []
    for k, v in (changes or {}).items():
        if k not in KNOBS:
            warn.append(f"rejected unknown knob {k}")
            continue
        spec = KNOBS[k]
        try:
            v = spec["type"](v)
        except (TypeError, ValueError):
            warn.append(f"rejected {k}={v!r}: wrong type")
            continue
        if "choices" in spec and v not in spec["choices"]:
            warn.append(f"rejected {k}={v!r}: not in {spec['choices']}")
            continue
        if "min" in spec and not spec["min"] <= v <= spec["max"]:
            nv = min(max(v, spec["min"]), spec["max"])
            warn.append(f"clamped {k} {v} -> {nv}")
            v = spec["type"](nv)
        if cfg.get(k) == v:
            continue
        clean[k] = v
    return clean, warn


def restart_stage(changes: dict) -> str:
    """Earliest stage affected by a change set."""
    return min((KNOBS[k]["stage"] for k in changes), key=STAGES.index, default="synth")


def describe() -> str:
    lines = []
    for k, s in KNOBS.items():
        rng = f"one of {s['choices']}" if "choices" in s else f"{s['min']}..{s['max']}"
        lines.append(f"- {k} ({s['type'].__name__}, {rng}, from stage {s['stage']}): {s['doc']}")
    return "\n".join(lines)
