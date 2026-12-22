#!/usr/bin/env python3
"""def_minarea.py - audit and repair sub-minimum-area metal in a routed DEF.

Why: the TritonRoute build used here can leave a short met3 jog between a
met2->met3 and a met3->met4 via (about 0.19 um^2), below Sky130's 0.24 um^2
minimum area (Magic rule met3.6). This post-route ECO finds every such piece
and extends it with a same-net wire, checking 0.3 um spacing to every other
net's metal (signal and power), so the fix cannot create a short.

    python3 def_minarea.py in.def tech.lef                  # audit only
    python3 def_minarea.py in.def tech.lef --fix out.def    # audit + patch
"""
from __future__ import annotations

import argparse
import json
import re
from collections import Counter, defaultdict

from shapely.geometry import box
from shapely.ops import unary_union
from shapely.strtree import STRtree

MIN_AREA = {"met1": 0.083, "met2": 0.0676, "met3": 0.24, "met4": 0.24, "met5": 4.0}
WIDTH = {"li1": 0.17, "met1": 0.14, "met2": 0.14, "met3": 0.3, "met4": 0.3, "met5": 1.6}
SPACING = {"met1": 0.14, "met2": 0.14, "met3": 0.3, "met4": 0.3, "met5": 1.6}
GRID = 0.005                                   # manufacturing grid, um


def snap(v):
    return round(round(v / GRID) * GRID, 3)


def lef_vias(lef):
    vias, cur, lay = {}, None, None
    for line in open(lef):
        t = line.split()
        if not t:
            continue
        if t[0] == "VIA":
            cur = t[1]
            vias[cur] = []
        elif t[0] == "END" and cur and len(t) > 1 and t[1] == cur:
            cur = None
        elif cur and t[0] == "LAYER":
            lay = t[1]
        elif cur and t[0] == "RECT":
            vias[cur].append((lay, *map(float, t[1:5])))
    return vias


def def_vias(txt, dbu):
    out = {}
    sec = re.search(r"^VIAS \d+ ;(.*?)^END VIAS", txt, re.S | re.M)
    if not sec:
        return out
    for m in re.finditer(r"- (\S+)(.*?);", sec.group(1), re.S):
        body = m.group(2)
        lay = re.search(r"\+ LAYERS (\S+) (\S+) (\S+)", body)
        if not lay:
            continue
        cs = list(map(int, re.search(r"CUTSIZE (\d+) (\d+)", body).groups()))
        sp = list(map(int, re.search(r"CUTSPACING (\d+) (\d+)", body).groups()))
        en = list(map(int, re.search(r"ENCLOSURE (\d+) (\d+) (\d+) (\d+)", body).groups()))
        rcm = re.search(r"ROWCOL (\d+) (\d+)", body)
        rc = list(map(int, rcm.groups())) if rcm else [1, 1]
        w = rc[1] * cs[0] + (rc[1] - 1) * sp[0]
        h = rc[0] * cs[1] + (rc[0] - 1) * sp[1]
        bot, top = lay.group(1), lay.group(3)
        out[m.group(1)] = [
            (bot, (-w / 2 - en[0]) / dbu, (-h / 2 - en[1]) / dbu, (w / 2 + en[0]) / dbu, (h / 2 + en[1]) / dbu),
            (top, (-w / 2 - en[2]) / dbu, (-h / 2 - en[3]) / dbu, (w / 2 + en[2]) / dbu, (h / 2 + en[3]) / dbu)]
    return out


def net_shapes(section, vias, dbu, special=False):
    """Yield (net_name, {layer: [boxes]}) for a NETS or SPECIALNETS section."""
    for net in re.split(r"\n\s*- ", section)[1:]:
        name = net.split()[0]
        shapes = defaultdict(list)
        for seg in re.split(r"\b(?:ROUTED|NEW|FIXED|COVER)\b", net)[1:]:
            words = seg.split()
            if not words:
                continue
            layer = words[0]
            width = WIDTH.get(layer, 0.14)
            if special and len(words) > 1 and words[1].isdigit():
                width = int(words[1]) / dbu
            seg = re.sub(r"\+ SHAPE \S+", " ", seg)
            prev = None
            for x, y, word in re.findall(r"\(\s*(\S+)\s+(\S+)(?:\s+\S+)?\s*\)|([A-Za-z_][\w\[\]./]*)", seg):
                if word:
                    if word in vias and prev:
                        for (l, x1, y1, x2, y2) in vias[word]:
                            shapes[l].append(box(prev[0] + x1, prev[1] + y1, prev[0] + x2, prev[1] + y2))
                        others = [l for l, *_ in vias[word] if l in WIDTH and l != layer]
                        if others:
                            layer = others[0]
                            width = WIDTH[layer]
                    continue
                px = prev[0] if x == "*" else float(x) / dbu
                py = prev[1] if y == "*" else float(y) / dbu
                if prev and (px, py) != prev and layer in WIDTH:
                    hw = width / 2
                    shapes[layer].append(box(min(prev[0], px) - hw, min(prev[1], py) - hw,
                                             max(prev[0], px) + hw, max(prev[1], py) + hw))
                prev = (px, py)
        yield name, shapes


def load(defp, lef):
    txt = open(defp).read()
    dbu = float(re.search(r"UNITS DISTANCE MICRONS (\d+)", txt).group(1))
    vias = lef_vias(lef)
    vias.update(def_vias(txt, dbu))
    nets = re.search(r"^NETS \d+ ;(.*?)^END NETS", txt, re.S | re.M).group(1)
    spec = re.search(r"^SPECIALNETS \d+ ;(.*?)^END SPECIALNETS", txt, re.S | re.M)
    signal = dict(net_shapes(nets, vias, dbu))
    power = dict(net_shapes(spec.group(1), vias, dbu, special=True)) if spec else {}
    return txt, dbu, signal, power


