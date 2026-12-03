-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library work;
    use work.defs_pack.all;
    use work.constants_pack.all;

library ieee;
    use ieee.numeric_bit.all;
    use ieee.std_logic_1164;
----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package inst_execute_pack is

    -- Loads (I-Type) ---------------------------------------------------------

    procedure exec_lb (
        rd     : in    reg_type;
        rs1    : in    reg_type;
        imm    : in    imm_i_type;
        reg    : inout reg_file_type;
        memory : in    mem_type
    );

    procedure exec_lh (
        rd     : in    reg_type;
        rs1    : in    reg_type;
        imm    : in    imm_i_type;
        reg    : inout reg_file_type;
        memory : in    mem_type
    );

    procedure exec_lw (
        rd     : in    reg_type;
        rs1    : in    reg_type;
        imm    : in    imm_i_type;
        reg    : inout reg_file_type;
        memory : in    mem_type
    );

    procedure exec_lbu (
        rd     : in    reg_type;
        rs1    : in    reg_type;
        imm    : in    imm_i_type;
        reg    : inout reg_file_type;
        memory : in    mem_type
    );

    procedure exec_lhu (
        rd     : in    reg_type;
        rs1    : in    reg_type;
        imm    : in    imm_i_type;
        reg    : inout reg_file_type;
        memory : in    mem_type
    );

    -- Stores (S-Type) --------------------------------------------------------

    procedure exec_sb (
        rs1    : in    reg_type;
        rs2    : in    reg_type;
        imm    : in    imm_s_type;
        reg    : in    reg_file_type;
        memory : inout mem_type
    );

    procedure exec_sh (
        rs1    : in    reg_type;
        rs2    : in    reg_type;
        imm    : in    imm_s_type;
        reg    : in    reg_file_type;
        memory : inout mem_type
    );

    procedure exec_sw (
        rs1    : in    reg_type;
        rs2    : in    reg_type;
        imm    : in    imm_s_type;
        reg    : in    reg_file_type;
        memory : inout mem_type
    );

    -- Register-register operations (R-Type) ----------------------------------

    procedure exec_add (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_sub (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_sll (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_srl (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_sra (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_slt (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_sltu (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_xor (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_or (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    procedure exec_and (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        rs2 : in    reg_type;
        reg : inout reg_file_type
    );

    -- Register-immediate operations (I-Type) ---------------------------------

    procedure exec_addi (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    procedure exec_slti (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    procedure exec_sltiu (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    procedure exec_xori (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    procedure exec_ori (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    procedure exec_andi (
        rd  : in    reg_type;
        rs1 : in    reg_type;
        imm : in    imm_i_type;
        reg : inout reg_file_type
    );

    -- Shifts with immediate shift amount (I-Type, shamt is 5 bit) -----------

    procedure exec_slli (
        rd    : in    reg_type;
        rs1   : in    reg_type;
        shamt : in    shamt_type;
        reg   : inout reg_file_type
    );

    procedure exec_srli (
        rd    : in    reg_type;
        rs1   : in    reg_type;
        shamt : in    shamt_type;
        reg   : inout reg_file_type
    );

    procedure exec_srai (
        rd    : in    reg_type;
        rs1   : in    reg_type;
        shamt : in    shamt_type;
        reg   : inout reg_file_type
    );

    -- Upper immediates (U-Type), imm is already shifted (imm & x"000") -----

    procedure exec_lui (
        rd  : in    reg_type;
        imm : in    imm_u_type;
        reg : inout reg_file_type
    );

    procedure exec_auipc (
        rd       : in    reg_type;
        imm      : in    imm_u_type;
        reg      : inout reg_file_type;
        instr_pc : in    pc_type
    );

    -- Branches (B-Type), imm is the signed byte offset ----------------------

    procedure exec_beq (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    procedure exec_bne (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    procedure exec_blt (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    procedure exec_bge (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    procedure exec_bltu (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    procedure exec_bgeu (
        rs1      : in    reg_type;
        rs2      : in    reg_type;
        imm      : in    imm_b_type;
        reg      : in    reg_file_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type
    );

    -- Jumps -------------------------------------------------------------------

    procedure exec_jal (
        rd       : in    reg_type;
        imm      : in    imm_j_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type;
        reg      : inout reg_file_type
    );

    procedure exec_jalr (
        rd       : in    reg_type;
        rs1      : in    reg_type;
        imm      : in    imm_i_type;
        instr_pc : in    pc_type;
        pc       : inout pc_type;
        reg      : inout reg_file_type
    );

    -- System -------------------------------------------------------------------

    procedure exec_ebreak (
        execute : inout boolean
    );

end package inst_execute_pack;

package body inst_execute_pack is

    -- Register-Index-Helper / Shamt-Converter / Register-Write-Helper ----------------------------------

    function idx (
        r : reg_type
    ) return reg_index_type is
    begin

        return to_integer(unsigned(r));

    end function idx;

    function shamt (
        reg_value : reg_data_type
    ) return shamt_type_int is
    begin

        return to_integer(unsigned(reg_value(4 downto 0)));

    end function shamt;

    procedure write_reg (
        reg  : inout reg_file_type;
        rd   : in reg_type;
        valu : in bus_data_type
    ) is
    begin

        if (rd /= x00) then
            reg(idx(rd)) := valu;
        end if;

    end procedure write_reg;

    -- Loads (I-Type) ---------------------------------------------------------

    procedure exec_lb (
        rd     : in reg_type;
        rs1    : in reg_type;
        imm    : in imm_i_type;
        reg    : inout reg_file_type;
        memory : in mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(7 downto 0)), 32)));

            when 1 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(15 downto 8)), 32)));

            when 2 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(23 downto 16)), 32)));

            when 3 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(31 downto 24)), 32)));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_lb;

    procedure exec_lh (
        rd     : in reg_type;
        rs1    : in reg_type;
        imm    : in imm_i_type;
        reg    : inout reg_file_type;
        memory : in mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(15 downto 0)), 32)));

            when 2 =>

                write_reg(reg, rd, bit_vector(resize(signed(memory(mem_addr / INSTR_BYTES)(31 downto 16)), 32)));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_lh;

    procedure exec_lw (
        rd     : in reg_type;
        rs1    : in reg_type;
        imm    : in imm_i_type;
        reg    : inout reg_file_type;
        memory : in mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                write_reg(reg, rd, memory(mem_addr / INSTR_BYTES));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_lw;

    procedure exec_lbu (
        rd     : in reg_type;
        rs1    : in reg_type;
        imm    : in imm_i_type;
        reg    : inout reg_file_type;
        memory : in mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(7 downto 0)), 32)));

            when 1 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(15 downto 8)), 32)));

            when 2 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(23 downto 16)), 32)));

            when 3 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(31 downto 24)), 32)));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_lbu;

    procedure exec_lhu (
        rd     : in reg_type;
        rs1    : in reg_type;
        imm    : in imm_i_type;
        reg    : inout reg_file_type;
        memory : in mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(15 downto 0)), 32)));

            when 2 =>

                write_reg(reg, rd, bit_vector(resize(unsigned(memory(mem_addr / INSTR_BYTES)(31 downto 16)), 32)));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_lhu;

    -- Stores (S-Type) --------------------------------------------------------

    procedure exec_sb (
        rs1    : in reg_type;
        rs2    : in reg_type;
        imm    : in imm_s_type;
        reg    : in reg_file_type;
        memory : inout mem_type
    ) is

        variable mem_addr : integer;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                memory(mem_addr / INSTR_BYTES)(7 downto 0) := reg(idx(rs2))(7 downto 0);

            when 1 =>

                memory(mem_addr / INSTR_BYTES)(15 downto 8) := reg(idx(rs2))(7 downto 0);

            when 2 =>

                memory(mem_addr / INSTR_BYTES)(23 downto 16) := reg(idx(rs2))(7 downto 0);

            when 3 =>

                memory(mem_addr / INSTR_BYTES)(31 downto 24) := reg(idx(rs2))(7 downto 0);

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_sb;

    procedure exec_sh (
        rs1    : in reg_type;
        rs2    : in reg_type;
        imm    : in imm_s_type;
        reg    : in reg_file_type;
        memory : inout mem_type
    ) is

        variable mem_addr : integer;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                memory(mem_addr / INSTR_BYTES)(15 downto 0) := reg(idx(rs2))(15 downto 0);

            when 2 =>

                memory(mem_addr / INSTR_BYTES)(31 downto 16) := reg(idx(rs2))(15 downto 0);

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_sh;

    procedure exec_sw (
        rs1    : in reg_type;
        rs2    : in reg_type;
        imm    : in imm_s_type;
        reg    : in reg_file_type;
        memory : inout mem_type
    ) is

        variable mem_addr : integer := 0;

    begin

        mem_addr := to_integer(signed(reg(idx(rs1)))) + imm;

        if ((mem_addr < 0) or (mem_addr >= 2 ** addr_size)) then
            assert FALSE
                report "Memory address out of range"
                severity failure;
        end if;

        case mem_addr mod INSTR_BYTES is

            when 0 =>

                memory(mem_addr / INSTR_BYTES) := reg(idx(rs2));

            when others =>

                assert FALSE
                    report "Not allowed: Memory access has to be aligned!"
                    severity failure;

        end case;

    end procedure exec_sw;

    -- Register-register operations (R-Type) ----------------------------------

    procedure exec_add (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(unsigned(reg(idx(rs1))) + unsigned(reg(idx(rs2)))));

    end procedure exec_add;

    procedure exec_sub (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(unsigned(reg(idx(rs1))) - unsigned(reg(idx(rs2)))));

    end procedure exec_sub;

    procedure exec_xor (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, reg(idx(rs1)) xor reg(idx(rs2)));

    end procedure exec_xor;

    procedure exec_or (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, reg(idx(rs1)) or reg(idx(rs2)));

    end procedure exec_or;

    procedure exec_and (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, reg(idx(rs1)) and reg(idx(rs2)));

    end procedure exec_and;

    procedure exec_sll (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_left(unsigned(reg(idx(rs1))), shamt(reg(idx(rs2))))));

    end procedure exec_sll;

    procedure exec_srl (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_right(unsigned(reg(idx(rs1))), shamt(reg(idx(rs2))))));

    end procedure exec_srl;

    procedure exec_sra (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_right(signed(reg(idx(rs1))), shamt(reg(idx(rs2))))));

    end procedure exec_sra;

    procedure exec_slt (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        if (signed(reg(idx(rs1))) < signed(reg(idx(rs2)))) then
            write_reg(reg, rd, (0 => '1', others => '0'));
        else
            write_reg(reg, rd, (others => '0'));
        end if;

    end procedure exec_slt;

    procedure exec_sltu (
        rd  : in reg_type;
        rs1 : in reg_type;
        rs2 : in reg_type;
        reg : inout reg_file_type
    ) is
    begin

        if (unsigned(reg(idx(rs1))) < unsigned(reg(idx(rs2)))) then
            write_reg(reg, rd, (0 => '1', others => '0'));
        else
            write_reg(reg, rd, (others => '0'));
        end if;

    end procedure exec_sltu;

    -- Register-immediate operations (I-Type) ---------------------------------

    procedure exec_addi (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(unsigned(reg(idx(rs1))) + unsigned(to_signed(imm, reg_data_size))));

    end procedure exec_addi;

    procedure exec_slti (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        if (signed(reg(idx(rs1))) < imm) then
            write_reg(reg, rd, (0 => '1', others => '0'));
        else
            write_reg(reg, rd, (others => '0'));
        end if;

    end procedure exec_slti;

    procedure exec_sltiu (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        if (unsigned(reg(idx(rs1))) < unsigned(to_signed(imm, reg_data_size))) then
            write_reg(reg, rd, (0 => '1', others => '0'));
        else
            write_reg(reg, rd, (others => '0'));
        end if;

    end procedure exec_sltiu;

    procedure exec_xori (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(signed(reg(idx(rs1))) xor to_signed(imm, reg_data_size)));

    end procedure exec_xori;

    procedure exec_ori (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(signed(reg(idx(rs1))) or to_signed(imm, reg_data_size)));

    end procedure exec_ori;

    procedure exec_andi (
        rd  : in reg_type;
        rs1 : in reg_type;
        imm : in imm_i_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(signed(reg(idx(rs1))) and to_signed(imm, reg_data_size)));

    end procedure exec_andi;

    -- Shifts with immediate shift amount -------------------------------------

    procedure exec_slli (
        rd    : in reg_type;
        rs1   : in reg_type;
        shamt : in shamt_type;
        reg   : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_left(unsigned(reg(idx(rs1))), to_integer(unsigned(shamt)))));

    end procedure exec_slli;

    procedure exec_srli (
        rd    : in reg_type;
        rs1   : in reg_type;
        shamt : in shamt_type;
        reg   : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_right(unsigned(reg(idx(rs1))), to_integer(unsigned(shamt)))));

    end procedure exec_srli;

    procedure exec_srai (
        rd    : in reg_type;
        rs1   : in reg_type;
        shamt : in shamt_type;
        reg   : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(shift_right(signed(reg(idx(rs1))), to_integer(unsigned(shamt)))));

    end procedure exec_srai;

    -- Upper immediates (U-Type) ----------------------------------------------

    procedure exec_lui (
        rd  : in reg_type;
        imm : in imm_u_type;
        reg : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, imm);

    end procedure exec_lui;

    procedure exec_auipc (
        rd       : in reg_type;
        imm      : in imm_u_type;
        reg      : inout reg_file_type;
        instr_pc : in pc_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(to_unsigned(instr_pc, reg_data_size) + unsigned(imm)));

    end procedure exec_auipc;

    -- Branches (B-Type) ------------------------------------------------------

    procedure exec_beq (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if (reg(idx(rs1)) = reg(idx(rs2))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_beq;

    procedure exec_bne (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if not(reg(idx(rs1)) = reg(idx(rs2))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_bne;

    procedure exec_blt (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if (signed(reg(idx(rs1))) < signed(reg(idx(rs2)))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_blt;

    procedure exec_bge (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if (signed(reg(idx(rs1))) >= signed(reg(idx(rs2)))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_bge;

    procedure exec_bltu (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if (unsigned(reg(idx(rs1))) < unsigned(reg(idx(rs2)))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_bltu;

    procedure exec_bgeu (
        rs1      : in reg_type;
        rs2      : in reg_type;
        imm      : in imm_b_type;
        reg      : in reg_file_type;
        instr_pc : in pc_type;
        pc       : inout pc_type
    ) is
    begin

        if (unsigned(reg(idx(rs1))) >= unsigned(reg(idx(rs2)))) then
            pc := instr_pc + imm;
        end if;

    end procedure exec_bgeu;

    -- Jumps -------------------------------------------------------------------

    procedure exec_jal (
        rd       : in reg_type;
        imm      : in imm_j_type;
        instr_pc : in pc_type;
        pc       : inout pc_type;
        reg      : inout reg_file_type
    ) is
    begin

        write_reg(reg, rd, bit_vector(to_signed(pc, reg_data_size)));
        pc := instr_pc + imm;

    end procedure exec_jal;

    procedure exec_jalr (
        rd       : in reg_type;
        rs1      : in reg_type;
        imm      : in imm_i_type;
        instr_pc : in pc_type;
        pc       : inout pc_type;
        reg      : inout reg_file_type
    ) is

        variable pc_temp : unsigned(reg_data_size - 1 downto 0);

    begin

        pc_temp    := unsigned(reg(idx(rs1))) + unsigned(to_signed(imm, reg_data_size));
        pc_temp(0) := '0';

        if (pc_temp >= 2 ** addr_size) then
            assert FALSE
                report "JALR target out of range"
                severity failure;
        end if;

        pc := to_integer(pc_temp(addr_size - 1 downto 0));

        write_reg(reg, rd, bit_vector(to_signed(instr_pc + INSTR_BYTES, reg_data_size)));

    end procedure exec_jalr;

    -- System -------------------------------------------------------------------

    procedure exec_ebreak (
        execute : inout boolean
    ) is
    begin

        execute := false;

    end procedure exec_ebreak;

end package body inst_execute_pack;
