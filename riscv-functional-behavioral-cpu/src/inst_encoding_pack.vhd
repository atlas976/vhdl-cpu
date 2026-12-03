----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library ieee;
    use ieee.numeric_bit.all;

library work;
    use work.defs_pack.all;
    use work.constants_pack.all;

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package inst_encoding_pack is

    -- R-Type: add, sub, xor, or, and, sll, srl, sra, slt, sltu -----------------------

    function add_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function sub_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function xor_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function or_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function and_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function sll_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function srl_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function sra_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function slt_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    function sltu_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- I-Type: addi, xori, ori, andi, slti, sltiu ----------------------------------------

    function addi_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function xori_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function ori_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function andi_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function slti_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function sltiu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    --------------------------------------------------------------------------------------

    -- I-Type Shift: slli, srli, srai ----------------------------------------------------

    function slli_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type;

    function srli_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type;

    function srai_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- I-Type Load: lb, lh, lw, lbu, lhu -------------------------------------------------

    function lb_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function lh_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function lw_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function lbu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function lhu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- I-Type Jump & System: jalr, ebreak ------------------------------------------------

    function jalr_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type;

    function ebreak_code return bus_data_type;

    -------------------------------------------------------------------------------------

    -- S-Type Store: sb, sh, sw ---------------------------------------------------------

    function sb_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type;

    function sh_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type;

    function sw_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- B-Type Branch: beq, bne, blt, bge, bltu, bgeu -------------------------------------

    function beq_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    function bne_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    function blt_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    function bge_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    function bltu_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    function bgeu_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- J-Type Jump: jal ------------------------------------------------------------------

    function jal_code (
        rd  : reg_type;
        imm : imm_j_type
    ) return bus_data_type;

    -------------------------------------------------------------------------------------

    -- U-Type: lui, auipc ----------------------------------------------------------------

    function lui_code (
        rd  : reg_type;
        imm : asm_imm_type
    ) return bus_data_type;

    function auipc_code (
        rd  : reg_type;
        imm : asm_imm_type
    ) return bus_data_type;

-------------------------------------------------------------------------------------

end package inst_encoding_pack;

