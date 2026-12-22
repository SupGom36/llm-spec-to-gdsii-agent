"""llm.py - Claude as the agent's diagnoser (optional).

Set ANTHROPIC_API_KEY to enable. AGENT_MODEL picks the model
(default claude-sonnet-5-5). Uses the Messages API over plain HTTPS, so no SDK
is required. The reply must be JSON; it is validated against knobs.KNOBS by the
agent, and anything invalid falls back to rules.py.
"""
from __future__ import annotations

import json
import os
import re
import urllib.error
import urllib.request

from knobs import describe

SYSTEM = """You are a senior ASIC physical-design engineer supervising an open-source
RTL-to-GDSII flow (Yosys + OpenROAD + Magic + Netgen, SkyWater Sky130 HD cells) for a
small multi-cycle RV32I RISC-V core. A stage failed a check. Diagnose the root cause
from the metrics and log excerpt, then propose the smallest set of flow-knob changes
most likely to fix it without breaking other stages.

Rules:
- You may only change the knobs listed below, inside their ranges. You cannot edit RTL,
  scripts or the PDK. If knobs cannot fix it, return an empty "changes" object and say why.
- Prefer fixes that keep performance (clock period) and area, in that order, unless
  history shows they were already tried.
- Read the history: do not repeat a change that did not help.
- Reply with ONLY a JSON object:
  {"diagnosis": "<root cause, 1-2 sentences>",
   "changes": {"KNOB": value, ...},
   "expected_effect": "<what should improve, with numbers if you can>"}"""


def _prompt(issue, cfg, metrics, history, log_tail):
    return f"""## Failing check
stage: {issue.stage}
kind: {issue.kind}
detail: {issue.detail}

## Allowed knobs
{describe()}

## Current config
{json.dumps(cfg, indent=1)}

## Metrics so far (per stage)
{json.dumps(metrics, indent=1)}

## Previous iterations (changes and their outcome)
{json.dumps(history, indent=1)}

## Last lines of the {issue.stage} log, plus its reports where available
{log_tail[-9000:]}
"""


def available() -> bool:
    return bool(os.environ.get("ANTHROPIC_API_KEY"))


def call_claude(system: str, messages: list, max_tokens=1024, timeout=300) -> str:
    """One Messages API call; returns the reply text."""
    body = {
        "model": os.environ.get("AGENT_MODEL", "claude-sonnet-5-5"),
        "max_tokens": max_tokens,
        "system": system,
        "messages": messages,
    }
    req = urllib.request.Request(
        "https://api.anthropic.com/v1/messages",
        data=json.dumps(body).encode(),
        headers={"x-api-key": os.environ["ANTHROPIC_API_KEY"],
                 "anthropic-version": "2023-06-01",
                 "content-type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            data = json.loads(r.read())
    except urllib.error.HTTPError as e:            # surface the API's own message
        raise RuntimeError(f"HTTP {e.code}: {e.read().decode(errors='replace')[:300]}") from e
    return "".join(b.get("text", "") for b in data.get("content", []))


def diagnose(issue, cfg, metrics, history, log_tail, timeout=120) -> dict:
    text = call_claude(SYSTEM, [{"role": "user", "content": _prompt(issue, cfg, metrics, history, log_tail)}],
                       max_tokens=1024, timeout=timeout)
    m = re.search(r"\{.*\}", text, re.S)
    if not m:
        raise ValueError(f"no JSON in reply: {text[:200]}")
    out = json.loads(m.group(0))
    out.setdefault("changes", {})
    return out
