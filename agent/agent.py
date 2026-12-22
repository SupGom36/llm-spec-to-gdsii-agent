#!/usr/bin/env python3
"""agent.py - an AI agent that drives the RTL-to-GDSII flow and debugs it.

Loop:  RUN stage -> OBSERVE (checks.py) -> DIAGNOSE (Claude or rules.py)
       -> ACT (validated knob changes) -> RESTART from the earliest affected stage
Stops when every stage passes, when the diagnoser gives up, when a change set
repeats, or after --max-iters fixes.

    python3 agent/agent.py                      # rules only, or Claude if ANTHROPIC_API_KEY is set
    python3 agent/agent.py --brain rules --max-iters 8 --run-dir runs/agent
"""
from __future__ import annotations

import argparse
import copy
import json
import os
import re
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path[:0] = [str(HERE), str(ROOT / "flow")]

import checks                       # noqa: E402
import knobs                        # noqa: E402
import llm                          # noqa: E402
import rtlgen                       # noqa: E402
import rules                        # noqa: E402
from run_flow import STAGES, run_stage   # noqa: E402


class Agent:
    def __init__(self, cfg, run_dir: Path, brain="auto", max_iters=8, last_stage="lvs"):
        self.last = STAGES.index(last_stage)
        self.cfg = copy.deepcopy(cfg)
        self.start_cfg = copy.deepcopy(cfg)
        self.run_dir = run_dir
        self.max_iters = max_iters
        self.use_llm = brain == "llm" or (brain == "auto" and llm.available())
        self.metrics: dict = {}
        self.history: list = []       # one entry per fix
        self.timeline: list = []      # one entry per stage run
        self.seen_cfgs = {json.dumps(self.cfg, sort_keys=True)}
        self.journal = run_dir / "agent_journal.md"
        self.prior = ""                # journal text carried over by --resume
        self.start_stage = "synth"
        self.gen_rtl = None            # None, "claude" or "mock": write the RTL first
        self.rtl_attempts: list = []

    # ----------------------------------------------------------- logging
    def say(self, text):
        print(text, flush=True)
        with open(self.journal, "a") as fh:
            fh.write(text + "\n")

    # ----------------------------------------------------------- diagnose
    def diagnose(self, issue, res):
        brain = "rules"
        evidence = res.log_tail
        # Sign-off failures: give Claude the reports themselves, not just the log tail
        for rpt in {"gds_drc": ["magic_drc.rpt", "eco_minarea.json"], "lvs": ["lvs.rpt"],
                    "route": ["drt.drc.rpt"]}.get(issue.stage, []):
            f = self.run_dir / "reports" / rpt
            if f.exists():
                txt = f.read_text(errors="replace")
                evidence += f"\n\n## {rpt} (first 60 lines)\n" + "\n".join(txt.splitlines()[:60])
        if self.use_llm:
            try:
                out = llm.diagnose(issue, self.cfg, self.metrics, self.history, evidence)
                brain = "claude"
            except Exception as e:                      # network, quota, bad JSON ...
                self.say(f"  ! Claude unavailable ({e}); using rules")
                out = rules.diagnose(issue, self.cfg, self.metrics, self.history)
        else:
            out = rules.diagnose(issue, self.cfg, self.metrics, self.history)
        changes, warns = knobs.validate(out.get("changes"), self.cfg)
        for w in warns:
            self.say(f"  ! guardrail: {w}")
        if brain == "claude" and out.get("changes") and not changes:
            self.say("  ! Claude's changes were all rejected; using rules")
            out = rules.diagnose(issue, self.cfg, self.metrics, self.history)
            changes, _ = knobs.validate(out.get("changes"), self.cfg)
            brain = "rules"
        return brain, out, changes

    # ----------------------------------------------------------- main loop
    def run(self):
        self.run_dir.mkdir(parents=True, exist_ok=True)
        self.journal.write_text(self.prior or "# Agent journal\n\n")
        self.say(f"Brain: {'Claude (' + os.environ.get('AGENT_MODEL', 'claude-sonnet-5-5') + ')' if self.use_llm else 'rule-based expert'}")
        self.say(f"Start config: {json.dumps(self.start_cfg)}\n")
        if self.gen_rtl:
            self.say("## Stage 0: RTL generation from spec/rv32i_core_spec.md")
            brain = rtlgen.ClaudeBrain() if self.gen_rtl == "claude" else rtlgen.MockBrain()
            ok, path, self.rtl_attempts = rtlgen.generate(self.run_dir / "rtl_gen", brain,
                                                          log=lambda t: self.say("  " + t.strip()))
            if not ok:
                self.say("  stop: no generated RTL passed all gates; human review needed")
                return self.finish(False, time.time())
            self.cfg["VERILOG_FILES"] = [str(path)]
            self.say(f"  the flow now uses the generated RTL: {path}\n")
        stage_i, fixes, t0 = STAGES.index(self.start_stage), len(self.history), time.time()
        while stage_i <= self.last:
            st = STAGES[stage_i]
            res = run_stage(st, self.cfg, self.run_dir)
            self.metrics[st] = res.metrics
            issues = checks.check_stage(res)
            self.timeline.append(dict(iteration=fixes, stage=st, ok=res.ok, seconds=res.seconds,
                                      issues=[i.as_dict() for i in issues], metrics=res.metrics))
            for i in issues:
                if not i.blocking:
                    self.say(f"  note [{st}] {i.kind}: {i.detail} (not blocking)")
            blocking = [i for i in issues if i.blocking]
            self._record_outcome(st, blocking)
            if not blocking:
                stage_i += 1
                continue

            issue = blocking[0]
            self.say(f"\n## Fix {fixes + 1}: {st} failed check '{issue.kind}'\n  observed: {issue.detail}")
            if fixes >= self.max_iters:
                self.say("  stop: iteration budget used up")
                return self.finish(False, t0)
            brain, out, changes = self.diagnose(issue, res)
            self.say(f"  diagnosis ({brain}): {out.get('diagnosis')}")
            if not changes:
                self.say("  stop: no knob change can fix this; human review needed")
                return self.finish(False, t0)
            self.cfg.update(changes)
            key = json.dumps(self.cfg, sort_keys=True)
            if key in self.seen_cfgs:
                self.say(f"  stop: {changes} returns to a config already tried (oscillation)")
                return self.finish(False, t0)
            self.seen_cfgs.add(key)
            restart = knobs.restart_stage(changes)
            self.say(f"  action: {changes} -> restart from {restart}")
            self.say(f"  expected: {out.get('expected_effect')}")
            self.history.append(dict(fix=fixes + 1, stage=st, issue=issue.as_dict(), brain=brain,
                                     diagnosis=out.get("diagnosis"), changes=changes,
                                     restart_from=restart))
            fixes += 1
            stage_i = STAGES.index(restart)
        return self.finish(True, t0)

    def _record_outcome(self, stage, blocking):
        """Attach the measured effect of the last fix, so a no-op fix is visible."""
        if not self.history:
            return
        h = self.history[-1]
        if h["stage"] != stage or "after" in h:
            return
        same = [i for i in blocking if i.kind == h["issue"]["kind"]]
        h["after"] = "passed" if not same else same[0].value
        before = h["issue"]["value"]
        verdict = ("fixed" if h["after"] == "passed" else
                   "no effect" if before is not None and abs(same[0].value - before) < 1e-6 else
                   f"{before} -> {same[0].value}")
        h["outcome"] = verdict
        self.say(f"  outcome of fix {h['fix']}: {verdict}")

    def finish(self, ok, t0):
        mins = (time.time() - t0) / 60
        done = "CLEAN GDSII (all checks passed)" if ok and self.last == len(STAGES) - 1 else \
            f"all checks passed through {STAGES[self.last]}" if ok else "STOPPED"
        self.say(f"\n## Result: {done} after {len(self.history)} fixes, "
                 f"{mins:.1f} min")
        diff = {k: (self.start_cfg.get(k), v) for k, v in self.cfg.items() if self.start_cfg.get(k) != v}
        self.say(f"Config changes: {json.dumps(diff)}")
        (self.run_dir / "config.final.json").write_text(json.dumps(self.cfg, indent=2) + "\n")
        (self.run_dir / "agent_history.json").write_text(json.dumps(
            dict(ok=ok, minutes=round(mins, 1), start_config=self.start_cfg, final_config=self.cfg,
                 rtl_generation=self.rtl_attempts,
                 fixes=self.history, timeline=self.timeline, metrics=self.metrics), indent=2))
        return ok


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", default=str(ROOT / "flow" / "config.json"))
    ap.add_argument("--run-dir", default=str(ROOT / "runs" / "agent"))
    ap.add_argument("--brain", choices=["auto", "llm", "rules"], default="auto")
    ap.add_argument("--max-iters", type=int, default=8)
    ap.add_argument("--to", dest="last", choices=STAGES, default="lvs",
                    help="stop after this stage (handy for quick experiments)")
    ap.add_argument("--gen-rtl", choices=["claude", "mock"],
                    help="stage 0: Claude writes the RTL from the spec (mock = offline loop test)")
    ap.add_argument("--start-stage", choices=STAGES, default="synth",
                    help="with --resume into the same run dir: reuse its results up to this stage")
    ap.add_argument("--resume", metavar="OLD_RUN_DIR",
                    help="replay the fixes recorded in an interrupted run's journal and continue")
    ns = ap.parse_args()
    cfg = json.loads(Path(ns.config).read_text())
    agent = Agent(cfg, Path(ns.run_dir).resolve(), ns.brain, ns.max_iters, ns.last)
    if ns.resume:
        import ast
        old = (Path(ns.resume) / "agent_journal.md").read_text()
        for n, m in enumerate(re.finditer(r"action: (\{.*?\}) -> restart from (\w+)", old), 1):
            ch = ast.literal_eval(m.group(1))
            agent.cfg.update(ch)
            agent.seen_cfgs.add(json.dumps(agent.cfg, sort_keys=True))
            agent.history.append(dict(fix=n, stage="?", issue={"kind": "?", "value": None},
                                      changes=ch, restart_from=m.group(2), replayed=True))
        agent.prior = old.split("\n## Result")[0] + \
            f"\n\n## Resumed in {ns.run_dir} after the previous session stopped " \
            f"({len(agent.history)} fixes replayed), restarting from {ns.start_stage}\n"
    agent.start_stage = ns.start_stage
    if ns.gen_rtl == "claude" and not llm.available():
        sys.exit("--gen-rtl claude needs ANTHROPIC_API_KEY (use --gen-rtl mock for a dry run)")
    agent.gen_rtl = ns.gen_rtl
    ok = agent.run()
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
