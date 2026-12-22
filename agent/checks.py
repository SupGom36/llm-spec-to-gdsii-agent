"""checks.py - turn a stage's metrics into pass/fail issues (the agent's 'observe' step)."""
from __future__ import annotations

from dataclasses import dataclass, asdict


@dataclass
class Issue:
    stage: str
    kind: str          # setup | hold | drv | congestion | route_drc | antenna | drc | lvs | latch | tool_error
    detail: str
    value: float | None = None
    blocking: bool = True

    def as_dict(self):
        return asdict(self)


def _timing(stage, m, prefix):
    out = []
    ws = m.get(f"{prefix}setup_ws_ns")
    if ws is not None and ws < 0:
        out.append(Issue(stage, "setup", f"setup slack {ws:.3f} ns, TNS {m.get(f'{prefix}setup_tns_ns')} ns "
                                         f"(fmax ~{m.get(f'{prefix}fmax_mhz')} MHz)", ws))
    hs = m.get(f"{prefix}hold_ws_ns")
    if hs is not None and hs < 0:
        out.append(Issue(stage, "hold", f"hold slack {hs:.3f} ns, TNS {m.get(f'{prefix}hold_tns_ns')} ns", hs))
    drv = sum(int(m.get(f"{prefix}max_{k}_violations", 0) or 0) for k in ("slew", "cap", "fanout"))
    if drv:
        out.append(Issue(stage, "drv", f"{drv} max slew/cap/fanout violations", drv))
    return out


def check_stage(res) -> list[Issue]:
    """res: flow.run_flow.StageResult"""
    st, m = res.stage, res.metrics
    issues: list[Issue] = []

    if st == "route" and m.get("grt_total_overflow"):
        layers = ", ".join(f"{k[13:]} {v}%" for k, v in m.items() if k.startswith("grt_usage_met"))
        if m.get("grt_gave_up"):
            detail = (f"global router gave up (GRT-0119): {m.get('grt_congested_regions')} congested "
                      f"regions in grt_congestion.rpt")
        else:
            detail = (f"global route overflow {m['grt_total_overflow']} "
                      f"(usage {m.get('grt_usage_pct')}%; {layers})")
        issues.append(Issue(st, "congestion", detail, m["grt_total_overflow"]))
        return issues          # route stops early on congestion: that is the root cause

    if st == "route" and m.get("route_aborted"):
        issues.append(Issue(st, "route_drc",
                            f"detailed routing stopped ({m['route_aborted']}); "
                            f"breakdown: {m.get('route_drc_breakdown', 'n/a')}",
                            m.get("route_drc_violations")))
        return issues

    if not res.ok and st in ("place", "cts") and "DPL-0036" in res.log_tail:
        issues.append(Issue(st, "placement", "detailed placement could not legalise all cells "
                                             "(DPL-0036): not enough free sites", None))
        return issues

    if not res.ok:
        issues.append(Issue(st, "tool_error", f"{st} exited with code {res.returncode}"))
        return issues

    if st == "synth" and m.get("synth_latches"):
        issues.append(Issue(st, "latch", f"{m['synth_latches']} latches inferred (RTL problem)",
                            m["synth_latches"]))
    if st == "place":
        # pre-CTS timing is an estimate: report, but only block on large misses
        for i in _timing(st, m, "place_"):
            i.blocking = i.kind == "setup" and (i.value or 0) < -2.0
            issues.append(i)
    if st == "cts":
        issues += _timing(st, m, "cts_")
    if st == "route":
        if m.get("route_drc_violations"):
            issues.append(Issue(st, "route_drc", f"{m['route_drc_violations']} detailed-route DRC violations "
                                                 f"({m.get('route_drc_breakdown', '')})",
                                m["route_drc_violations"]))
        if m.get("antenna_violations"):
            issues.append(Issue(st, "antenna", f"{m['antenna_violations']} antenna violations",
                                m["antenna_violations"], blocking=False))
    if st == "signoff":
        issues += _timing(st, m, "sta_tt_")
    if st == "gds_drc":
        n = m.get("magic_drc_errors")
        if n is None or n > 0:
            issues.append(Issue(st, "drc", f"Magic sign-off DRC errors: {n}", n))
    if st == "lvs" and not m.get("lvs_match"):
        issues.append(Issue(st, "lvs", f"LVS: {m.get('lvs_result')}"))
    return issues