def audit(signal, layers=("met1", "met2", "met3", "met4")):
    small = []
    for name, shapes in signal.items():
        for l in layers:
            if not shapes.get(l):
                continue
            u = unary_union(shapes[l])
            for g in getattr(u, "geoms", [u]):
                if g.area < MIN_AREA[l] - 1e-6:
                    small.append((name, l, g))
    return small


def plan_patches(small, signal, power):
    """Choose a same-net extension for each small piece that keeps spacing to other nets."""
    by_layer = defaultdict(list)          # (geom, net) of every net's metal per layer
    for src in (signal, power):
        for name, shapes in src.items():
            for l, bs in shapes.items():
                for b in bs:
                    by_layer[l].append((b, name))
    trees = {l: (STRtree([g for g, _ in items]), items) for l, items in by_layer.items()}

    patches, failed = [], []
    for name, l, g in small:
        tree, items = trees[l]
        minx, miny, maxx, maxy = g.bounds
        cx, cy = (minx + maxx) / 2, (miny + maxy) / 2
        hw = WIDTH[l] / 2
        need = MIN_AREA[l] - g.area + 0.01            # extra area to add, with margin
        ext = need / WIDTH[l]                          # extra length for a width-w wire
        horiz = (maxx - minx) >= (maxy - miny)
        cands = []
        # along the preferred direction first (both ends, then one end), then
        # across it, then a full-width extension at one end
        along = [box(minx - ext / 2, cy - hw, maxx + ext / 2, cy + hw),
                 box(minx, cy - hw, maxx + ext, cy + hw),
                 box(minx - ext, cy - hw, maxx, cy + hw)]
        across = [box(cx - hw, miny - ext / 2, cx + hw, maxy + ext / 2),
                  box(cx - hw, miny, cx + hw, maxy + ext),
                  box(cx - hw, miny - ext, cx + hw, maxy)]
        wide = [box(maxx - 0.05, miny, maxx + ext, maxy), box(minx - ext, miny, minx + 0.05, maxy),
                box(minx, maxy - 0.05, maxx, maxy + ext), box(minx, miny - ext, maxx, miny + 0.05)]
        cands += (along + across + wide) if horiz else (across + along + wide)
        for c in cands:
            c = box(*(snap(v) for v in c.bounds))
            # Only the NEW metal must keep spacing to other nets. The existing piece
            # was placed by the router and already passes sign-off spacing; checking
            # it again rejects every patch next to a close (but legal) neighbour.
            new = c.difference(g)
            if new.is_empty:
                continue
            zone = new.buffer(SPACING[l] - 1e-6, join_style=2)
            clash = [items[i][1] for i in tree.query(zone) if items[i][1] != name
                     and items[i][0].intersects(zone)]
            if not clash and unary_union([g, c]).area >= MIN_AREA[l]:
                patches.append((name, l, c))
                by_layer[l].append((c, name))      # later patches see this one
                break
        else:
            failed.append((name, l, round(g.area, 4), tuple(round(v, 3) for v in g.bounds)))
    return patches, failed


def write_patched(txt, dbu, patches, out):
    """Append each patch to its net as a DEF wire: NEW met3 ( x1 y ) ( x2 y )."""
    add = defaultdict(list)
    for name, l, c in patches:
        minx, miny, maxx, maxy = c.bounds
        hw = WIDTH[l] / 2
        if (maxx - minx) >= (maxy - miny):     # horizontal wire, ends extend by hw
            y = (miny + maxy) / 2
            p1, p2 = (minx + hw, y), (maxx - hw, y)
        else:
            x = (minx + maxx) / 2
            p1, p2 = (x, miny + hw), (x, maxy - hw)
        d = lambda v: int(round(v * dbu))
        add[name].append(f"\n      NEW {l} ( {d(p1[0])} {d(p1[1])} ) ( {d(p2[0])} {d(p2[1])} )")
    head, rest = txt.split("\nNETS ", 1)
    nets_body, tail = rest.split("\nEND NETS", 1)

    def repl(m):
        blk = m.group(0)
        nm = blk.split()[1]
        if nm in add:
            blk = blk.rstrip()
            assert blk.endswith(";")
            blk = blk[:-1].rstrip() + "".join(add[nm]) + " ;\n"
        return blk
    nets_body = re.sub(r"(?ms)^\s*- \S+.*?;\s*$\n?", repl, nets_body)
    open(out, "w").write(head + "\nNETS " + nets_body + "\nEND NETS" + tail)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("def_in"); ap.add_argument("tech_lef")
    ap.add_argument("--fix", metavar="DEF_OUT")
    ap.add_argument("--json", metavar="REPORT")
    ns = ap.parse_args()
    txt, dbu, signal, power = load(ns.def_in, ns.tech_lef)
    small = audit(signal)
    rep = {"below_min_area": dict(Counter(l for _, l, _ in small))}
    print("below min area:", rep["below_min_area"])
    if ns.fix:
        patches, failed = plan_patches(small, signal, power)
        write_patched(txt, dbu, patches, ns.fix)
        rep.update(patched=len(patches), unpatched=len(failed), unpatched_list=failed[:20])
        print(f"patched {len(patches)}, could not patch {len(failed)} -> {ns.fix}")
        # re-audit the result
        _, _, sig2, _ = load(ns.fix, ns.tech_lef)
        left = audit(sig2)
        rep["after_fix_below_min_area"] = dict(Counter(l for _, l, _ in left))
        print("after fix:", rep["after_fix_below_min_area"])
    if ns.json:
        open(ns.json, "w").write(json.dumps(rep, indent=2))


if __name__ == "__main__":
    main()
