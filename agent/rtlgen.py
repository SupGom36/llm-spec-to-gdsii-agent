#!/usr/bin/env python3
"""rtlgen.py - Claude writes the RTL from a spec; the test suite decides.

Loop (up to --max-attempts):
    1. Claude gets spec/rv32i_core_spec.md and returns a complete Verilog module.
    2. Gate 1  compile: iverilog -Wall with the testbench (syntax, ports, widths).
    3. Gate 2  synthesis lint: Yosys proc + check, no latches, no multi-drivers.
    4. Gate 3  simulation: all 235 tests, with zero-wait and random-wait memory.
    5. On failure Claude gets the exact error (compiler message, or the failing
       test number with the instruction it checks and its source lines) and
       returns a corrected module.
Only RTL that passes all three gates is handed to synthesis.

    python3 agent/rtlgen.py                       # Claude (needs ANTHROPIC_API_KEY)
    python3 agent/rtlgen.py --brain mock          # offline dry run of the loop
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import llm  # noqa: E402

EDA_BIN = Path(os.environ.get("EDA_BIN", "/opt/eda/bin"))
SPEC = ROOT / "spec" / "rv32i_core_spec.md"
TB = ROOT / "tb" / "tb_core.v"
TESTS_S = ROOT / "sw" / "tests.S"
TESTS_HEX = ROOT / "sw" / "tests.hex"

SYSTEM = """You are an expert RTL designer. Write synthesisable Verilog for the
module described in the specification. Rules:
- Return the COMPLETE module, every time, in ONE ```verilog code block.
- Match the interface in the spec exactly (names, widths, directions, parameter).
- No initial blocks, no delays, no $display, no latches.
- Correctness first: the design is checked by a 235-test self-checking suite.
- When you get test feedback, find the root cause in your RTL and fix it; keep
  everything else that already works unchanged.
Outside the code block, at most 3 short lines explaining what you changed."""


def env():
    e = dict(os.environ)
    e["PATH"] = f"{EDA_BIN}:{e.get('PATH', '')}"
    return e


def run(cmd, timeout=180, cwd=ROOT):
    try:
        p = subprocess.run(cmd, cwd=cwd, env=env(), capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {timeout}s"


def extract_verilog(text: str) -> str | None:
    blocks = re.findall(r"```(?:verilog|systemverilog|v)?\s*\n(.*?)```", text, re.S)
    blocks = [b for b in blocks if "module" in b and "endmodule" in b]
    if blocks:
        return max(blocks, key=len)
    if "module" in text and "endmodule" in text:
        return text[text.index("module"): text.rindex("endmodule") + len("endmodule")] + "\n"
    return None


# ------------------------------------------------------------------- gates
def gate_compile(rtl: Path, build: Path):
    rc, out = run(["iverilog", "-g2012", "-Wall", "-o", str(build / "sim_gen"), str(rtl), str(TB)])
    errs = [l for l in out.splitlines()
            if l.strip() and "timescale" not in l and "readmem" not in l.lower()
            and not l.startswith("warning: Some design elements") and not l.lstrip().startswith(":")]
    if rc != 0:
        return False, "Compilation failed (iverilog -g2012 -Wall):\n" + "\n".join(errs[:40])
    return True, "\n".join(errs[:10])


def gate_synth(rtl: Path):
    # latches are checked first so that the message names them
    script = (f"read_verilog -sv {rtl}; hierarchy -check -top rv32i_core; proc; opt_clean; "
              "select -assert-none t:$dlatch t:$adlatch t:$dlatchsr t:$sr; check -assert")
    rc, out = run(["yosys", "-q", "-p", script])
    if rc != 0:
        lines = [l for l in out.splitlines() if re.search(r"error|warning|latch|driver|assert", l, re.I)]
        # the decisive messages (latches, failed assertions, errors) first; "no driver" noise last
        lines.sort(key=lambda l: 0 if re.search(r"latch|assert|error", l, re.I) else 1)
        return False, "Synthesis lint failed (Yosys proc + check, latches not allowed):\n" + \
                      "\n".join(lines[:30] or out.splitlines()[-20:])
    return True, ""


def describe_test(n: int) -> str:
    """The failing test's comment line and its source lines from tests.S."""
    lines = TESTS_S.read_text().splitlines()
    for i, l in enumerate(lines):
        if re.match(rf"\s*# test {n}:", l):
            j = i - 1                       # the instructions before the comment produce the value
            start = j
            while start > 0 and not re.match(r"\s*# test \d+:|ok_\d+:", lines[start - 1]):
                start -= 1
            return "\n".join(lines[max(start, i - 12): i + 2])   # +1: the `li t6, <expected>` line
    return f"(test {n} not found in tests.S)"


def gate_sim(build: Path):
    for mode in (["+nowait"], []):
        rc, out = run(["vvp", "-n", str(build / "sim_gen"), f"+hex={TESTS_HEX}", *mode], timeout=240)
        res = next((l for l in out.splitlines() if l.startswith(("PASS", "FAIL"))), None)
        label = "zero-wait memory" if mode else "random 0-3 cycle memory wait states"
        if res is None:
            return False, f"Simulation ({label}) produced no PASS/FAIL line:\n" + "\n".join(out.splitlines()[-15:])
        if res.startswith("FAIL"):
            m = re.search(r"test (\d+) failed", res)
            detail = res
            if m:
                detail += ("\nThe failing check in the test program (the instructions compute a2 "
                           "or the named register, then compare with the expected value in t6):\n"
                           + describe_test(int(m.group(1))))
            elif "TOHOST" in res or "timeout" in res:
                detail += ("\nThe program never reported a result: the core probably hangs (bus "
                           "handshake, PC update, or a branch/jump target bug).")
            return False, f"Simulation with {label}: {detail}"
    return True, "PASS with zero-wait and random-wait memory"


# ------------------------------------------------------------------- brains
class ClaudeBrain:
    name = "claude"

    def write(self, messages):
        return llm.call_claude(SYSTEM, messages, max_tokens=16000)


class MockBrain:
    """Offline stand-in for Claude, ONLY to test the loop without an API key.

    It replays three answers: a syntax error, then a design with the classic
    signed-shift bug, then the correct hand-written core.
    """
    name = "mock (offline test, not AI)"

    def __init__(self):
        good = (ROOT / "rtl" / "rv32i_core.v").read_text()
        buggy = good.replace("3'b101: alu_res = alt_op ? sra_res : (rs1_val >> shamt);",
                             "3'b101: alu_res = alt_op ? ($signed(rs1_val) >>> shamt) : (rs1_val >> shamt);")
        syntax = good.replace("wire [6:0] opcode = ir[6:0];", "wire [6:0] opcode = ir[6:0]")
        self.answers = [syntax, buggy, good]
        self.i = 0

    def write(self, messages):
        code = self.answers[min(self.i, len(self.answers) - 1)]
        self.i += 1
        return f"```verilog\n{code}```\nMock answer {self.i}."


# ------------------------------------------------------------------- loop
def generate(out_dir: Path, brain, max_attempts=6, log=print) -> tuple[bool, Path | None, list]:
    out_dir.mkdir(parents=True, exist_ok=True)
    build = out_dir / "build"
    build.mkdir(exist_ok=True)
    if not TESTS_HEX.exists():
        run([sys.executable, str(ROOT / "sw" / "gen_tests.py"), "-o", str(TESTS_S)])
        run([sys.executable, str(ROOT / "sw" / "rvasm.py"), str(TESTS_S), "-o", str(TESTS_HEX)])

    messages = [{"role": "user", "content":
                 "Write the Verilog for this specification.\n\n" + SPEC.read_text()}]
    attempts = []
    log(f"RTL generation: brain = {brain.name}, spec = {SPEC.relative_to(ROOT)}")
    for n in range(1, max_attempts + 1):
        t0 = time.time()
        reply = brain.write(messages)
        code = extract_verilog(reply)
        rtl = out_dir / f"attempt_{n}.v"
        if code is None:
            verdict, detail = "no-code", "Your reply contained no complete ```verilog module."
        else:
            rtl.write_text(code)
            ok, detail = gate_compile(rtl, build)
            verdict = "compile"
            if ok:
                ok, detail = gate_synth(rtl)
                verdict = "synth-lint"
            if ok:
                ok, detail = gate_sim(build)
                verdict = "simulation"
            if ok:
                final = out_dir / "rv32i_core.v"
                final.write_text(code)
                attempts.append(dict(attempt=n, result="PASS", seconds=round(time.time() - t0, 1),
                                     lines=code.count("\n")))
                log(f"  attempt {n}: PASS all gates ({code.count(chr(10))} lines) -> {final.relative_to(ROOT)}")
                return True, final, attempts
        dl = [l for l in detail.strip().splitlines() if l.strip()]
        first = (dl[0] + (" | " + dl[1].strip() if len(dl) > 1 and dl[0].endswith(":") else "")) if dl else verdict
        attempts.append(dict(attempt=n, result=f"failed {verdict}", detail=first,
                             seconds=round(time.time() - t0, 1)))
        log(f"  attempt {n}: failed at {verdict}: {first}")
        (out_dir / f"feedback_{n}.txt").write_text(detail)
        messages += [{"role": "assistant", "content": reply},
                     {"role": "user", "content": f"{detail}\n\nFix the root cause and return the "
                                                 "complete corrected module."}]
    log(f"  gave up after {max_attempts} attempts")
    return False, None, attempts


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--brain", choices=["claude", "mock"], default="claude")
    ap.add_argument("--out", default=str(ROOT / "rtl_gen"))
    ap.add_argument("--max-attempts", type=int, default=6)
    ns = ap.parse_args()
    if ns.brain == "claude" and not llm.available():
        sys.exit("RTL generation needs Claude: set ANTHROPIC_API_KEY (or use --brain mock for a dry run).")
    brain = ClaudeBrain() if ns.brain == "claude" else MockBrain()
    ok, path, _ = generate(Path(ns.out).resolve(), brain, ns.max_attempts)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
