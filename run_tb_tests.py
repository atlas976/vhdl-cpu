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
# Trace line format (from tracer_pack.vhd):
#   PPPPP | MMMMMM | R1 | R2 | IMM | RD
#   - mnemonic field is 6 chars, space padded, so e.g. "AUIPC " + " | "
#     gives TWO spaces -> always match the pipe with \s*\|
#   - R1 = LOW  12 bits (chars 6-8 of 8-char hex) of reg(rs1), printed
#     BEFORE execution
#   - R2 = TOP  12 bits (chars 1-3) of reg(rs2); for I-type/load/JAL/JALR/
#     branch ops this is reg(0)
#   - IMM = int_to_hex(imm, 5) using mod: negative immediates appear as
#     5-digit two's complement (e.g. -8 -> "FFFF8")
#   - RD = LOW 12 bits of reg(rd) AFTER execution
# CAUTION: JAL/JALR with rd=x00 really writes reg(0) (no hardwired zero),
# so x00 pollution shows up in later EBREAK R1/RD columns.
EXPECT = {
    "address_space/test_addr_e2e.asm": [
        r"^0000 \| AUIPC\s*\| 000 \| 000 \| 0F000 \| 000",
        r"^0004 \| LW\s*\| 000 \| 000 \| 00000 \| 234",
        r"^0008 \| LW\s*\| 000 \| 000 \| 00004 \| DEF",
        r"^000C \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "address_space/test_addr_boundary.asm": [
        r"^0000 \| JAL\s*\| 000 \| 000 \| 08000 \| 004",
        r"^8000 \| JAL\s*\| 004 \| 000 \| F8004 \| 004",
        r"^0004 \| EBREAK \| 004 \| 000 \| 00000 \| 004",
    ],
    "address_space/test_addr_gap.asm": [
        r"^0000 \| JAL\s*\| 000 \| 000 \| 00008 \| 004",
        r"^0008 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "address_space/test_addr_lastword.asm": [
        r"^0000 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "alu_imm/test_addi.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^0004 \| ADDI\s*\| 000 \| 000 \| FFFFF \| FFF",
        r"^0008 \| ADDI\s*\| FFF \| 000 \| 00001 \| 000",
        r"^000C \| ADDI\s*\| 000 \| 000 \| 007FF \| 7FF",
        r"^0010 \| ADDI\s*\| 000 \| 000 \| FF800 \| 800",
        r"^0014 \| ADDI\s*\| 800 \| 000 \| FF800 \| 000",
        r"^0018 \| ADDI\s*\| 001 \| 000 \| FFFE9 \| FEA",
        r"^001C \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "alu_imm/test_slti.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| FFFFF \| FFF",
        r"^0004 \| LUI\s*\| 000 \| 000 \| 00000 \| 000",
        r"^000C \| SLTI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^0010 \| SLTI\s*\| FFF \| 000 \| 00000 \| 001",
        r"^0014 \| SLTI\s*\| FFF \| 000 \| FFFFF \| 000",
        r"^0018 \| SLTI\s*\| 000 \| 000 \| 00000 \| 001",
        r"^001C \| SLTI\s*\| 000 \| 000 \| FFFFF \| 001",
        r"^0020 \| SLTI\s*\| 000 \| 000 \| FFFFF \| 000",
        r"^0024 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "alu/test_alu.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^0010 \| SUB\s*\| 000 \| 000 \| 00000 \| FFF",
        r"^0018 \| ADDI\s*\| 000 \| 000 \| FFFFF \| FFF",
        r"^0020 \| OR\s*\| 001 \| FFF \| 00000 \| FFF",
        r"^0028 \| XORI\s*\| FFF \| 000 \| 000F0 \| F0F",
        r"^002C \| ORI\s*\| 000 \| 000 \| 0000F \| 00F",
        r"^0030 \| ANDI\s*\| FFF \| 000 \| 000F0 \| 0F0",
    ],
    "alu/test_registers.asm": [
        r"^0008 \| ADD\s*\| 01F \| 000 \| 00000 \| 03D",
        r"^0014 \| ADD\s*\| 000 \| 000 \| 00000 \| 007",
        r"^0018 \| SLT\s*\| 000 \| 000 \| 00000 \| 001",
    ],
    "compare/test_compare.asm": [
        r"^0004 \| SLT\s*\| FFF \| 000 \| 00000 \| 001",
        r"^0008 \| SLT\s*\| 000 \| FFF \| 00000 \| 000",
        r"^000C \| SLTU\s*\| FFF \| 000 \| 00000 \| 000",
        r"^0010 \| SLTU\s*\| 000 \| FFF \| 00000 \| 001",
        r"^0014 \| SLTI\s*\| FFF \| 000 \| 00000 \| 001",
        r"^0018 \| SLTIU\s*\| 000 \| 000 \| FFFFF \| 001",
        r"^001C \| ADDI\s*\| 000 \| 000 \| 007FF \| 7FF",
        r"^0020 \| SLT\s*\| 7FF \| FFF \| 00000 \| 000",
        r"^0024 \| SLTU\s*\| 7FF \| FFF \| 00000 \| 001",
        r"^0028 \| SLT\s*\| FFF \| FFF \| 00000 \| 000",
        r"^002C \| SLTU\s*\| FFF \| FFF \| 00000 \| 000",
    ],
    "shifts/test_shifts.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| FFFF0 \| FF0",
        r"^0004 \| ADDI\s*\| 000 \| 000 \| 0001F \| 01F",
        r"^0008 \| SRA\s*\| FF0 \| 000 \| 00000 \| FFF",
        r"^000C \| SRL\s*\| FF0 \| 000 \| 00000 \| 001",
        r"^0010 \| SRAI\s*\| FF0 \| 000 \| 00004 \| FFF",
        r"^0014 \| SRLI\s*\| FF0 \| 000 \| 00004 \| FFF",
        r"^001C \| SLLI\s*\| 001 \| 000 \| 0001F \| 000",
        r"^0020 \| SRAI\s*\| 000 \| 000 \| 0001F \| FFF",
        r"^0024 \| SRLI\s*\| 000 \| 000 \| 0001F \| 001",
        r"^0028 \| SLL\s*\| FF0 \| 000 \| 00000 \| 000",
        r"^002C \| SLLI\s*\| FF0 \| 000 \| 00000 \| FF0",
        r"^0030 \| SRLI\s*\| 000 \| 000 \| 00000 \| 000",
        r"^0034 \| SRAI\s*\| 000 \| 000 \| 00000 \| 000",
        r"^0038 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "shifts/test_shift_mask.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 000FF \| 0FF",
        r"^0004 \| ADDI\s*\| 000 \| 000 \| 00020 \| 020",
        r"^0008 \| SRL\s*\| 0FF \| 000 \| 00000 \| 0FF",
        r"^000C \| ADDI\s*\| 000 \| 000 \| 00021 \| 021",
        r"^0010 \| SRL\s*\| 0FF \| 000 \| 00000 \| 07F",
        r"^0014 \| SLL\s*\| 0FF \| 000 \| 00000 \| 0FF",
        r"^0018 \| SRA\s*\| 0FF \| 000 \| 00000 \| 0FF",
        r"^001C \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "memory/test_memory.asm": [
        r"^0000 \| AUIPC\s*\| 000 \| 000 \| 0F000 \| 000",
        r"^0004 \| LB\s*\| 000 \| 000 \| 00000 \| FEF",
        r"^0008 \| LBU\s*\| 000 \| 000 \| 00000 \| 0EF",
        r"^000C \| LH\s*\| 000 \| 000 \| 00000 \| DEF",
        r"^0010 \| LHU\s*\| 000 \| 000 \| 00000 \| DEF",
        r"^0014 \| LW\s*\| 000 \| 000 \| 00000 \| DEF",
        r"^0018 \| LB\s*\| 000 \| 000 \| 00003 \| 000",
        r"^001C \| LH\s*\| 000 \| 000 \| 00002 \| 0AB",
        r"^0020 \| SB\s*\| 000 \| 000 \| 00004 \| 0EF",
        r"^0024 \| LW\s*\| 000 \| 000 \| 00004 \| 0EF",
        r"^0028 \| SH\s*\| 000 \| 000 \| 00008 \| DEF",
        r"^002C \| LW\s*\| 000 \| 000 \| 00008 \| DEF",
        r"^0030 \| SW\s*\| 000 \| 00A \| 0000C \| DEF",
        r"^0034 \| LW\s*\| 000 \| 000 \| 0000C \| DEF",
        r"^0038 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "memory/test_imm_range.asm": [
        r"^0000 \| AUIPC\s*\| 000 \| 000 \| 0E000 \| 000",
        r"^0004 \| LW\s*\| 000 \| 000 \| 007FC \| DEF",
        r"^0008 \| LUI\s*\| 000 \| 000 \| 0F000 \| 000",
        r"^000C \| LW\s*\| 000 \| 000 \| FF800 \| DEF",
        r"^0010 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "memory/test_negative_half.asm": [
        r"^000C \| LH\s*\| 000 \| 000 \| 00002 \| 000",
        r"^0010 \| LHU\s*\| 000 \| 000 \| 00002 \| 000",
        r"^0014 \| LB\s*\| 000 \| 000 \| 00003 \| F80",
        r"^0018 \| LBU\s*\| 000 \| 000 \| 00003 \| 080",
    ],
    "memory/test_lanes.asm": [
        r"^0000 \| AUIPC\s*\| 000 \| 000 \| 0F000 \| 000",
        r"^0004 \| ADDI\s*\| 000 \| 000 \| 000AB \| 0AB",
        r"^0008 \| SB\s*\| 000 \| 000 \| 00001 \| 0AB",
        r"^000C \| LB\s*\| 000 \| 000 \| 00001 \| FAB",
        r"^0010 \| LBU\s*\| 000 \| 000 \| 00001 \| 0AB",
        r"^0014 \| SB\s*\| 000 \| 000 \| 00002 \| 0AB",
        r"^0018 \| LB\s*\| 000 \| 000 \| 00002 \| FAB",
        r"^001C \| SB\s*\| 000 \| 000 \| 00003 \| 0AB",
        r"^0020 \| LBU\s*\| 000 \| 000 \| 00003 \| 0AB",
        r"^0024 \| SH\s*\| 000 \| 000 \| 00002 \| 0AB",
        r"^0028 \| LH\s*\| 000 \| 000 \| 00002 \| 0AB",
        r"^002C \| LHU\s*\| 000 \| 000 \| 00002 \| 0AB",
        r"^0030 \| SW\s*\| 000 \| 000 \| 00004 \| 0AB",
        r"^0034 \| LW\s*\| 000 \| 000 \| 00004 \| 0AB",
        r"^0038 \| LB\s*\| 000 \| 000 \| 00005 \| 000",
        r"^003C \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "branches/test_branches.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^0004 \| BEQ\s*\| 000 \| 000 \| 00010 \| 000",
        r"^0054 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "branches/test_branch_loop.asm": [
        (r"^0008 \| ADDI\s*\| 00[012] \| 000 \| 00001 \| 00[123]", 3),
        (r"^000C \| ADDI\s*\| 00[123] \| 000 \| FFFFF \| 00[210]", 3),
        (r"^0010 \| BNE\s*\| 00[210] \| 000 \| FFFF8 \| 000", 3),
        r"^0014 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "branches/test_branch_signed.asm": [
        r"^0008 \| BLT\s*\| FFF \| 000 \| 0000C \| 000",
        r"^0014 \| BLTU\s*\| FFF \| 000 \| 0000C \| 000",
        r"^001C \| BGE\s*\| 001 \| FFF \| 0000C \| 000",
        r"^0028 \| BGEU\s*\| 001 \| FFF \| 0000C \| 000",
        r"^0018 \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^002C \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
    ],
    "branches/test_branch_range.asm": [
        r"^0000 \| BEQ\s*\| 000 \| 000 \| 00FFC \| 000",
        r"^0FFC \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "branches/test_branch_backward_max.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00001 \| 001",
        r"^0004 \| JAL\s*\| 000 \| 000 \| 01004 \| 008",
        r"^1008 \| BNE\s*\| 001 \| 000 \| FF000 \| 000",
        r"^0008 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jal.asm": [
        r"^0000 \| LB\s*\| 000 \| 000 \| 00004 \| 013",
        r"^0008 \| JAL\s*\| 000 \| 000 \| 00004 \| 00C",
        r"^0024 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jalr_lsb.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00011 \| 011",
        r"^0004 \| JALR\s*\| 011 \| 000 \| 00000 \| 008",
        r"^0010 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jalr_imm.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00000 \| 000",
        r"^0004 \| JALR\s*\| 000 \| 000 \| 00010 \| 008",
        r"^0010 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jalr_neg.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00010 \| 010",
        r"^0004 \| JALR\s*\| 010 \| 000 \| FFFF8 \| 008",
        r"^0008 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jal_backward.asm": [
        r"^0000 \| JAL\s*\| 000 \| 000 \| 0000C \| 004",
        r"^000C \| JAL\s*\| 000 \| 000 \| FFFF8 \| 010",
        r"^0004 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_jalr_odd_imm.asm": [
        r"^0004 \| JALR\s*\| 000 \| 000 \| 00011 \| 008",
        r"^0010 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    # RV32I: JALR must compute the target from the OLD rs1 value when rd = rs1.
    # Current exec_jalr writes rd first, so it lands on 0008 instead of 0010.
    "jumps/test_jalr_rd_rs1.asm": [
        r"^0000 \| ADDI\s*\| 000 \| 000 \| 00010 \| 010",
        r"^0004 \| JALR\s*\| 010 \| 000 \| 00000 \| 008",
        r"^0010 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "jumps/test_call_ret.asm": [
        r"^0000 \| JAL\s*\| 000 \| 000 \| 00008 \| 004",
        r"^0008 \| JALR\s*\| 004 \| 000 \| 00000 \| 00C",
        r"^0004 \| EBREAK \| 00C \| 000 \| 00000 \| 00C",
    ],
    "upper/test_upper.asm": [
        r"^0000 \| LUI\s*\| 000 \| 000 \| F0000 \| 000",
        r"^0004 \| LUI\s*\| 000 \| 000 \| FF000 \| 000",
        r"^0008 \| LUI\s*\| 000 \| 000 \| 01000 \| 000",
        r"^000C \| AUIPC\s*\| 000 \| 000 \| 01000 \| 00C",
        r"^0010 \| JAL\s*\| 000 \| 000 \| 00FF0 \| 014",
        r"^1000 \| AUIPC\s*\| 014 \| 000 \| FF000 \| 000",
        r"^1004 \| EBREAK \| 014 \| 000 \| 00000 \| 014",
    ],
    "integration/test_program.asm": [
        r"^0078 \| BNE\s*\| 005 \| 000 \| 0000C \| 000",
        r"^0088 \| BGEU\s*\| 005 \| 000 \| 0000C \| 000",
        r"^0094 \| NOP\s*\| 000 \| 000 \| 00000 \| 000",
        r"^0098 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "integration/test_selfmod.asm": [
        r"^000C \| SW\s*\| 010 \| 005 \| 00000 \| 193",
        r"^0010 \| ADDI\s*\| 000 \| 000 \| 00005 \| 005",
        r"^0014 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
    "integration/test_sort.asm": [
        (r"^0028 \| BEQ\s*\| 00[01] \| 000 \| 0000C \| 000", 9),
        (r"^0038 \| BNE\s*\| 00[012] \| 000 \| FFFD8 \| 000", 9),
        (r"^0040 \| BNE\s*\| 00[012] \| 000 \| FFFCC \| 000", 3),
        r"^0044 \| LW\s*\| 000 \| 000 \| 00000 \| 001",
        r"^0048 \| LW\s*\| 000 \| 000 \| 00004 \| 002",
        r"^004C \| LW\s*\| 000 \| 000 \| 00008 \| 003",
        r"^0050 \| LW\s*\| 000 \| 000 \| 0000C \| 004",
        r"^0054 \| EBREAK \| 000 \| 000 \| 00000 \| 000",
    ],
}

# Lines that must NOT appear (proves jumps actually skipped instructions):
UNEXPECT = {
    "jumps/test_jalr_lsb.asm": [r"^0008 \| ADDI", r"^000C \| ADDI"],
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
