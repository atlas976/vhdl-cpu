# Test Suite

Run everything with `python3 ../run_tb_tests.py` from the repo root
(or `python3 run_tb_tests.py`). Expected RD values below are 32-bit hex.

Simulator alternative: `python3 run_tb_tests_vivado.py` runs the same
tests with the Vivado simulator (xvhdl/xelab/xsim batch flow, needs the
Vivado `bin` directory on PATH). Both runners share the same expected
trace tables, so a test means the same thing either way.

## alu/ — arithmetic and logic

`test_alu.asm` — wrap-around edges and bit patterns:

| Instruction | Expected RD |
|---|---|
| SLLI x01 x01 #0001F (1 << 31) | x01 = 80000000 |
| ADD x03 x01 x02 (INT_MIN + 1) | x03 = 80000001 |
| SUB x04 x01 x02 (INT_MIN - 1 wraps) | x04 = 7FFFFFFF |
| SUB x05 x02 x01 (1 - INT_MIN) | x05 = 80000001 |
| ADDI x06 x00 #FFFFF (-1) | x06 = FFFFFFFF |
| AND x07 x01 x06 | x07 = 80000000 |
| OR x08 x02 x06 | x08 = FFFFFFFF |
| XOR x09 x06 x06 | x09 = 00000000 |
| XORI x10 x06 #000F0 | x10 = FFFFFF0F |
| ORI x11 x00 #0000F | x11 = 0000000F |
| ANDI x12 x06 #000F0 | x12 = 000000F0 |

`test_registers.asm` — register file edges: highest index x31/x30
(x29 = 0000003D = 31+30, x28 = 00000000), x00 as source operand
(x02 = 00000007, x03 = 00000001).

`test_reg_names.asm` — all register names: every register is written via its
ABI alias (zero, ra, sp, gp, tp, t0-t2, s0, s1, a0-a7, s2-s11, t3-t6) with its
own index as value, then read back via its numeric name (x00-x31), plus a
read back via the second x08 alias fp. Proves both name tables map to the
same register and that all 65 spellings parse. Register tokens are 4 chars
wide in the file (padded with spaces, e.g. `ra   `, `s10  `, `x05  `),
per the 4-character token read in mem_pack.

## alu_imm/ — immediate ALU ops (12-bit immediate edges)

`test_addi.asm`: x01=00000001, x02=FFFFFFFF, x03=00000000 (-1+1),
x04=000007FF (max positive imm), x05=FFFFF800 (min negative imm),
x06=FFFFF000 (-2048 + -2048), x07=FFFFFFEA (1 + -23).
All lines are trace-checked in run_tb_tests.py.

`test_slti.asm`: x01=-1, x02=80000000 (INT_MIN); SLTI x03=1 (0<1),
x04=1 (-1<0), x05=0 (-1<-1 false), x06=1 (INT_MIN<0), x07=1 (INT_MIN<-1),
x08=0 (0<-1 false). All lines are trace-checked.

## shifts/ — all six shifts

`test_shifts.asm` (x01 = FFFFFFF0, x02 = 31):

| Instruction | Expected RD |
|---|---|
| SRA x03 x01 x02 | x03 = FFFFFFFF (sign fill) |
| SRL x04 x01 x02 | x04 = 00000001 |
| SRAI x05 x01 #00004 | x05 = FFFFFFFF |
| SRLI x06 x01 #00004 | x06 = 0FFFFFFF |
| SLLI x07 x07 #0001F (1 << 31) | x07 = 80000000 |
| SRAI x08 x07 #0001F | x08 = FFFFFFFF |
| SRLI x09 x07 #0001F | x09 = 00000001 |
| SLL x10 x01 x02 | x10 = 80000000 |
| SLLI x11 x01 #00000 (shift 0) | x11 = FFFFFFF0 |
| SRLI x12 x07 #00000 | x12 = 80000000 |
| SRAI x13 x07 #00000 | x13 = 80000000 |

`test_shift_mask.asm` — shift amounts are taken mod 32 (5-bit shamt):
SRL 255 by 32 -> shift by 0: x03 = 000000FF; by 33 -> shift by 1: x05 = 0000007F;
SLL by 32: x06 = 000000FF; SRA by 32: x07 = 000000FF.

## compare/ — SLT family

`test_compare.asm` (x01 = FFFFFFFF = -1):
x02=1, x03=0, x04=0, x05=1, x06=1, x07=1 (SLTIU compares against
sign-extended imm as unsigned), x08=000007FF (max positive imm),
x09=0 (2047 < -1 is false), x10=1 (unsigned), x11=0, x12=0.

