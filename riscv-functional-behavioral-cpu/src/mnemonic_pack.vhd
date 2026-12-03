----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library ieee;
    use ieee.numeric_bit.all;

library work;
    use work.defs_pack.all;

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------
package mnemonic_pack is

    ------------------------------------------------------------------------------
    -- Mnemonic type
    constant mnemonic_width : natural := 6;

    subtype mnemonic_type is string(1 to mnemonic_width);

    ------------------------------------------------------------------------------
    -- Instruction mnemonics

    -- Loads
    constant lb_mnemonic  : mnemonic_type := "LB    ";
    constant lh_mnemonic  : mnemonic_type := "LH    ";
    constant lw_mnemonic  : mnemonic_type := "LW    ";
    constant lbu_mnemonic : mnemonic_type := "LBU   ";
    constant lhu_mnemonic : mnemonic_type := "LHU   ";

    -- Stores
    constant sb_mnemonic : mnemonic_type := "SB    ";
    constant sh_mnemonic : mnemonic_type := "SH    ";
    constant sw_mnemonic : mnemonic_type := "SW    ";

    -- Arithmetic
    constant add_mnemonic  : mnemonic_type := "ADD   ";
    constant sub_mnemonic  : mnemonic_type := "SUB   ";
    constant addi_mnemonic : mnemonic_type := "ADDI  ";

    -- Special arithmetic / load / move
    constant lui_mnemonic   : mnemonic_type := "LUI   ";
    constant auipc_mnemonic : mnemonic_type := "AUIPC ";

    -- Logical
    constant xor_mnemonic  : mnemonic_type := "XOR   ";
    constant or_mnemonic   : mnemonic_type := "OR    ";
    constant and_mnemonic  : mnemonic_type := "AND   ";
    constant xori_mnemonic : mnemonic_type := "XORI  ";
    constant ori_mnemonic  : mnemonic_type := "ORI   ";
    constant andi_mnemonic : mnemonic_type := "ANDI  ";

    -- Shift
    constant sll_mnemonic  : mnemonic_type := "SLL   ";
    constant srl_mnemonic  : mnemonic_type := "SRL   ";
    constant sra_mnemonic  : mnemonic_type := "SRA   ";
    constant slli_mnemonic : mnemonic_type := "SLLI  ";
    constant srli_mnemonic : mnemonic_type := "SRLI  ";
    constant srai_mnemonic : mnemonic_type := "SRAI  ";

    -- Compare
    constant slt_mnemonic   : mnemonic_type := "SLT   ";
    constant sltu_mnemonic  : mnemonic_type := "SLTU  ";
    constant slti_mnemonic  : mnemonic_type := "SLTI  ";
    constant sltiu_mnemonic : mnemonic_type := "SLTIU ";

    -- Branch
    constant beq_mnemonic  : mnemonic_type := "BEQ   ";
    constant bne_mnemonic  : mnemonic_type := "BNE   ";
    constant blt_mnemonic  : mnemonic_type := "BLT   ";
    constant bge_mnemonic  : mnemonic_type := "BGE   ";
    constant bltu_mnemonic : mnemonic_type := "BLTU  ";
    constant bgeu_mnemonic : mnemonic_type := "BGEU  ";

    -- Jump
    constant jal_mnemonic  : mnemonic_type := "JAL   ";
    constant jalr_mnemonic : mnemonic_type := "JALR  ";

    -- Ebreak
    constant ebreak_mnemonic : mnemonic_type := "EBREAK";

    -- Pseudo instruction (ADDI x0, x0, 0)
    constant nop_mnemonic : mnemonic_type := "NOP   ";

    ------------------------------------------------------------------------------
    -- Assembler directive
    constant val_mnemonic : mnemonic_type := "VAL   ";

    ------------------------------------------------------------------------------
    -- Conversion

    function to_mnemonic (
        constant s : in string
    ) return mnemonic_type;

    function parse_mnemonic (
        constant m : in mnemonic_type
    ) return string;

    function to_addr_type (
        constant s : in string
    ) return addr_type_int;

    function to_imm (
        constant s : in string
    ) return integer;

    function to_reg_type (
        constant s : in string
    ) return reg_type;

end package mnemonic_pack;

package body mnemonic_pack is

    function to_mnemonic (
        constant s : in string
    ) return mnemonic_type is

        variable len    : natural       := s'length;
        variable result : mnemonic_type := (others => ' ');

    begin

        if (len > mnemonic_width) then
            len := mnemonic_width;
        end if;

        result(1 to len) := s(s'left to s'left + len - 1);

        return result;

    end function to_mnemonic;

    function parse_mnemonic (
        constant m : in mnemonic_type
    ) return string is

    begin

        return m;

    end function parse_mnemonic;

    function to_digit (
        constant c : in character
    ) return natural is
    begin

        case c is

            when '0' to '9' =>

                return character'pos(c) - character'pos('0');

            when 'A' to 'F' =>

                return character'pos(c) - character'pos('A') + 10;

            when 'a' to 'f' =>

                return character'pos(c) - character'pos('a') + 10;

            when others =>

                report "Invalid character '" & c & "' in assembler file"
                    severity failure;
                return 0;

        end case;

    end function to_digit;

    function to_natural (
        constant s    : in string;
        constant base : in positive
    ) return natural is

        variable digit  : natural;
        variable result : natural := 0;

    begin

        for i in s'range loop

            digit := to_digit(s(i));

            assert digit < base
                report "Invalid digit '" & s(i) & "' in """ & s & """"
                severity failure;

            result := result * base + digit;

        end loop;

        return result;

    end function to_natural;

    function to_addr_type (
        constant s : in string
    ) return addr_type_int is
    begin

        return to_natural(s, 16) / 2 ** byte_addr_size;

    end function to_addr_type;

    function to_imm (
        constant s : in string
    ) return integer is

        constant bits : unsigned := to_unsigned(to_natural(s, 16), 4 * s'length);

    begin

        return to_integer(signed(bits));

    end function to_imm;

    function to_reg_type (
        constant s : in string
    ) return reg_type is

        constant index : natural range 0 to 2 ** reg_addr_size - 1 := to_natural(s, 10);

    begin

        return bit_vector(to_unsigned(index, reg_addr_size));

    end function to_reg_type;

end package body mnemonic_pack;
