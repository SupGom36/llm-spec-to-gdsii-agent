#!/usr/bin/env python3
"""rvasm.py - tiny two-pass RV32I assembler (no external toolchain needed).

Supports every RV32I instruction plus the pseudo-ops li, la, mv, nop, j, jr,
ret, call (near), beqz, bnez, not, neg and the directives .word / .org.
Output: one 32-bit hex word per line, for $readmemh.

    python3 rvasm.py prog.S -o prog.hex
"""
import re
import sys

ABI = {"zero": 0, "ra": 1, "sp": 2, "gp": 3, "tp": 4, "t0": 5, "t1": 6, "t2": 7,
       "s0": 8, "fp": 8, "s1": 9, "a0": 10, "a1": 11, "a2": 12, "a3": 13, "a4": 14,
       "a5": 15, "a6": 16, "a7": 17, "s2": 18, "s3": 19, "s4": 20, "s5": 21,
       "s6": 22, "s7": 23, "s8": 24, "s9": 25, "s10": 26, "s11": 27, "t3": 28,
       "t4": 29, "t5": 30, "t6": 31}

R = {"add": (0, 0x00), "sub": (0, 0x20), "sll": (1, 0), "slt": (2, 0), "sltu": (3, 0),
     "xor": (4, 0), "srl": (5, 0), "sra": (5, 0x20), "or": (6, 0), "and": (7, 0)}
I = {"addi": 0, "slti": 2, "sltiu": 3, "xori": 4, "ori": 6, "andi": 7}
SH = {"slli": (1, 0), "srli": (5, 0), "srai": (5, 0x20)}
LD = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
ST = {"sb": 0, "sh": 1, "sw": 2}
BR = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}


def reg(t):
    t = t.strip().lower()
    if t in ABI:
        return ABI[t]
    m = re.fullmatch(r"x(\d+)", t)
    if m and int(m.group(1)) < 32:
        return int(m.group(1))
    raise ValueError(f"bad register {t!r}")


def num(t, labels=None):
    t = t.strip()
    if labels is not None and t in labels:
        return labels[t]
    return int(t, 0)


def split_li(v):
    """Return (hi20, lo12) so that (hi20 << 12) + sext(lo12) == v (mod 2**32)."""
    v &= 0xFFFFFFFF
    lo = v & 0xFFF
    if lo & 0x800:
        lo -= 0x1000
    hi = ((v - lo) >> 12) & 0xFFFFF
    return hi, lo


def enc_r(f7, rs2, rs1, f3, rd, op):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_i(imm, rs1, f3, rd, op):
    if not -2048 <= imm <= 2047:
        raise ValueError(f"I-immediate out of range: {imm}")
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_s(imm, rs2, rs1, f3, op=0x23):
    if not -2048 <= imm <= 2047:
        raise ValueError(f"S-immediate out of range: {imm}")
    imm &= 0xFFF
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | op