## memory/ — loads/stores with VAL data at 0xF000

VAL syntax is `VAL #` + EIGHT hex digits (a full 32-bit word), e.g.
`VAL #00ABCDEF`. The parser reads exactly 8 digits; unknown characters
count as 0.

`test_memory.asm` (word @03C00 = 00ABCDEF):

| Instruction | Expected RD |
|---|---|
| AUIPC x01 #0000F | x01 = 0000F000 |
| LB x02 x01 #00000 | x02 = FFFFFFEF (sign ext) |
| LBU x03 x01 #00000 | x03 = 000000EF (zero ext) |
| LH x04 x01 #00000 | x04 = FFFFCDEF |
| LHU x05 x01 #00000 | x05 = 0000CDEF |
| LW x06 x01 #00000 | x06 = 00ABCDEF |
| LB x07 x01 #00003 | x07 = 00000000 (top byte) |
| LH x08 x01 #00002 | x08 = 000000AB (positive half) |
| SB + LW x09 x01 #00004 | x09 = 000000EF (lane 0 of word +4) |
| SH + LW x10 x01 #00008 | x10 = 0002CDEF (low half of word +8) |
| SW + LW x11 x01 #0000C | x11 = 00ABCDEF (full word overwrite) |

`test_imm_range.asm` — extreme encodable load offsets (I-imm is 12-bit
signed, so the max aligned positive offset is +2044): AUIPC 0xE000 +
2044 = 0xE7FC (word 039FF), LUI 0xF000 - 2048 = 0xE800 (word 03A00).
Both LW load 00ABCDEF: x02 = x04 = 00ABCDEF.

`test_negative_half.asm` — negative upper half via SW (not buildable with
VAL): store 80000000, then LH at +2 = FFFF8000, LHU = 00008000,
LB at +3 = FFFFFF80, LBU = 00000080.

`test_lanes.asm` — every byte/half lane: SB then LB/LBU at +1/+2/+3
(LB of 0xAB = FFFFFFAB), SH at +2 then LH/LHU (= 000000AB), SW then LW
at +4, LB at +5 of the stored word (= 0). VAL word at 0xF000 is 0.

`test_neg_out_of_range.asm` (in EXPECT_FAIL) — LW at 0xFFFFF000
(= -4096 signed) indexes memory out of range -> abort.

## upper/ — LUI and AUIPC

