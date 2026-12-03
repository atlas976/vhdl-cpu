# Assembler Syntax

- **Mnemonic**: 6 chars, padded with spaces (`ADDI  `, `AUIPC `, `EBREAK`)
- **Register**: 4 chars, padded (`x05  `, `ra   `); `x00`..`x31` or ABI names
- **Address**: `@` + 5 hex, word address, `00000`..`03FFF`; up to `02000` instructions, from `02001` only `@`/`VAL`
- **Immediate**: `#` + 5 hex, 20-bit two's complement (`#FFFFF` = -1);
  loads/stores/OP-IMM/JALR -2048..2047, branches -4096..4094, shifts 0..31,
  LUI/AUIPC raw field (`#FFFF0` -> `0xFFFF0000`)
- **Data**: `VAL #` + 8 hex, only at word addresses > 8192
- **EBREAK**: alone on its line
- **Order**: loads `rd base imm`, stores `base value imm`, R-type `rd rs1 rs2`,
  branches `rs1 rs2 imm`

- for reference check the testing .asm files
