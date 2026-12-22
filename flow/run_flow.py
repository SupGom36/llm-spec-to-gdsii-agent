#!/usr/bin/env python3
"""run_flow.py - run the RTL-to-GDSII stages and collect metrics.

Usable on its own (a plain, non-AI flow) or driven by agent/agent.py.

    python3 flow/run_flow.py                       # all stages, flow/config.json
    python3 flow/run_flow.py --from place --to cts --run-dir runs/try1
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "flow" / "scripts"
EDA_BIN = Path(os.environ.get("EDA_BIN", "/opt/eda/bin"))
PDK_ROOT = Path(os.environ.get("PDK_ROOT", "/opt/eda/share/pdk"))
PDK = PDK_ROOT / "sky130A"
SCL = PDK / "libs.ref" / "sky130_fd_sc_hd"
OL = PDK / "libs.tech" / "openlane" / "sky130_fd_sc_hd"

STAGES = ["synth", "floorplan", "place", "cts", "route", "signoff", "gds_drc", "lvs"]

# OpenLane's do-not-use list (clock, delay, latch, ... cells) minus fillers/taps
DONT_USE = ["sky130_fd_sc_hd__probe_p_*", "sky130_fd_sc_hd__probec_p_*",
            "sky130_fd_sc_hd__lpflow_*", "sky130_fd_sc_hd__clkdlybuf*",
            "sky130_fd_sc_hd__dlygate*", "sky130_fd_sc_hd__dlymetal*",
            "sky130_fd_sc_hd__einv*", "sky130_fd_sc_hd__ebuf*",
            "sky130_fd_sc_hd__dl*", "sky130_fd_sc_hd__sdf*", "sky130_fd_sc_hd__edf*",
            "sky130_fd_sc_hd__mux4_*", "sky130_fd_sc_hd__a2111oi_0"]


def pdk_env(cfg: dict, run_dir: Path) -> dict:
    env = dict(os.environ)
    env["PATH"] = f"{EDA_BIN}:{env.get('PATH', '')}"
    env.update({
        "RUN_DIR": str(run_dir),
        "DESIGN_NAME": cfg["DESIGN_NAME"],
        "VERILOG_FILES": " ".join(str(ROOT / f) for f in cfg["VERILOG_FILES"]),   # ROOT / abs = abs
        "SDC_FILE": str(ROOT / "flow" / "constraints.sdc"),
        "TECH_LEF": str(SCL / "techlef" / "sky130_fd_sc_hd__nom.tlef"),
        "CELL_LEFS": f"{SCL / 'lef' / 'sky130_fd_sc_hd.lef'} {SCL / 'lef' / 'sky130_ef_sc_hd.lef'}",
        "CELL_GDS": str(SCL / "gds" / "sky130_fd_sc_hd.gds"),
        "CELL_SPICE": str(SCL / "spice" / "sky130_fd_sc_hd.spice"),
        "LIB_SYNTH": str(SCL / "lib" / "sky130_fd_sc_hd__tt_025C_1v80.lib"),
        "LIB_TYPICAL": str(SCL / "lib" / "sky130_fd_sc_hd__tt_025C_1v80.lib"),
        "LIB_SLOW": str(SCL / "lib" / "sky130_fd_sc_hd__ss_100C_1v60.lib"),
        "TRACKS_INFO": str(OL / "tracks.info"),
        "RCX_RULES": str(PDK / "libs.tech" / "openlane" / "rules.openrcx.sky130A.nom.calibre"),
        "MAGICRC": str(PDK / "libs.tech" / "magic" / "sky130A.magicrc"),
        "NETGEN_SETUP": str(PDK / "libs.tech" / "netgen" / "sky130A_setup.tcl"),
        "PDK_ROOT": str(PDK_ROOT), "PDK": "sky130A",
        "PLACE_SITE": "unithd",
        "SCRIPTS_DIR": str(SCRIPTS),
        "DONT_USE_CELLS": " ".join(DONT_USE),
    })
    for k, v in cfg.items():
        if k not in ("DESIGN_NAME", "VERILOG_FILES"):
            env[k] = str(v)
    return env


def stage_cmd(stage: str, env: dict) -> list[str]:
    ob = str(EDA_BIN / "openroad")
    if stage == "synth":
        return [str(EDA_BIN / "yosys"), "-c", str(SCRIPTS / "synth.tcl")]
    if stage in ("floorplan", "place", "cts", "route", "signoff"):
        return [ob, "-no_init", "-exit", "-threads", str(os.cpu_count() or 2),
                str(SCRIPTS / f"{stage}.tcl")]
    if stage == "gds_drc":
        return [str(EDA_BIN / "magic"), "-dnull", "-noconsole", "-rcfile", env["MAGICRC"],
                str(SCRIPTS / "magic_gds_drc.tcl")]
    if stage == "lvs":
        return [str(EDA_BIN / "netgen"), "-batch", "source", str(SCRIPTS / "netgen_lvs.tcl")]
    raise ValueError(stage)


# ------------------------------------------------------------------ parsing
def parse_stage_metrics(stage: str, run_dir: Path, log: str) -> dict:
    rpt = run_dir / "reports"
    m: dict = {}
    js = rpt / f"{stage}.metrics.json"
    if js.exists():
        try:
            m.update(json.loads(js.read_text()))
        except json.JSONDecodeError:
            pass
    if stage == "synth":
        stat = (rpt / "synth_stat.rpt")
        if stat.exists():
            t = stat.read_text()
            cells = re.findall(r"Number of cells:\s+(\d+)", t)
            area = re.findall(r"Chip area for (?:top )?module.*?:\s*([\d.]+)", t)
            m["synth_cells"] = int(cells[-1]) if cells else None
            m["synth_area_um2"] = float(area[-1]) if area else None
            m["synth_latches"] = sum(int(n) for n in re.findall(r"(\d+)\s+sky130_fd_sc_hd__dl[xr]\w*", t)) + \
                sum(int(n) for n in re.findall(r"sky130_fd_sc_hd__dl[xr]\w*\s+(\d+)", t))
            m["synth_flops"] = sum(int(n) for n in re.findall(r"sky130_fd_sc_hd__df\w*\s+(\d+)", t))
    if stage == "route":
        # final global-route congestion table: per-layer usage and total overflow
        rep = log.split("Final congestion report:")
        if len(rep) > 1:
            table = rep[-1]
            for lay, use, ovf in re.findall(r"^(li1|met\d)\s+\d+\s+\d+\s+([\d.]+)%\s+.*?/\s*(\d+)\s*$", table, re.M):
                m[f"grt_usage_{lay}_pct"] = float(use)
                m[f"grt_overflow_{lay}"] = int(ovf)
            tot = re.search(r"^Total\s+\d+\s+\d+\s+([\d.]+)%\s+.*?/\s*(\d+)\s*$", table, re.M)
            if tot:
                m["grt_usage_pct"] = float(tot.group(1))
                m["grt_total_overflow"] = int(tot.group(2))
        if re.search(r"GRT-011[89]", log):
            # router gave up: no usage table, but the congestion report lists the hot spots
            cr = rpt / "grt_congestion.rpt"
            hot = cr.read_text(errors="replace").count("violation type") if cr.exists() else 0
            m["grt_gave_up"] = True
            m["grt_congested_regions"] = hot
            m["grt_total_overflow"] = m.get("grt_total_overflow") or max(hot, 1)
        wl = re.findall(r"Total wirelength:\s+([\d.]+) um", log)
        if wl:
            m["grt_wirelength_um"] = float(wl[0])
        mm = re.findall(r"Total wire length = ([\d.]+) um", log)
        if mm:
            m["drt_wirelength_um"] = float(mm[-1])
    if stage == "signoff":
        p = rpt / "signoff.power.rpt"
        if p.exists():
            tot = re.search(r"^Total\s+([\d.eE+-]+)\s+([\d.eE+-]+)\s+([\d.eE+-]+)\s+([\d.eE+-]+)",
                            p.read_text(), re.M)
            if tot:
                m["power_total_mw"] = round(float(tot.group(4)) * 1e3, 4)
    if stage == "gds_drc":
        d = rpt / "magic_drc.rpt"
        if d.exists():
            mm = re.search(r"total_drc_errors\s+(\d+)", d.read_text())
            m["magic_drc_errors"] = int(mm.group(1)) if mm else None
        eco = rpt / "eco_minarea.json"
        if eco.exists():
            e = json.loads(eco.read_text())
            m["eco_minarea_patched"] = e.get("patched")
            m["eco_minarea_unpatched"] = e.get("unpatched")
        gds = next(iter((run_dir / "results").glob("*.gds")), None)
        m["gds_bytes"] = gds.stat().st_size if gds else 0
    if stage == "lvs":
        j = rpt / "lvs.json"
        txt = (rpt / "lvs.rpt").read_text() if (rpt / "lvs.rpt").exists() else ""
        m["lvs_match"] = bool(re.search(r"Final result:\s*Circuits match uniquely", txt))
        mm = re.search(r"Final result:\s*(.*)", txt)
        m["lvs_result"] = mm.group(1).strip() if mm else "no result"
        m["lvs_net_mismatch"] = "Netlists do not match" in txt
    return m


def drt_stalled(log_path: Path, t0: float, budget_min: float) -> str:
    """Stop detailed routing early when it has stopped converging.

    TritonRoute can spend hours grinding on a placement it cannot fix; the
    agent learns more from a fast, explained failure than from waiting.
    """
    txt = log_path.read_text(errors="replace")
    v = [int(n) for n in re.findall(r"Number of violations = (\d+)", txt)]
    if len(v) >= 8 and v[-1] > 200 and v[-1] > 0.85 * v[-5]:
        return f"stalled: {v[-5]} -> {v[-1]} violations over the last 4 passes"
    if len(v) >= 12 and v[-1] > 0 and v[-1] >= v[-5]:
        return f"stuck: {v[-1]} violations unchanged over the last 4 passes"
    if (time.time() - t0) / 60 > budget_min and v and v[-1] > 0:
        return f"time budget {budget_min:.0f} min used, {v[-1]} violations left"
    return ""


def drc_breakdown(rpt_dir: Path) -> dict:
    """Summarise the newest detailed-route DRC report by type and layer."""
    cands = sorted(rpt_dir.glob("drt.drc.rpt-*.rpt"),
                   key=lambda p: int(re.search(r"-(\d+)\.rpt$", p.name).group(1)))
    final = rpt_dir / "drt.drc.rpt"
    src = final if final.exists() and final.stat().st_size else (cands[-1] if cands else None)
    if not src:
        return {}
    cnt: dict = {}
    for blk in src.read_text(errors="replace").split("violation type:")[1:]:
        typ = blk.splitlines()[0].strip()
        lay = re.search(r"on Layer (\S+)", blk)
        key = f"{typ} on {lay.group(1) if lay else '?'}"
        cnt[key] = cnt.get(key, 0) + 1
    top = sorted(cnt.items(), key=lambda kv: -kv[1])[:6]
    return {"route_drc_breakdown": "; ".join(f"{k}: {n}" for k, n in top),
            "route_drc_report": src.name}


@dataclass
class StageResult:
    stage: str
    ok: bool                      # tool exited cleanly and produced outputs
    returncode: int
    seconds: float
    metrics: dict = field(default_factory=dict)
    log_path: str = ""
    log_tail: str = ""


def run_stage(stage: str, cfg: dict, run_dir: Path, verbose=True) -> StageResult:
    for d in ("results", "reports", "logs"):
        (run_dir / d).mkdir(parents=True, exist_ok=True)
    env = pdk_env(cfg, run_dir)
    cmd = stage_cmd(stage, env)
    log_path = run_dir / "logs" / f"{stage}.log"
    if verbose:
        print(f"[flow] {stage:<9} ...", end="", flush=True)
    t0 = time.time()
    aborted = ""
    if stage == "route":
        for old in (run_dir / "reports").glob("drt.drc.rpt*"):
            old.unlink()            # stale per-pass reports would mislead the breakdown
    if stage == "lvs":
        # The library writes antenna diodes as SPICE D-elements (pins anode/cathode),
        # Magic extracts them as X subcircuit calls (positional pins). Same device,
        # two spellings: normalise the schematic copy so Netgen compares like with like.
        cells = Path(env["CELL_SPICE"]).read_text()
        cells = re.sub(r"^D(\S*)(\s+\S+\s+\S+\s+sky130_fd_pr__diode\S*)", r"XD\1\2", cells, flags=re.M)
        cells = re.sub(r"\bpj=", "perim=", cells)
        (run_dir / "results" / "cells_lvs.spice").write_text(cells)
    if stage == "gds_drc":
        # post-route ECO: patch sub-minimum-area metal before streaming GDS
        top = cfg["DESIGN_NAME"]
        eco = subprocess.run([sys.executable, str(ROOT / "flow" / "tools" / "def_minarea.py"),
                              str(run_dir / "results" / f"{top}.def"), env["TECH_LEF"],
                              "--fix", str(run_dir / "results" / f"{top}.eco.def"),
                              "--json", str(run_dir / "reports" / "eco_minarea.json")],
                             capture_output=True, text=True)
        (run_dir / "logs" / "eco_minarea.log").write_text(eco.stdout + eco.stderr)
    with open(log_path, "w") as fh:
        proc = subprocess.Popen(cmd, cwd=run_dir, env=env, stdout=fh, stderr=subprocess.STDOUT)
        while proc.poll() is None:
            time.sleep(15 if stage == "route" else 1)
            if stage == "route":
                aborted = drt_stalled(log_path, t0, float(cfg.get("DRT_STALL_MINUTES", 120)))
                if aborted:
                    proc.terminate()
                    try:
                        proc.wait(30)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                    break
    dt = time.time() - t0
    log = log_path.read_text(errors="replace")
    rc = proc.returncode if not aborted else 2
    # Tcl errors do not always set the exit code
    if re.search(r"^\[ERROR [A-Z]+-\d+\]|^Error:|^ERROR:", log, re.M) and stage != "lvs":
        rc = rc or 1
    metrics = parse_stage_metrics(stage, run_dir, log)
    if stage == "route":
        counts = [int(n) for n in re.findall(r"Number of violations = (\d+)", log)]
        if counts:
            metrics.setdefault("route_drc_violations", counts[-1])
            metrics["drt_violation_trend"] = counts
        if aborted:
            metrics["route_aborted"] = aborted
            metrics["route_drc_violations"] = counts[-1] if counts else None
        metrics.update(drc_breakdown(run_dir / "reports"))
    if stage == "lvs":
        (run_dir / "lvs.json").exists() and shutil.move(run_dir / "lvs.json", run_dir / "reports" / "lvs.json")
    res = StageResult(stage, rc == 0, rc, round(dt, 1), metrics, str(log_path),
                      "\n".join(log.splitlines()[-60:]))
    if verbose:
        print(f" {'ok' if res.ok else 'FAILED'} ({dt:.0f}s)")
    return res


def load_config(path: Path) -> dict:
    return json.loads(Path(path).read_text())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", default=str(ROOT / "flow" / "config.json"))
    ap.add_argument("--run-dir", default=str(ROOT / "runs" / "manual"))
    ap.add_argument("--from", dest="start", default="synth", choices=STAGES)
    ap.add_argument("--to", dest="stop", default="lvs", choices=STAGES)
    ns = ap.parse_args()
    cfg = load_config(Path(ns.config))
    run_dir = Path(ns.run_dir).resolve()
    all_metrics = {}
    for st in STAGES[STAGES.index(ns.start): STAGES.index(ns.stop) + 1]:
        r = run_stage(st, cfg, run_dir)
        all_metrics[st] = r.metrics
        if not r.ok:
            print(r.log_tail)
            sys.exit(1)
    (run_dir / "metrics.json").write_text(json.dumps(all_metrics, indent=2))
    print(json.dumps(all_metrics, indent=2))


if __name__ == "__main__":
    main()
