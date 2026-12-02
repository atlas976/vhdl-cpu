#!/usr/bin/env python3
"""
Runs all .asm test files in tb/ one after another in the behavioral CPU.

For each asm file:
  1. swaps the init_memory(...) path in src/RISCV.vhd,
  2. re-analyzes and simulates with nvc,
  3. classifies the result.

Files listed in EXPECT_FAIL are expected to abort at init (negative tests).
The original RISCV.vhd is restored afterwards, even on error.
"""

import pathlib
import re
import shutil
import subprocess
import sys

# --------------------------------------------------------------------------
# Configuration
# --------------------------------------------------------------------------

BASE     = pathlib.Path(__file__).resolve().parent          # repo root (vhdl-cpu)
PROJECT  = BASE / "riscv-functional-behavioral-cpu"
SRC      = PROJECT / "src"
TB       = PROJECT / "tb"
RISCV    = SRC / "RISCV.vhd"

# Source files in analysis order (packages first, top level last).
SOURCES = [
    SRC / "temp" / "defs_pack_temp.vhd",
    SRC / "constants_pack.vhd",
    SRC / "temp" / "mnemonic_pack_temp.vhd",
    SRC / "inst_encoding_pack.vhd",
    SRC / "inst_execute_pack.vhd",
    SRC / "tracer_pack.vhd",
    SRC / "mem_pack.vhd",
    SRC / "RISCV.vhd",
]

# asm files that are EXPECTED to abort at init (paths relative to tb/):
EXPECT_FAIL = {
    "address_space/test_addr_negative.asm",
    "address_space/test_addr_out_of_range.asm",
    "memory/test_neg_out_of_range.asm",
    "negative/test_neg_misaligned_lw.asm",
    "negative/test_neg_misaligned_sh.asm",
    "negative/test_neg_illegal_opcode.asm",
    "negative/test_neg_unknown_mnemonic.asm",
    "negative/test_neg_nop.asm",
    "negative/test_neg_val_in_instr.asm",
}

