#!/usr/bin/env python3
"""gen_tests.py - generate a self-checking RV32I test program.

Every expected value is computed here by a Python reference model, so the
test checks the RTL against an independent model rather than hand-typed
numbers. Convention (riscv-tests style): the program writes to TOHOST
(0x0000_4000): 1 = pass, (n << 1) | 1 = test n failed. Then it executes
EBREAK, which raises `trap` and halts the core.

    python3 gen_tests.py -o tests.S && python3 rvasm.py tests.S -o tests.hex
"""
import argparse
import random

M = 0xFFFFFFFF
TOHOST = 0x4000      # just past the 16 KiB RAM; the testbench snoops it
DATA = 0x3C00          # scratch data area for load/store tests


def s32(x):
    x &= M
    return x - (1 << 32) if x & 0x80000000 else x


REF = {
    "add":  lambda a, b: a + b,
    "sub":  lambda a, b: a - b,
    "sll":  lambda a, b: a << (b & 31),
    "slt":  lambda a, b: int(s32(a) < s32(b)),
    "sltu": lambda a, b: int((a & M) < (b & M)),
    "xor":  lambda a, b: a ^ b,
    "srl":  lambda a, b: (a & M) >> (b & 31),
    "sra":  lambda a, b: s32(a) >> (b & 31),
    "or":   lambda a, b: a | b,
    "and":  lambda a, b: a & b,
}
IMM = {"addi": "add", "slti": "slt", "sltiu": "sltu", "xori": "xor", "ori": "or",
       "andi": "and", "slli": "sll", "srli": "srl", "srai": "sra"}
BR = {"beq": lambda a, b: a == b, "bne": lambda a, b: a != b,
      "blt": lambda a, b: s32(a) < s32(b), "bge": lambda a, b: s32(a) >= s32(b),
      "bltu": lambda a, b: (a & M) < (b & M), "bgeu": lambda a, b: (a & M) >= (b & M)}

EDGE = [0, 1, 2, 0x7FFFFFFF, 0x80000000, 0xFFFFFFFF, 0x12345678, 0xDEADBEEF, 31, 32]


class Gen:
    def __init__(self):
        self.lines, self.n = [], 0

    def emit(self, s):
        self.lines.append(s)

    def check(self, reg, expected, comment):
        self.n += 1
        self.emit(f"    # test {self.n}: {comment}")
        self.emit(f"    li   t6, {expected & M:#x}")
        self.emit(f"    li   gp, {self.n}")
        self.emit(f"    beq  {reg}, t6, ok_{self.n}")   # branches reach only +-4 KiB,
        self.emit("    j    fail")                       # so jump to fail via JAL
        self.emit(f"ok_{self.n}:")


