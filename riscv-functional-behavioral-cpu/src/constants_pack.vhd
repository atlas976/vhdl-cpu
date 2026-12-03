
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library ieee;
    use work.defs_pack.all;
--! !! add other packages here later.

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

-- RV32I instruction encoding constants.

package constants_pack is

    -- Main opcodes (Instr(6 downto 0))
    constant opcode_load   : optype := "0000011";
    constant opcode_op_imm : optype := "0010011";
    constant opcode_auipc  : optype := "0010111";
    constant opcode_store  : optype := "0100011";
    constant opcode_op     : optype := "0110011";
    constant opcode_lui    : optype := "0110111";
    constant opcode_branch : optype := "1100011";
    constant opcode_jalr   : optype := "1100111";
    constant opcode_jal    : optype := "1101111";
    constant opcode_system : optype := "1110011";

    -- LOAD funct3
    constant f3_lb  : func3type := "000";
    constant f3_lh  : func3type := "001";
    constant f3_lw  : func3type := "010";
    constant f3_lbu : func3type := "100";
    constant f3_lhu : func3type := "101";

    -- STORE funct3
    constant f3_sb : func3type := "000";
    constant f3_sh : func3type := "001";
    constant f3_sw : func3type := "010";

    -- Register-register OP funct3
    constant f3_add_sub : func3type := "000";
    constant f3_sll     : func3type := "001";
    constant f3_slt     : func3type := "010";
    constant f3_sltu    : func3type := "011";
    constant f3_xor     : func3type := "100";
    constant f3_srl_sra : func3type := "101";
    constant f3_or      : func3type := "110";
    constant f3_and     : func3type := "111";

    -- Register-immediate OP-IMM funct3
    constant f3_addi      : func3type := "000";
    constant f3_slli      : func3type := "001";
    constant f3_slti      : func3type := "010";
    constant f3_sltiu     : func3type := "011";
    constant f3_xori      : func3type := "100";
    constant f3_srli_srai : func3type := "101";
    constant f3_ori       : func3type := "110";
    constant f3_andi      : func3type := "111";

    -- BRANCH funct3
    constant f3_beq  : func3type := "000";
    constant f3_bne  : func3type := "001";
    constant f3_blt  : func3type := "100";
    constant f3_bge  : func3type := "101";
    constant f3_bltu : func3type := "110";
    constant f3_bgeu : func3type := "111";

    constant f3_jalr : func3type := "000";

    -- funct7 for RV32I register operations and immediate shifts
    constant f7_base    : func7type := "0000000";
    constant f7_sub_sra : func7type := "0100000";

    -- Full instruction encodings (NOP is ADDI x0,x0,0)
    constant instr_ebreak : BusDataType := x"00100073";
    constant instr_nop    : BusDataType := x"00000013";

    constant instr_bytes : positive := 4;

    -- Registers
    constant x00 : reg_type := "00000";
    constant x01 : reg_type := "00001";
    constant x02 : reg_type := "00010";
    constant x03 : reg_type := "00011";
    constant x04 : reg_type := "00100";
    constant x05 : reg_type := "00101";
    constant x06 : reg_type := "00110";
    constant x07 : reg_type := "00111";
    constant x08 : reg_type := "01000";
    constant x09 : reg_type := "01001";
    constant x10 : reg_type := "01010";
    constant x11 : reg_type := "01011";
    constant x12 : reg_type := "01100";
    constant x13 : reg_type := "01101";
    constant x14 : reg_type := "01110";
    constant x15 : reg_type := "01111";
    constant x16 : reg_type := "10000";
    constant x17 : reg_type := "10001";
    constant x18 : reg_type := "10010";
    constant x19 : reg_type := "10011";
    constant x20 : reg_type := "10100";
    constant x21 : reg_type := "10101";
    constant x22 : reg_type := "10110";
    constant x23 : reg_type := "10111";
    constant x24 : reg_type := "11000";
    constant x25 : reg_type := "11001";
    constant x26 : reg_type := "11010";
    constant x27 : reg_type := "11011";
    constant x28 : reg_type := "11100";
    constant x29 : reg_type := "11101";
    constant x30 : reg_type := "11110";
    constant x31 : reg_type := "11111";

    -- ABI names
    constant zero : reg_type := "00000";
    constant ra   : reg_type := "00001";
    constant sp   : reg_type := "00010";
    constant gp   : reg_type := "00011";
    constant tp   : reg_type := "00100";
    constant t0   : reg_type := "00101";
    constant t1   : reg_type := "00110";
    constant t2   : reg_type := "00111";
    constant s0   : reg_type := "01000";
    constant fp   : reg_type := "01000";
    constant s1   : reg_type := "01001";
    constant a0   : reg_type := "01010";
    constant a1   : reg_type := "01011";
    constant a2   : reg_type := "01100";
    constant a3   : reg_type := "01101";
    constant a4   : reg_type := "01110";
    constant a5   : reg_type := "01111";
    constant a6   : reg_type := "10000";
    constant a7   : reg_type := "10001";
    constant s2   : reg_type := "10010";
    constant s3   : reg_type := "10011";
    constant s4   : reg_type := "10100";
    constant s5   : reg_type := "10101";
    constant s6   : reg_type := "10110";
    constant s7   : reg_type := "10111";
    constant s8   : reg_type := "11000";
    constant s9   : reg_type := "11001";
    constant s10  : reg_type := "11010";
    constant s11  : reg_type := "11011";
    constant t3   : reg_type := "11100";
    constant t4   : reg_type := "11101";
    constant t5   : reg_type := "11110";
    constant t6   : reg_type := "11111";

end package constants_pack;