# Expected trace.txt lines per test (regex, MULTILINE). Plain strings must
# occur at least once; (pattern, count) tuples must occur >= count times.
#
# Trace line format (from tracer_pack.vhd), full 32-bit columns:
#   PPPPP | MMMMMM | R1 | R2 | IMM | RD
#   - mnemonic field is 6 chars, space padded, so e.g. "AUIPC " + " | "
#     gives TWO spaces -> always match the pipe with \s*\|
#   - R1 = full 32-bit reg(rs1) as 8 hex digits, printed BEFORE execution
#   - R2 = full 32-bit reg(rs2); for I-type/load/JAL/JALR ops the encoded
#     rs2 field is x00 (hardwired zero -> 00000000)
#   - IMM = int_to_hex(imm, 5) using mod: negative immediates appear as
#     5-digit two's complement (e.g. -8 -> "FFFF8")
#   - RD = full 32-bit reg(rd) AFTER execution; stores print the stored
#     value reg(rs2) in this column
EXPECT = {
    "address_space/test_addr_e2e.asm": [
        r"^0000 \| AUIPC\s*\| 00000000 \| 00000000 \| 0F000 \| 0000F000",
        r"^0004 \| LW\s*\| 0000F000 \| 00000000 \| 00000 \| 00001234",
        r"^0008 \| LW\s*\| 0000F000 \| 00000000 \| 00004 \| 00ABCDEF",
        r"^000C \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "address_space/test_addr_boundary.asm": [
        r"^0000 \| JAL\s*\| 00000000 \| 00000000 \| 08000 \| 00000000",
        r"^8000 \| JAL\s*\| 00000000 \| 00000000 \| F8004 \| 00008004",
        r"^0004 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "address_space/test_addr_gap.asm": [
        r"^0000 \| JAL\s*\| 00000000 \| 00000000 \| 00008 \| 00000004",
        r"^0008 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "address_space/test_addr_lastword.asm": [
        r"^0000 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "alu_imm/test_addi.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^0004 \| ADDI\s*\| 00000000 \| 00000000 \| FFFFF \| FFFFFFFF",
        r"^0008 \| ADDI\s*\| FFFFFFFF \| 00000000 \| 00001 \| 00000000",
        r"^000C \| ADDI\s*\| 00000000 \| 00000000 \| 007FF \| 000007FF",
        r"^0010 \| ADDI\s*\| 00000000 \| 00000000 \| FF800 \| FFFFF800",
        r"^0014 \| ADDI\s*\| FFFFF800 \| 00000000 \| FF800 \| FFFFF000",
        r"^0018 \| ADDI\s*\| 00000001 \| 00000000 \| FFFE9 \| FFFFFFEA",
        r"^001C \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "alu_imm/test_slti.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| FFFFF \| FFFFFFFF",
        r"^0004 \| LUI\s*\| 00000000 \| 00000000 \| 00000 \| 80000000",
        r"^000C \| SLTI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^0010 \| SLTI\s*\| FFFFFFFF \| 00000000 \| 00000 \| 00000001",
        r"^0014 \| SLTI\s*\| FFFFFFFF \| 00000000 \| FFFFF \| 00000000",
        r"^0018 \| SLTI\s*\| 80000000 \| 00000000 \| 00000 \| 00000001",
        r"^001C \| SLTI\s*\| 80000000 \| 00000000 \| FFFFF \| 00000001",
        r"^0020 \| SLTI\s*\| 00000000 \| 00000000 \| FFFFF \| 00000000",
        r"^0024 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "alu/test_alu.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^0004 \| SLLI\s*\| 00000001 \| 00000000 \| 0001F \| 80000000",
        r"^0008 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^000C \| ADD\s*\| 80000000 \| 00000001 \| 00000 \| 80000001",
        r"^0010 \| SUB\s*\| 80000000 \| 00000001 \| 00000 \| 7FFFFFFF",
        r"^0014 \| SUB\s*\| 00000001 \| 80000000 \| 00000 \| 80000001",
        r"^0018 \| ADDI\s*\| 00000000 \| 00000000 \| FFFFF \| FFFFFFFF",
        r"^001C \| AND\s*\| 80000000 \| FFFFFFFF \| 00000 \| 80000000",
        r"^0020 \| OR\s*\| 00000001 \| FFFFFFFF \| 00000 \| FFFFFFFF",
        r"^0024 \| XOR\s*\| FFFFFFFF \| FFFFFFFF \| 00000 \| 00000000",
        r"^0028 \| XORI\s*\| FFFFFFFF \| 00000000 \| 000F0 \| FFFFFF0F",
        r"^002C \| ORI\s*\| 00000000 \| 00000000 \| 0000F \| 0000000F",
        r"^0030 \| ANDI\s*\| FFFFFFFF \| 00000000 \| 000F0 \| 000000F0",
        r"^0034 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "alu/test_registers.asm": [
        r"^0008 \| ADD\s*\| 0000001F \| 0000001E \| 00000 \| 0000003D",
        r"^0014 \| ADD\s*\| 00000000 \| 00000007 \| 00000 \| 00000007",
        r"^0018 \| SLT\s*\| 00000000 \| 00000007 \| 00000 \| 00000001",
    ],
    # every register written via its ABI alias (value = register number),
    # then read back via its numeric name -> both name tables must agree
    "alu/test_reg_names.asm": [
        # readback of x00 encodes as canonical NOP (ADDI zero zero #00000)
        r"^0080 \| NOP\s*\| 00000000 \| 00000000 \| 00000 \| 00000000",
        r"^0084 \| ADDI\s*\| 00000001 \| 00000000 \| 00000 \| 00000000",
        r"^0088 \| ADDI\s*\| 00000002 \| 00000000 \| 00000 \| 00000000",
        r"^008C \| ADDI\s*\| 00000003 \| 00000000 \| 00000 \| 00000000",
        r"^0090 \| ADDI\s*\| 00000004 \| 00000000 \| 00000 \| 00000000",
        r"^0094 \| ADDI\s*\| 00000005 \| 00000000 \| 00000 \| 00000000",
        r"^0098 \| ADDI\s*\| 00000006 \| 00000000 \| 00000 \| 00000000",
        r"^009C \| ADDI\s*\| 00000007 \| 00000000 \| 00000 \| 00000000",
        r"^00A0 \| ADDI\s*\| 00000008 \| 00000000 \| 00000 \| 00000000",
        r"^00A4 \| ADDI\s*\| 00000009 \| 00000000 \| 00000 \| 00000000",
        r"^00A8 \| ADDI\s*\| 0000000A \| 00000000 \| 00000 \| 00000000",
        r"^00AC \| ADDI\s*\| 0000000B \| 00000000 \| 00000 \| 00000000",
        r"^00B0 \| ADDI\s*\| 0000000C \| 00000000 \| 00000 \| 00000000",
        r"^00B4 \| ADDI\s*\| 0000000D \| 00000000 \| 00000 \| 00000000",
        r"^00B8 \| ADDI\s*\| 0000000E \| 00000000 \| 00000 \| 00000000",
        r"^00BC \| ADDI\s*\| 0000000F \| 00000000 \| 00000 \| 00000000",
        r"^00C0 \| ADDI\s*\| 00000010 \| 00000000 \| 00000 \| 00000000",
        r"^00C4 \| ADDI\s*\| 00000011 \| 00000000 \| 00000 \| 00000000",
        r"^00C8 \| ADDI\s*\| 00000012 \| 00000000 \| 00000 \| 00000000",
        r"^00CC \| ADDI\s*\| 00000013 \| 00000000 \| 00000 \| 00000000",
        r"^00D0 \| ADDI\s*\| 00000014 \| 00000000 \| 00000 \| 00000000",
        r"^00D4 \| ADDI\s*\| 00000015 \| 00000000 \| 00000 \| 00000000",
        r"^00D8 \| ADDI\s*\| 00000016 \| 00000000 \| 00000 \| 00000000",
        r"^00DC \| ADDI\s*\| 00000017 \| 00000000 \| 00000 \| 00000000",
        r"^00E0 \| ADDI\s*\| 00000018 \| 00000000 \| 00000 \| 00000000",
        r"^00E4 \| ADDI\s*\| 00000019 \| 00000000 \| 00000 \| 00000000",
        r"^00E8 \| ADDI\s*\| 0000001A \| 00000000 \| 00000 \| 00000000",
        r"^00EC \| ADDI\s*\| 0000001B \| 00000000 \| 00000 \| 00000000",
        r"^00F0 \| ADDI\s*\| 0000001C \| 00000000 \| 00000 \| 00000000",
        r"^00F4 \| ADDI\s*\| 0000001D \| 00000000 \| 00000 \| 00000000",
        r"^00F8 \| ADDI\s*\| 0000001E \| 00000000 \| 00000 \| 00000000",
        r"^00FC \| ADDI\s*\| 0000001F \| 00000000 \| 00000 \| 00000000",
        r"^0100 \| ADDI\s*\| 00000008 \| 00000000 \| 00000 \| 00000000",
        r"^0104 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "compare/test_compare.asm": [
        r"^0004 \| SLT\s*\| FFFFFFFF \| 00000000 \| 00000 \| 00000001",
        r"^0008 \| SLT\s*\| 00000000 \| FFFFFFFF \| 00000 \| 00000000",
        r"^000C \| SLTU\s*\| FFFFFFFF \| 00000000 \| 00000 \| 00000000",
        r"^0010 \| SLTU\s*\| 00000000 \| FFFFFFFF \| 00000 \| 00000001",
        r"^0014 \| SLTI\s*\| FFFFFFFF \| 00000000 \| 00000 \| 00000001",
        r"^0018 \| SLTIU\s*\| 00000000 \| 00000000 \| FFFFF \| 00000001",
        r"^001C \| ADDI\s*\| 00000000 \| 00000000 \| 007FF \| 000007FF",
        r"^0020 \| SLT\s*\| 000007FF \| FFFFFFFF \| 00000 \| 00000000",
        r"^0024 \| SLTU\s*\| 000007FF \| FFFFFFFF \| 00000 \| 00000001",
        r"^0028 \| SLT\s*\| FFFFFFFF \| FFFFFFFF \| 00000 \| 00000000",
        r"^002C \| SLTU\s*\| FFFFFFFF \| FFFFFFFF \| 00000 \| 00000000",
    ],
    "shifts/test_shifts.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| FFFF0 \| FFFFFFF0",
        r"^0004 \| ADDI\s*\| 00000000 \| 00000000 \| 0001F \| 0000001F",
        r"^0008 \| SRA\s*\| FFFFFFF0 \| 0000001F \| 00000 \| FFFFFFFF",
        r"^000C \| SRL\s*\| FFFFFFF0 \| 0000001F \| 00000 \| 00000001",
        r"^0010 \| SRAI\s*\| FFFFFFF0 \| 00000000 \| 00004 \| FFFFFFFF",
        r"^0014 \| SRLI\s*\| FFFFFFF0 \| 00000000 \| 00004 \| 0FFFFFFF",
        r"^001C \| SLLI\s*\| 00000001 \| 00000000 \| 0001F \| 80000000",
        r"^0020 \| SRAI\s*\| 80000000 \| 00000000 \| 0001F \| FFFFFFFF",
        r"^0024 \| SRLI\s*\| 80000000 \| 00000000 \| 0001F \| 00000001",
        r"^0028 \| SLL\s*\| FFFFFFF0 \| 0000001F \| 00000 \| 00000000",
        r"^002C \| SLLI\s*\| FFFFFFF0 \| 00000000 \| 00000 \| FFFFFFF0",
        r"^0030 \| SRLI\s*\| 80000000 \| 00000000 \| 00000 \| 80000000",
        r"^0034 \| SRAI\s*\| 80000000 \| 00000000 \| 00000 \| 80000000",
        r"^0038 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "shifts/test_shift_mask.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 000FF \| 000000FF",
        r"^0004 \| ADDI\s*\| 00000000 \| 00000000 \| 00020 \| 00000020",
        r"^0008 \| SRL\s*\| 000000FF \| 00000020 \| 00000 \| 000000FF",
        r"^000C \| ADDI\s*\| 00000000 \| 00000000 \| 00021 \| 00000021",
        r"^0010 \| SRL\s*\| 000000FF \| 00000021 \| 00000 \| 0000007F",
        r"^0014 \| SLL\s*\| 000000FF \| 00000020 \| 00000 \| 000000FF",
        r"^0018 \| SRA\s*\| 000000FF \| 00000020 \| 00000 \| 000000FF",
        r"^001C \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "memory/test_memory.asm": [
        r"^0000 \| AUIPC\s*\| 00000000 \| 00000000 \| 0F000 \| 0000F000",
        r"^0004 \| LB\s*\| 0000F000 \| 00000000 \| 00000 \| FFFFFFEF",
        r"^0008 \| LBU\s*\| 0000F000 \| 00000000 \| 00000 \| 000000EF",
        r"^000C \| LH\s*\| 0000F000 \| 00000000 \| 00000 \| FFFFCDEF",
        r"^0010 \| LHU\s*\| 0000F000 \| 00000000 \| 00000 \| 0000CDEF",
        r"^0014 \| LW\s*\| 0000F000 \| 00000000 \| 00000 \| 00ABCDEF",
        r"^0018 \| LB\s*\| 0000F000 \| 00000000 \| 00003 \| 00000000",
        r"^001C \| LH\s*\| 0000F000 \| 00000000 \| 00002 \| 000000AB",
        r"^0020 \| SB\s*\| 0000F000 \| 000000EF \| 00004 \| 000000EF",
        r"^0024 \| LW\s*\| 0000F000 \| 00000000 \| 00004 \| 000000EF",
        r"^0028 \| SH\s*\| 0000F000 \| 0000CDEF \| 00008 \| 0000CDEF",
        r"^002C \| LW\s*\| 0000F000 \| 00000000 \| 00008 \| 0002CDEF",
        r"^0030 \| SW\s*\| 0000F000 \| 00ABCDEF \| 0000C \| 00ABCDEF",
        r"^0034 \| LW\s*\| 0000F000 \| 00000000 \| 0000C \| 00ABCDEF",
        r"^0038 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "memory/test_imm_range.asm": [
        r"^0000 \| AUIPC\s*\| 00000000 \| 00000000 \| 0E000 \| 0000E000",
        r"^0004 \| LW\s*\| 0000E000 \| 00000000 \| 007FC \| 00ABCDEF",
        r"^0008 \| LUI\s*\| 00000000 \| 00000000 \| 0F000 \| 0000F000",
        r"^000C \| LW\s*\| 0000F000 \| 00000000 \| FF800 \| 00ABCDEF",
        r"^0010 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "memory/test_negative_half.asm": [
        r"^000C \| LH\s*\| 0000F000 \| 00000000 \| 00002 \| FFFF8000",
        r"^0010 \| LHU\s*\| 0000F000 \| 00000000 \| 00002 \| 00008000",
        r"^0014 \| LB\s*\| 0000F000 \| 00000000 \| 00003 \| FFFFFF80",
        r"^0018 \| LBU\s*\| 0000F000 \| 00000000 \| 00003 \| 00000080",
    ],
    "memory/test_lanes.asm": [
        r"^0000 \| AUIPC\s*\| 00000000 \| 00000000 \| 0F000 \| 0000F000",
        r"^0004 \| ADDI\s*\| 00000000 \| 00000000 \| 000AB \| 000000AB",
        r"^0008 \| SB\s*\| 0000F000 \| 000000AB \| 00001 \| 000000AB",
        r"^000C \| LB\s*\| 0000F000 \| 00000000 \| 00001 \| FFFFFFAB",
        r"^0010 \| LBU\s*\| 0000F000 \| 00000000 \| 00001 \| 000000AB",
        r"^0014 \| SB\s*\| 0000F000 \| 000000AB \| 00002 \| 000000AB",
        r"^0018 \| LB\s*\| 0000F000 \| 00000000 \| 00002 \| FFFFFFAB",
        r"^001C \| SB\s*\| 0000F000 \| 000000AB \| 00003 \| 000000AB",
        r"^0020 \| LBU\s*\| 0000F000 \| 00000000 \| 00003 \| 000000AB",
        r"^0024 \| SH\s*\| 0000F000 \| 000000AB \| 00002 \| 000000AB",
        r"^0028 \| LH\s*\| 0000F000 \| 00000000 \| 00002 \| 000000AB",
        r"^002C \| LHU\s*\| 0000F000 \| 00000000 \| 00002 \| 000000AB",
        r"^0030 \| SW\s*\| 0000F000 \| 000000AB \| 00004 \| 000000AB",
        r"^0034 \| LW\s*\| 0000F000 \| 00000000 \| 00004 \| 000000AB",
        r"^0038 \| LB\s*\| 0000F000 \| 00000000 \| 00005 \| 00000000",
        r"^003C \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "branches/test_branches.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^0004 \| BEQ\s*\| 00000000 \| 00000000 \| 00010 \| 00000000",
        r"^0054 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "branches/test_branch_loop.asm": [
        (r"^0008 \| ADDI\s*\| 0000000[012] \| 00000000 \| 00001 \| 0000000[123]", 3),
        (r"^000C \| ADDI\s*\| 0000000[123] \| 00000000 \| FFFFF \| 0000000[210]", 3),
        (r"^0010 \| BNE\s*\| 0000000[210] \| 00000000 \| FFFF8 \| 00000000", 3),
        r"^0014 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "branches/test_branch_signed.asm": [
        r"^0008 \| BLT\s*\| FFFFFFFF \| 00000001 \| 0000C \| 00000000",
        r"^0014 \| BLTU\s*\| FFFFFFFF \| 00000001 \| 0000C \| 00000000",
        r"^001C \| BGE\s*\| 00000001 \| FFFFFFFF \| 0000C \| 00000000",
        r"^0028 \| BGEU\s*\| 00000001 \| FFFFFFFF \| 0000C \| 00000000",
        r"^0018 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^002C \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
    ],
    "branches/test_branch_range.asm": [
        r"^0000 \| BEQ\s*\| 00000000 \| 00000000 \| 00FFC \| 00000000",
        r"^0FFC \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "branches/test_branch_backward_max.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000001",
        r"^0004 \| JAL\s*\| 00000000 \| 00000000 \| 01004 \| 00000008",
        r"^1008 \| BNE\s*\| 00000001 \| 00000000 \| FF000 \| 00000000",
        r"^0008 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jal.asm": [
        r"^0000 \| LB\s*\| 00000000 \| 00000000 \| 00004 \| 00000013",
        r"^0008 \| JAL\s*\| 00000000 \| 00000000 \| 00004 \| 0000000C",
        r"^0024 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jalr_lsb.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00011 \| 00000011",
        r"^0004 \| JALR\s*\| 00000011 \| 00000000 \| 00000 \| 00000008",
        r"^0010 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jalr_imm.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00000 \| 00000000",
        r"^0004 \| JALR\s*\| 00000000 \| 00000000 \| 00010 \| 00000008",
        r"^0010 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jalr_neg.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00010 \| 00000010",
        r"^0004 \| JALR\s*\| 00000010 \| 00000000 \| FFFF8 \| 00000008",
        r"^0008 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jal_backward.asm": [
        r"^0000 \| JAL\s*\| 00000000 \| 00000000 \| 0000C \| 00000004",
        r"^000C \| JAL\s*\| 00000000 \| 00000000 \| FFFF8 \| 00000010",
        r"^0004 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_jalr_odd_imm.asm": [
        r"^0004 \| JALR\s*\| 00000000 \| 00000000 \| 00011 \| 00000008",
        r"^0010 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    # RV32I: JALR must compute the target from the OLD rs1 value when rd = rs1
    # (target 0010, not 0008).
    "jumps/test_jalr_rd_rs1.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00010 \| 00000010",
        r"^0004 \| JALR\s*\| 00000010 \| 00000000 \| 00000 \| 00000008",
        r"^0010 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_call_ret.asm": [
        r"^0000 \| JAL\s*\| 00000000 \| 00000000 \| 00008 \| 00000004",
        r"^0008 \| JALR\s*\| 00000004 \| 00000000 \| 00000 \| 00000000",
        r"^0004 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "jumps/test_x0_hardwired.asm": [
        r"^0000 \| ADDI\s*\| 00000000 \| 00000000 \| 00001 \| 00000000",
        r"^0004 \| JAL\s*\| 00000000 \| 00000000 \| 00008 \| 00000000",
        r"^000C \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "upper/test_upper.asm": [
        r"^0000 \| LUI\s*\| 00000000 \| 00000000 \| F0000 \| 7FFF0000",
        r"^0004 \| LUI\s*\| 00000000 \| 00000000 \| FF000 \| FFFFF000",
        r"^0008 \| LUI\s*\| 00000000 \| 00000000 \| 01000 \| 00001000",
        r"^000C \| AUIPC\s*\| 00000000 \| 00000000 \| 01000 \| 0000100C",
        r"^0010 \| JAL\s*\| 00000000 \| 00000000 \| 00FF0 \| 00000000",
        r"^1000 \| AUIPC\s*\| 00000000 \| 00000000 \| FF000 \| 00000000",
        r"^1004 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "integration/test_program.asm": [
        r"^0078 \| BNE\s*\| 00000005 \| 00000000 \| 0000C \| 00000000",
        r"^0088 \| BGEU\s*\| 00000005 \| 00000000 \| 0000C \| 00000000",
        r"^0094 \| NOP\s*\| 00000000 \| 00000000 \| 00000 \| 00000000",
        r"^0098 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "integration/test_selfmod.asm": [
        r"^000C \| SW\s*\| 00000010 \| 00500193 \| 00000 \| 00500193",
        r"^0010 \| ADDI\s*\| 00000000 \| 00000000 \| 00005 \| 00000005",
        r"^0014 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
    "integration/test_sort.asm": [
        (r"^0028 \| BEQ\s*\| 0000000[01] \| 00000000 \| 0000C \| 00000000", 9),
        (r"^0038 \| BNE\s*\| 0000000[012] \| 00000000 \| FFFD8 \| 00000000", 9),
        (r"^0040 \| BNE\s*\| 0000000[012] \| 00000000 \| FFFCC \| 00000000", 3),
        r"^0044 \| LW\s*\| 0000F000 \| 00000000 \| 00000 \| 00000001",
        r"^0048 \| LW\s*\| 0000F000 \| 00000000 \| 00004 \| 00000002",
        r"^004C \| LW\s*\| 0000F000 \| 00000000 \| 00008 \| 00000003",
        r"^0050 \| LW\s*\| 0000F000 \| 00000000 \| 0000C \| 00000004",
        r"^0054 \| EBREAK \| 00000000 \| 00000000 \| 00000 \| 00000000",
    ],
}

# Lines that must NOT appear (proves jumps actually skipped instructions):
UNEXPECT = {
    "jumps/test_jalr_lsb.asm": [r"^0008 \| ADDI", r"^000C \| ADDI"],
    "jumps/test_x0_hardwired.asm": [r"^0008 \| ADDI"],
    "jumps/test_jalr_imm.asm": [r"^0008 \| ADDI", r"^000C \| ADDI"],
    "jumps/test_jalr_odd_imm.asm": [r"^0008 \| ADDI", r"^000C \| ADDI"],
    "jumps/test_jal_backward.asm": [r"^0008 \| ADDI"],
    "jumps/test_jalr_rd_rs1.asm": [r"^0008 \| EBREAK", r"^000C \| ADDI"],
    "branches/test_branch_signed.asm": [
        r"^000C \| ADDI", r"^0010 \| ADDI", r"^0020 \| ADDI", r"^0024 \| ADDI",
    ],
    "integration/test_selfmod.asm": [r"^0010 \| EBREAK"],
    "integration/test_program.asm": [
        r"^007C \| BLT", r"^0080 \| BGE\s*\|", r"^008C \| JAL\s*\|", r"^0090 \| JALR",
    ],
}

TIMEOUT_S = 60          # per test
WAVE      = True         # write .fst per test
NVC       = shutil.which("nvc") or "nvc"

INIT_RE = re.compile(r'init_memory\("[^"]*"\)')

TRACE = BASE / "trace.txt"


def check_trace(rel: str) -> list:
    """Verify expected trace.txt lines for a test. Returns problem list."""
    if not TRACE.exists():
        return ["trace.txt was not written"]
    trace = TRACE.read_text()
    problems = []
    for spec in EXPECT.get(rel, []):
        pat, want = spec if isinstance(spec, tuple) else (spec, 1)
        found = len(re.findall(pat, trace, re.MULTILINE))
        if found < want:
            problems.append(f"missing trace line ({found}/{want}x): {pat}")
    for pat in UNEXPECT.get(rel, []):
        if re.search(pat, trace, re.MULTILINE):
            problems.append(f"unexpected trace line (should be skipped): {pat}")
    return problems


def dump_trace(max_head: int = 15, max_tail: int = 10) -> None:
    """Print the actual trace.txt (head + tail) to make mismatches visible."""
    if not TRACE.exists():
        return
    lines = TRACE.read_text().splitlines()
    print(f"    ---- actual trace.txt ({len(lines)} lines):")
    if len(lines) <= max_head + max_tail:
        shown, gap = lines, False
    else:
        shown, gap = lines[:max_head] + lines[-max_tail:], True
    for i, ln in enumerate(shown):
        if gap and i == max_head:
            print("    ...")
        print("    " + ln)

# --------------------------------------------------------------------------


def set_init_file(asm_path: pathlib.Path) -> None:
    text = RISCV.read_text()
    new, n = INIT_RE.subn(f'init_memory("{asm_path}")', text)
    if n != 1:
        raise RuntimeError(
            f"Expected exactly one init_memory(...) call in {RISCV}, found {n}"
        )
    RISCV.write_text(new)


def run_one(asm_path: pathlib.Path):
    wave = TB / asm_path.relative_to(TB).with_suffix(".fst")
    cmd = [NVC, "-a"] + [str(s) for s in SOURCES] + ["-e", "riscv", "-r"]
    if WAVE:
        cmd.append(f"--wave={wave}")

    # wipe the nvc work library before each test so no stale design
    # units from the previous run survive (user request: rm -rf work)
    work = BASE / "work"
    if work.is_dir():
        shutil.rmtree(work)

    # stale trace from the previous test must not leak into this one
    TRACE.unlink(missing_ok=True)

    try:
        proc = subprocess.run(
            cmd,
            cwd=BASE,
            timeout=TIMEOUT_S,
            capture_output=True,
            text=True,
        )
        return proc.returncode, proc.stdout + proc.stderr
    except subprocess.TimeoutExpired:
        return None, f"TIMEOUT after {TIMEOUT_S}s (runaway loop?)"


def main() -> int:
    asm_files = sorted(TB.rglob("*.asm"))
    if not asm_files:
        print(f"No .asm files found in {TB}")
        return 1

    if not pathlib.Path(NVC).exists() and shutil.which(NVC) is None:
        print(f"nvc not found: {NVC}")
        return 1

    original = RISCV.read_text()
    results = []

    try:
        for asm in asm_files:
            rel = asm.relative_to(TB).as_posix()
            print(f"--- {rel} " + "-" * max(1, 50 - len(rel)))
            set_init_file(asm)
            rc, out = run_one(asm)
            expected_fail = rel in EXPECT_FAIL

            missing = []
            if rc == 0 and not expected_fail:
                missing = check_trace(rel)

            if rc is None:                                   # timeout
                status = "FAIL"
            elif rc == 0 and not expected_fail and missing:
                status = "FAIL (trace mismatch)"
            elif rc == 0 and not expected_fail:
                status = "PASS"
            elif rc != 0 and expected_fail:
                status = "PASS (expected abort)"
            elif rc == 0 and expected_fail:
                status = "FAIL (should have aborted!)"
            else:
                status = "FAIL"

            results.append((rel, status))
            tail = "\n".join(out.strip().splitlines()[-5:])
            print(f"    {status}")
            if status.startswith("FAIL"):
                print("    " + tail.replace("\n", "\n    "))
                for m in missing:
                    print(f"    {m}")
                if missing:
                    dump_trace()

            # show useful assert messages even on expected failure
            if expected_fail and rc != 0:
                print("    " + tail.replace("\n", "\n    "))
    finally:
        RISCV.write_text(original)
        print(f"\n(Restored original {RISCV.name})")

    print("\n================ SUMMARY ================")
    failed = 0
    for name, status in results:
        print(f"  {status:24s} {name}")
        if status.startswith("FAIL"):
            failed += 1
    print(f"  {len(results) - failed}/{len(results)} passed")

    # clean up wave and hierarchy files generated by the runs
    removed = 0
    for pattern in ("*.fst", "*.hier"):
        for f in TB.rglob(pattern):
            f.unlink()
            removed += 1
    print(f"  (removed {removed} .fst/.hier files from {TB})")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