def build(seed=1, n_random=40):
    rnd = random.Random(seed)
    g = Gen()
    g.emit("_start:")

    # register-register ALU ops
    pairs = [(a, b) for a in EDGE[:6] for b in EDGE[:6]][::3]
    pairs += [(rnd.getrandbits(32), rnd.getrandbits(32)) for _ in range(n_random)]
    for op, f in REF.items():
        for a, b in pairs[:: max(1, len(pairs) // 12)]:
            g.emit(f"    li   a0, {a:#x}")
            g.emit(f"    li   a1, {b:#x}")
            g.emit(f"    {op:<4} a2, a0, a1")
            g.check("a2", f(a, b), f"{op} {a:#x}, {b:#x}")

    # immediate ALU ops (12-bit signed immediates, 5-bit shamt)
    for op, base in IMM.items():
        for _ in range(6):
            a = rnd.choice(EDGE + [rnd.getrandbits(32)])
            imm = rnd.randint(0, 31) if op in ("slli", "srli", "srai") else rnd.randint(-2048, 2047)
            g.emit(f"    li   a0, {a:#x}")
            g.emit(f"    {op:<5} a2, a0, {imm}")
            g.check("a2", REF[base](a, imm & M), f"{op} {a:#x}, {imm}")

    # x0 must stay zero
    g.emit("    addi x0, x0, 123")
    g.check("x0", 0, "x0 is hard-wired to zero")

    # LUI / AUIPC
    g.emit("    lui  a2, 0xABCDE")
    g.check("a2", 0xABCDE000, "lui")
    g.emit("auipc_here:")
    g.emit("    auipc a2, 0x1")
    g.emit("    la   a3, auipc_here")
    g.emit("    sub  a2, a2, a3")
    g.check("a2", 0x1000, "auipc = pc + (imm << 12)")

    # branches: each taken / not-taken outcome is predicted by the model
    for op, f in BR.items():
        for a, b in [(5, 5), (5, 7), (0xFFFFFFFF, 1), (1, 0xFFFFFFFF), (0x80000000, 0x7FFFFFFF)]:
            g.n += 1
            lab = f"br_{g.n}"
            taken = f(a, b)
            g.emit(f"    # test {g.n}: {op} {a:#x}, {b:#x} -> {'taken' if taken else 'not taken'}")
            g.emit(f"    li   gp, {g.n}")
            g.emit(f"    li   a0, {a:#x}")
            g.emit(f"    li   a1, {b:#x}")
            g.emit(f"    {op:<4} a0, a1, {lab}")
            g.emit("    j    fail" if taken else f"    j    {lab}_ok")
            g.emit(f"{lab}:")
            g.emit("    j    fail" if not taken else f"    j    {lab}_ok")
            g.emit(f"{lab}_ok:")

    # JAL / JALR: link value and target
    g.emit("    jal  ra, jal_tgt")
    g.emit("jal_ret:")
    g.emit("    j    fail")
    g.emit("jal_tgt:")
    g.emit("    la   a3, jal_ret")
    g.emit("    sub  a2, ra, a3")
    g.check("a2", 0, "jal links pc+4")
    g.emit("    la   a4, jalr_tgt")
    g.emit("    jalr ra, 1(a4)")          # bit 0 must be cleared by the core
    g.emit("jalr_ret:")
    g.emit("    j    fail")
    g.emit("jalr_tgt:")
    g.emit("    la   a3, jalr_ret")
    g.emit("    sub  a2, ra, a3")
    g.check("a2", 0, "jalr links pc+4 and clears target bit 0")

    # loads / stores: byte, half, word, sign/zero extension
    word = 0x81F27354
    mem = bytearray(word.to_bytes(4, "little"))
    g.emit(f"    li   s0, {DATA:#x}")
    g.emit(f"    li   a0, {word:#x}")
    g.emit("    sw   a0, 0(s0)")
    g.emit("    lw   a2, 0(s0)")
    g.check("a2", word, "sw/lw")
    for k in range(4):
        b = mem[k]
        g.emit(f"    lb   a2, {k}(s0)")
        g.check("a2", s32(b - 256 if b & 0x80 else b), f"lb offset {k}")
        g.emit(f"    lbu  a2, {k}(s0)")
        g.check("a2", b, f"lbu offset {k}")
    for k in (0, 2):
        h = int.from_bytes(mem[k:k + 2], "little")
        g.emit(f"    lh   a2, {k}(s0)")
        g.check("a2", h - 65536 if h & 0x8000 else h, f"lh offset {k}")
        g.emit(f"    lhu  a2, {k}(s0)")
        g.check("a2", h, f"lhu offset {k}")
    # partial stores
    g.emit("    li   a0, 0xAA")
    g.emit("    sb   a0, 1(s0)")
    mem[1] = 0xAA
    g.emit("    li   a0, 0xBEEF")
    g.emit("    sh   a0, 2(s0)")
    mem[2:4] = (0xBEEF).to_bytes(2, "little")
    g.emit("    lw   a2, 0(s0)")
    g.check("a2", int.from_bytes(mem, "little"), "sb/sh merge into word")
    g.emit("    sw   a0, -4(s0)")
    g.emit("    lw   a2, -4(s0)")
    g.check("a2", 0xBEEF, "negative store/load offset")

    # a small real program: bubble sort 8 words, then checksum
    vals = [rnd.getrandbits(16) for _ in range(8)]
    g.emit(f"    li   s0, {DATA + 0x40:#x}")
    for k, v in enumerate(vals):
        g.emit(f"    li   a0, {v}")
        g.emit(f"    sw   a0, {4 * k}(s0)")
    g.emit("    li   s1, 8                # n")
    g.emit("sort_outer:")
    g.emit("    addi s1, s1, -1")
    g.emit("    beqz s1, sort_done")
    g.emit("    mv   t0, s0")
    g.emit("    mv   t1, s1")
    g.emit("sort_inner:")
    g.emit("    lw   t2, 0(t0)")
    g.emit("    lw   t3, 4(t0)")
    g.emit("    bgeu t3, t2, no_swap")
    g.emit("    sw   t3, 0(t0)")
    g.emit("    sw   t2, 4(t0)")
    g.emit("no_swap:")
    g.emit("    addi t0, t0, 4")
    g.emit("    addi t1, t1, -1")
    g.emit("    bnez t1, sort_inner")
    g.emit("    j    sort_outer")
    g.emit("sort_done:")
    # weighted checksum sum(i * v_i) of the sorted array, no MUL in RV32I
    g.emit("    li   a2, 0")
    g.emit("    li   t1, 0")
    g.emit("    mv   t0, s0")
    g.emit("ck_loop:")
    g.emit("    lw   t2, 0(t0)")
    g.emit("    mv   t3, t1")
    g.emit("ck_mul:")
    g.emit("    beqz t3, ck_next")
    g.emit("    add  a2, a2, t2")
    g.emit("    addi t3, t3, -1")
    g.emit("    j    ck_mul")
    g.emit("ck_next:")
    g.emit("    addi t0, t0, 4")
    g.emit("    addi t1, t1, 1")
    g.emit("    li   t4, 8")
    g.emit("    bne  t1, t4, ck_loop")
    g.check("a2", sum(i * v for i, v in enumerate(sorted(vals))), "bubble sort + weighted checksum")

    # pass / fail epilogue
    g.emit("pass:")
    g.emit(f"    li   t0, {TOHOST:#x}")
    g.emit("    li   t1, 1")
    g.emit("    sw   t1, 0(t0)")
    g.emit("    ebreak")
    g.emit("fail:")
    g.emit(f"    li   t0, {TOHOST:#x}")
    g.emit("    slli t1, gp, 1")
    g.emit("    ori  t1, t1, 1")
    g.emit("    sw   t1, 0(t0)")
    g.emit("    ebreak")
    return "\n".join(g.lines) + "\n", g.n


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("-o", "--out", default="tests.S")
    ap.add_argument("--seed", type=int, default=1)
    ns = ap.parse_args()
    src, n = build(ns.seed)
    open(ns.out, "w").write(src)
    print(f"{ns.out}: {n} self-checking tests")
