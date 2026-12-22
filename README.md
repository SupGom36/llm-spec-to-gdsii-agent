# LLM-Driven Agent for Spec-to-GDSII Closure of an RV32I RISC-V Core

An agent in which **Claude writes RV32I RTL from a plain-English spec** and then **drives an open-source RTL-to-GDSII flow** on SkyWater 130 nm. After every stage it reads the timing, congestion, DRC and LVS reports, decides which of 22 guard-railed flow parameters to change, and checks whether the fix helped, until the layout is sign-off clean.

![Final layout of the RV32I core, SkyWater 130 nm](docs/layout.png)

## Results

Starting from a deliberately failing configuration (10 ns clock, 55 % utilisation, timing repair off):

| Check | Result |
|---|---|
| Claude-generated RTL | 235 / 235 self-checking tests passed on the first attempt |
| Agent fixes | 12 fixes, about 4.4 h of compute |
| Timing | 80 MHz (12.5 ns), setup slack +0.60 ns, hold +0.38 ns, typical corner |
| Design rule violations (DRV) | 0 |
| DRC (Magic) | 0 errors, after a post-route ECO for met3 minimum area |
| LVS (Netgen) | Circuits match uniquely |
| Gate-level simulation | 235 / 235 tests pass |
| Size | 530 x 530 µm die, about 16,000 cells |

**Claude vs a rule-based baseline:** on the same problem, Claude closed post-CTS timing at 100 MHz in 1 fix; the rule-based fixer needed 3.

Reports and the agent's fix-by-fix journal from this run are in [`results/`](results/).

## How the agent works

```mermaid
flowchart LR
    S[Spec] --> R[Claude writes RTL]
    R --> T{235 tests pass?}
    T -- no: errors back to Claude --> R
    T -- yes --> F[Run flow stage<br/>synth, place, CTS, route]
    F --> P[Tools write reports<br/>timing, DRC, LVS, congestion]
    P --> C{Clean?}
    C -- yes --> G[Next stage, then GDSII]
    C -- no --> D[Claude diagnoses root cause<br/>changes knobs within guardrails]
    D -- re-run, log the effect --> F
```

- **Evidence-gated:** nothing Claude claims counts until a tool confirms it (tests, STA, DRC, LVS, gate-level sim).
- **Guardrails:** each of the 22 knobs has a fixed safe range, and the agent stops if it proposes a configuration it has already tried, or after a set number of fixes.
- **Logged:** every decision and its measured effect is written to `agent_journal.md`.

## Sign-off problems solved

| Problem | Fix |
|---|---|
| met1 pin-access shorts | Reserve met1 capacity in global routing (`GRT_MET1_ADJUSTMENT`) |
| Sub-minimum-area met3 (0.24 µm²) | Python DEF ECO that grows each patch, with a spacing check against neighbouring metal ([`flow/tools/def_minarea.py`](flow/tools/def_minarea.py)) |
| Missing power on late-added cells | `global_connect` after every stage |
| Floating power ring caught by LVS | Extend power stripes to the core ring |
| Routing congestion | Lower placement density when cells cluster |

## Repository layout

```
spec/rv32i_core_spec.md    spec Claude writes the RTL from
rtl/rv32i_core.v           hand-written reference core
tb/tb_core.v               self-checking testbench (random memory wait states)
sw/gen_tests.py, rvasm.py  235 tests and a tiny RV32I assembler
flow/config.json           knobs the agent tunes
flow/scripts/*.tcl         Yosys / OpenROAD / Magic / Netgen stage scripts
flow/run_flow.py           stage runner and report parsers
flow/tools/def_minarea.py  post-route met3 minimum-area ECO
agent/agent.py             observe -> diagnose -> act loop
agent/rtlgen.py            stage 0: Claude writes the RTL; compile + lint + tests decide
agent/llm.py               Claude as the brain
agent/rules.py             rule-based baseline
agent/knobs.py             allowed knobs and safe ranges
results/                   reports and journal from the final run
```

## Run it

**1. Install the tools (Linux or WSL, about 10 GB with the PDK)**

```bash
curl -sSL https://conda.anaconda.org/conda-forge/linux-64/micromamba-1.5.10-0.tar.bz2 | tar xj bin/micromamba
export MAMBA_ROOT_PREFIX=$HOME/.mamba
./bin/micromamba create -y -p /opt/eda -c litex-hub -c conda-forge -c main \
    openroad yosys magic netgen iverilog "fmt=8" open_pdks.sky130a
export EDA_BIN=/opt/eda/bin PDK_ROOT=/opt/eda/share/pdk
```

**2. Set your own Anthropic API key** (only as an environment variable; never put it in a file in this repo)

```bash
export ANTHROPIC_API_KEY=<your key>
```

**3. Run**

```bash
make sim             # simulate the reference core (235 tests)
make rtlgen          # stage 0 only: Claude writes the RTL from the spec
make rtlgen-mock     # offline dry run of stage 0, no API key needed
make agent-full-ai   # spec to GDSII: Claude writes the RTL and drives the flow
python3 agent/agent.py --run-dir runs/rules        # rule-based baseline, no API key
python3 agent/agent.py --resume runs/X --run-dir runs/Y   # continue an interrupted run
```

Open the final `runs/<name>/results/rv32i_core.gds` in KLayout, and read `runs/<name>/agent_journal.md` to follow the agent's reasoning fix by fix.

## Limits

- Timing is signed off at the typical corner only (tt, 25 °C, 1.80 V).
- One design and one run; the 4.4 h is this run's compute time, not a general benchmark.
- The register file is flip-flops (no SRAM macro), which dominates area.
- RV32I on 130 nm is a learning-scale design.

## Tools

Claude API · Yosys · OpenROAD (OpenSTA, OpenRCX) · Magic · Netgen · Icarus Verilog · KLayout · SkyWater Sky130A PDK

**Author:** Supraja Gomathi K, M.Tech VLSI, VIT