def enc_b(off, rs2, rs1, f3):
    if off % 2 or not -4096 <= off <= 4094:
        raise ValueError(f"branch offset out of range: {off}")
    o = off & 0x1FFF
    return (((o >> 12) & 1) << 31) | (((o >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) | \
           (f3 << 12) | (((o >> 1) & 0xF) << 8) | (((o >> 11) & 1) << 7) | 0x63


def enc_u(imm20, rd, op):
    return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | op


def enc_j(off, rd):
    if off % 2 or not -(1 << 20) <= off < (1 << 20):
        raise ValueError(f"jump offset out of range: {off}")
    o = off & 0x1FFFFF
    return (((o >> 20) & 1) << 31) | (((o >> 1) & 0x3FF) << 21) | (((o >> 11) & 1) << 20) | \
           (((o >> 12) & 0xFF) << 12) | (rd << 7) | 0x6F


def size_of(mn, args):
    return 8 if mn in ("li", "la") else 4


def parse(src):
    lines = []
    for raw in src.splitlines():
        line = raw.split("#")[0].split("//")[0].strip()
        while line:
            m = re.match(r"([A-Za-z_.][\w.]*):\s*(.*)", line)
            if not m:
                break
            lines.append(("label", m.group(1)))
            line = m.group(2).strip()
        if line:
            parts = line.split(None, 1)
            mn = parts[0].lower()
            args = [a.strip() for a in parts[1].split(",")] if len(parts) > 1 else []
            lines.append(("insn", mn, args))
    return lines


def assemble(src):
    items = parse(src)
    labels, pc = {}, 0
    for it in items:                       # pass 1: addresses
        if it[0] == "label":
            labels[it[1]] = pc
        elif it[1] == ".org":
            pc = int(it[2][0], 0)
        elif it[1] == ".word":
            pc += 4 * len(it[2])
        else:
            pc += size_of(it[1], it[2])

    mem, pc = {}, 0
    def emit(w):
        nonlocal pc
        mem[pc] = w & 0xFFFFFFFF
        pc += 4

    for it in items:                       # pass 2: encode
        if it[0] == "label":
            continue
        _, mn, a = it
        L = labels
        if mn == ".org":
            pc = int(a[0], 0)
        elif mn == ".word":
            for v in a:
                emit(num(v, L))
        elif mn in R:
            f3, f7 = R[mn]; emit(enc_r(f7, reg(a[2]), reg(a[1]), f3, reg(a[0]), 0x33))
        elif mn in I:
            emit(enc_i(num(a[2], L), reg(a[1]), I[mn], reg(a[0]), 0x13))
        elif mn in SH:
            f3, f7 = SH[mn]; emit(enc_r(f7, num(a[2]) & 31, reg(a[1]), f3, reg(a[0]), 0x13))
        elif mn in LD:
            m = re.fullmatch(r"(.+)\((.+)\)", a[1])
            emit(enc_i(num(m.group(1) or "0", L), reg(m.group(2)), LD[mn], reg(a[0]), 0x03))
        elif mn in ST:
            m = re.fullmatch(r"(.+)\((.+)\)", a[1])
            emit(enc_s(num(m.group(1) or "0", L), reg(a[0]), reg(m.group(2)), ST[mn]))
        elif mn in BR:
            emit(enc_b(num(a[2], L) - pc, reg(a[1]), reg(a[0]), BR[mn]))
        elif mn in ("beqz", "bnez"):
            emit(enc_b(num(a[1], L) - pc, 0, reg(a[0]), 0 if mn == "beqz" else 1))
        elif mn == "lui":
            emit(enc_u(num(a[1], L), reg(a[0]), 0x37))
        elif mn == "auipc":
            emit(enc_u(num(a[1], L), reg(a[0]), 0x17))
        elif mn == "jal":
            rd, tgt = (reg(a[0]), a[1]) if len(a) == 2 else (1, a[0])
            emit(enc_j(num(tgt, L) - pc, rd))
        elif mn in ("j", "call"):
            emit(enc_j(num(a[0], L) - pc, 0 if mn == "j" else 1))
        elif mn == "jalr":
            if len(a) == 1:
                emit(enc_i(0, reg(a[0]), 0, 1, 0x67))
            else:
                m = re.fullmatch(r"(.*)\((.+)\)", a[1]) if len(a) == 2 else None
                if m:
                    emit(enc_i(num(m.group(1) or "0", L), reg(m.group(2)), 0, reg(a[0]), 0x67))
                else:
                    emit(enc_i(num(a[2], L), reg(a[1]), 0, reg(a[0]), 0x67))
        elif mn == "jr":
            emit(enc_i(0, reg(a[0]), 0, 0, 0x67))
        elif mn == "ret":
            emit(enc_i(0, 1, 0, 0, 0x67))
        elif mn in ("li", "la"):            # always 2 words: lui + addi
            hi, lo = split_li(num(a[1], L))
            emit(enc_u(hi, reg(a[0]), 0x37))
            emit(enc_i(lo, reg(a[0]), 0, reg(a[0]), 0x13))
        elif mn == "mv":
            emit(enc_i(0, reg(a[1]), 0, reg(a[0]), 0x13))
        elif mn == "not":
            emit(enc_i(-1, reg(a[1]), 4, reg(a[0]), 0x13))
        elif mn == "neg":
            emit(enc_r(0x20, reg(a[1]), 0, 0, reg(a[0]), 0x33))
        elif mn == "nop":
            emit(0x00000013)
        elif mn == "fence":
            emit(0x0FF0000F)
        elif mn == "ecall":
            emit(0x00000073)
        elif mn == "ebreak":
            emit(0x00100073)
        else:
            raise ValueError(f"unknown mnemonic {mn!r}")
    return mem, labels


def to_hex(mem, words=None):
    top = max(mem) // 4 + 1 if mem else 0
    words = words or top
    return "\n".join(f"{mem.get(4 * i, 0):08x}" for i in range(words)) + "\n"


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("src"); ap.add_argument("-o", "--out", required=True)
    ns = ap.parse_args()
    mem, labels = assemble(open(ns.src).read())
    open(ns.out, "w").write(to_hex(mem))
    print(f"{ns.src}: {len(mem)} words -> {ns.out}")