`test_upper.asm` — U-type immediate edges (20-bit two's complement field):

| Instruction | Expected RD |
|---|---|
| LUI x01 #7FFF0 (max positive field) | x01 = 7FFF0000 |
| LUI x02 #FFFFF (-1) | x02 = FFFFF000 |
| LUI x03 #00001 | x03 = 00001000 |
| AUIPC x04 #00001 (at pc 0x0C) | x04 = 0000100C |
| AUIPC x05 #FFFFF (at pc 0x1000) | x05 = 00000000 (0x1000 - 0x1000) |

PC: 0000 0004 0008 000C 0010 -> 1000 1004 (EBREAK at word 1024, @00400).

## branches/

`test_branches.asm`: PC 0000 0004 0014 0018 001C 0020 0024 0034 0038 003C 0048 004C 0054.

`test_branch_loop.asm`: backward BNE loop, 3 iterations.
Final x01 = 00000000, x02 = 00000003; PC ends 0000 0004 0008 000C 0010 0008 ... 0014.

`test_branch_signed.asm` — signed vs unsigned on identical operands (x01 = -1, x02 = 1):
BLT -1<1 taken, BLTU 0xFFFFFFFF<u 1 NOT taken, BGE 1>=-1 taken,
BGEU 1>=u 0xFFFFFFFF NOT taken.
Expected markers: x03=x04=0, x05=1, x06=x07=0, x08=1.

`test_branch_range.asm` — max aligned forward branch offset (+4092):
PC 0000 -> 0000FFC (EBREAK at word 1023 via @003FF).

`test_branch_backward_max.asm` — max backward branch offset (-4096):
JAL to 0x1008, BNE x01 x00 #-4096 lands back on the EBREAK at 0008.
PC 0000 0004 1008 0008.

## jumps/

`test_jalr_imm.asm`: JALR with immediate offset, x01 = 0 -> target 16:
PC 0000 0004 -> 0010 (EBREAK); link x02 = 00000008; x03/x04 skipped.

`test_call_ret.asm`: JAL + JALR as call/return pair:
PC 0000 -> 0008 -> 0004 (EBREAK); link x01 = 00000004.

`test_jal.asm`: JAL forward/backward, JALR with register target.

`test_jalr_lsb.asm`: JALR to odd address 17 -> LSB cleared -> PC = 0010
(EBREAK), link x02 = 00000008; x03/x04 are skipped (never appear in trace).

`test_jalr_neg.asm`: JALR with negative immediate: x01 = 16, imm = -8
-> PC = 0008 (EBREAK), link x02 = 00000008.

`test_x0_hardwired.asm`: writes to x0 are discarded (hardwired zero):
ADDI x00 with value 1 still leaves x0 = 0, JAL x00 stores no link
(link discarded, RD column stays 00000000), jump to 000C (EBREAK) taken;
ADDI x01 at 0008 is skipped and must not appear in the trace.

`test_jalr_odd_imm.asm`: JALR with odd immediate: x01 = 0, imm = 17
-> target 17 with LSB cleared -> PC = 0010 (EBREAK), link x02 = 00000008.

`test_jal_backward.asm`: backward JAL: JAL x01 #+12 to 000C, then
JAL x02 #-8 back to 0004 (EBREAK). Links x01 = 00000004, x02 = 00000010.

`test_jalr_rd_rs1.asm`: JALR with rd = rs1. RV32I requires the target to
be computed from the OLD rs1 (x01 = 16 -> PC = 0010, link x01 = 00000008).
NOTE: exec_jalr currently writes rd before reading rs1, so the CPU lands
on 0008 instead — this test exposes that bug and fails until fixed.

## address_space/ — parser and addressing

`test_addr_e2e.asm`: RD 0000F000, 001234, 00ABCDEF (AUIPC + two LW on VALs).
`test_addr_boundary.asm`: PC 0000 -> 8000 -> 0004; RD 00008004
(instruction at word 8192 allowed, VAL from 8193).
`test_addr_gap.asm`: RD 00000004 (JAL over gap), VAL at word 15359 in wave.
`test_addr_lastword.asm`: instant EBREAK; VAL at word 16383 in wave.
`test_addr_negative.asm`: instruction past boundary -> abort at init.
`test_addr_out_of_range.asm` (in EXPECT_FAIL): @04000 (word 16384, past
the 16384-word memory) -> "Address out of range" abort at init.

## negative/ — expected aborts (PASS = controlled failure)

| File | Expected failure |
|---|---|
| test_neg_misaligned_lw.asm | "Memory access has to be aligned!" (addr 1) |
| test_neg_misaligned_sh.asm | "Memory access has to be aligned!" (addr 3) |
| test_neg_illegal_opcode.asm | "Illegal opcode" (word 0 is zero) |
| test_neg_unknown_mnemonic.asm | "Incorrect instruction name" (FOO) |
| test_neg_nop.asm | "Incorrect instruction name" (NOP case missing in to_mem_entry) |
| test_neg_val_in_instr.asm | "Incorrect instruction name" (VAL in instruction zone) |
| test_addr_negative.asm (in address_space/) | "Only VAL can be used..." |
| address_space/test_addr_out_of_range.asm | "Address out of range..." (@04000) |
| memory/test_neg_out_of_range.asm | index out of range (LW at 0xFFFFF000) |

Note: EXPECT_FAIL tests are only checked for a non-zero exit code, not for
the exact assert message.

## integration/

`test_program.asm`: full program from the lab course. Trace-checked:
BNE at 0078 taken (x01=5 != x02=0), BGEU at 0088 taken, so BLT/BGE/JAL/
JALR at 007C/0080/008C/0090 are skipped (UNEXPECT); ends ADDI 0094,
EBREAK 0098. (trace format: PC | Cmd | R1 | R2 | Imm | RD; R1/R2/RD are
full 32-bit hex values, stores print the stored value in the RD column.)

`test_sort.asm`: nested-loop bubble sort of 4 descending VALs (4,3,2,1)
into ascending order. Uses LUI addressing, ADD/SLLI pointer math,
LW/SW, SLTU compare, BEQ/BNE forward+backward branches.
Final: x11 = 00000001, x12 = 00000002, x13 = 00000003, x14 = 00000004.

`test_selfmod.asm`: von-Neumann self-modifying code — SW writes the
instruction ADDI x03 x00 #00005 (word 00500193, built with LUI+ORI)
into word 4, overwriting the first EBREAK; the CPU then executes the
stored instruction: PC ... 000C -> 0010, x03 = 00000005, EBREAK at 0014.