package body inst_encoding_pack is

    -- Format Functions -----------------------------------------------------------------

    -- R-Type ---------------------------------------------------------------------------

    function encode_r_type (
        funct7 : func7_type;
        rs2    : reg_type;
        rs1    : reg_type;
        funct3 : func3_type;
        rd     : reg_type;
        opcode : op_type
    ) return bus_data_type is
    begin

        return funct7 & rs2 & rs1 & funct3 & rd & opcode;

    end function encode_r_type;

    -------------------------------------------------------------------------------------

    -- I-Type ---------------------------------------------------------------------------

    function encode_i_type (
        imm    : imm_i_type;
        rs1    : reg_type;
        funct3 : func3_type;
        rd     : reg_type;
        opcode : op_type
    ) return bus_data_type is

        variable imm_bv : bus_data_type := bit_vector(to_signed(imm, 32));

    begin

        return imm_bv(11 downto 0) & rs1 & funct3 & rd & opcode;

    end function encode_i_type;

    -------------------------------------------------------------------------------------

    -- I-Type Shift ---------------------------------------------------------------------------

    function encode_shift_i_type (
        funct7 : func7_type;
        shamt  : shamt_type_int;
        rs1    : reg_type;
        funct3 : func3_type;
        rd     : reg_type;
        opcode : op_type
    ) return bus_data_type is
    begin

        return funct7 & bit_vector(to_unsigned(shamt, 5)) & rs1 & funct3 & rd & opcode;

    end function encode_shift_i_type;

    -------------------------------------------------------------------------------------

    -- S-Type ---------------------------------------------------------------------------

    function encode_s_type (
        imm    : imm_s_type;
        rs2    : reg_type;
        rs1    : reg_type;
        funct3 : func3_type;
        opcode : op_type
    ) return bus_data_type is

        variable imm_bv : bus_data_type := bit_vector(to_signed(imm, 32));

    begin

        return imm_bv(11 downto 5) & rs2 & rs1 & funct3 & imm_bv(4 downto 0) & opcode;

    end function encode_s_type;

    -------------------------------------------------------------------------------------

    -- B-Type ---------------------------------------------------------------------------

    function encode_b_type (
        imm    : imm_b_type;
        rs2    : reg_type;
        rs1    : reg_type;
        funct3 : func3_type;
        opcode : op_type
    ) return bus_data_type is

        variable imm_bv : bus_data_type := bit_vector(to_signed(imm, 32));

    begin

        return imm_bv(12) & imm_bv(10 downto 5) & rs2 & rs1 & funct3 & imm_bv(4 downto 1) & imm_bv(11) & opcode;

    end function encode_b_type;

    -------------------------------------------------------------------------------------

    -- U-Type ---------------------------------------------------------------------------

    function encode_u_type (
        imm    : asm_imm_type;
        rd     : reg_type;
        opcode : op_type
    ) return bus_data_type is

        variable imm_bv : bus_data_type := bit_vector(to_signed(imm, 32));

    begin

        return imm_bv(19 downto 0) & rd & opcode;

    end function encode_u_type;

    -------------------------------------------------------------------------------------

    -- J-Type ---------------------------------------------------------------------------

    function encode_j_type (
        imm    : imm_j_type;
        rd     : reg_type;
        opcode : op_type
    ) return bus_data_type is

        variable imm_bv : bus_data_type := bit_vector(to_signed(imm, 32));

    begin

        return imm_bv(20) & imm_bv(10 downto 1) & imm_bv(11) & imm_bv(19 downto 12) & rd & opcode;

    end function encode_j_type;

    ----------------------------------------------------------------------------------

    -- R-Type: add, sub, xor, or, and, sll, srl, sra, slt, sltu -----------------------

    function add_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_add_sub, rd, opcode_op);

    end function add_code;

    function sub_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_sub_sra, rs2, rs1, f3_add_sub, rd, opcode_op);

    end function sub_code;

    function xor_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_xor, rd, opcode_op);

    end function xor_code;

    function or_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_or, rd, opcode_op);

    end function or_code;

    function and_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_and, rd, opcode_op);

    end function and_code;

    function sll_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_sll, rd, opcode_op);

    end function sll_code;

    function srl_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_srl_sra, rd, opcode_op);

    end function srl_code;

    function sra_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_sub_sra, rs2, rs1, f3_srl_sra, rd, opcode_op);

    end function sra_code;

    function slt_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_slt, rd, opcode_op);

    end function slt_code;

    function sltu_code (
        rd  : reg_type;
        rs1 : reg_type;
        rs2 : reg_type
    ) return bus_data_type is
    begin

        return encode_r_type(f7_base, rs2, rs1, f3_sltu, rd, opcode_op);

    end function sltu_code;

    -------------------------------------------------------------------------------------

    -- I-Type: addi, xori, ori, andi, slti, sltiu ----------------------------------------

    function addi_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_addi, rd, opcode_op_imm);

    end function addi_code;

    function xori_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_xori, rd, opcode_op_imm);

    end function xori_code;

    function ori_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_ori, rd, opcode_op_imm);

    end function ori_code;

    function andi_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_andi, rd, opcode_op_imm);

    end function andi_code;

    function slti_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_slti, rd, opcode_op_imm);

    end function slti_code;

    function sltiu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_sltiu, rd, opcode_op_imm);

    end function sltiu_code;

    --------------------------------------------------------------------------------------

    -- I-Type Shift: slli, srli, srai ----------------------------------------------------

    function slli_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type is
    begin

        return encode_shift_i_type(f7_base, shamt, rs1, f3_slli, rd, opcode_op_imm);

    end function slli_code;

    function srli_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type is
    begin

        return encode_shift_i_type(f7_base, shamt, rs1, f3_srli_srai, rd, opcode_op_imm);

    end function srli_code;

    function srai_code (
        rd    : reg_type;
        rs1   : reg_type;
        shamt : shamt_type_int
    ) return bus_data_type is
    begin

        return encode_shift_i_type(f7_sub_sra, shamt, rs1, f3_srli_srai, rd, opcode_op_imm);

    end function srai_code;

    -------------------------------------------------------------------------------------

    -- I-Type Load: lb, lh, lw, lbu, lhu -------------------------------------------------

    function lb_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_lb, rd, opcode_load);

    end function lb_code;

    function lh_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_lh, rd, opcode_load);

    end function lh_code;

    function lw_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_lw, rd, opcode_load);

    end function lw_code;

    function lbu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_lbu, rd, opcode_load);

    end function lbu_code;

    function lhu_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_lhu, rd, opcode_load);

    end function lhu_code;

    -------------------------------------------------------------------------------------

    -- I-Type Jump & System: jalr, ebreak ------------------------------------------------

    function jalr_code (
        rd  : reg_type;
        rs1 : reg_type;
        imm : imm_i_type
    ) return bus_data_type is
    begin

        return encode_i_type(imm, rs1, f3_jalr, rd, opcode_jalr);

    end function jalr_code;

    function ebreak_code return bus_data_type is
    begin

        return work.constants_pack.instr_ebreak;

    end function ebreak_code;

    -------------------------------------------------------------------------------------

    -- S-Type Store: sb, sh, sw ---------------------------------------------------------

    function sb_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type is
    begin

        return encode_s_type(imm, rs2, rs1, f3_sb, opcode_store);

    end function sb_code;

    function sh_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type is
    begin

        return encode_s_type(imm, rs2, rs1, f3_sh, opcode_store);

    end function sh_code;

    function sw_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_s_type
    ) return bus_data_type is
    begin

        return encode_s_type(imm, rs2, rs1, f3_sw, opcode_store);

    end function sw_code;

    -------------------------------------------------------------------------------------

    -- B-Type Branch: beq, bne, blt, bge, bltu, bgeu -------------------------------------

    function beq_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_beq, opcode_branch);

    end function beq_code;

    function bne_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_bne, opcode_branch);

    end function bne_code;

    function blt_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_blt, opcode_branch);

    end function blt_code;

    function bge_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_bge, opcode_branch);

    end function bge_code;

    function bltu_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_bltu, opcode_branch);

    end function bltu_code;

    function bgeu_code (
        rs1 : reg_type;
        rs2 : reg_type;
        imm : imm_b_type
    ) return bus_data_type is
    begin

        return encode_b_type(imm, rs2, rs1, f3_bgeu, opcode_branch);

    end function bgeu_code;

    -------------------------------------------------------------------------------------

    -- J-Type Jump: jal ------------------------------------------------------------------

    function jal_code (
        rd  : reg_type;
        imm : imm_j_type
    ) return bus_data_type is
    begin

        return encode_j_type(imm, rd, opcode_jal);

    end function jal_code;

    -------------------------------------------------------------------------------------

    -- U-Type lui, auipc ----------------------------------------------------------------

    function lui_code (
        rd  : reg_type;
        imm : asm_imm_type
    ) return bus_data_type is
    begin

        return encode_u_type(imm, rd, opcode_lui);

    end function lui_code;

    function auipc_code (
        rd  : reg_type;
        imm : asm_imm_type
    ) return bus_data_type is
    begin

        return encode_u_type(imm, rd, opcode_auipc);

    end function auipc_code;

-------------------------------------------------------------------------------------

end package body inst_encoding_pack;
