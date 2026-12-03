----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library std;
    use std.textio.all;

library ieee;
    use ieee.numeric_bit.all;

library work;
    use work.defs_pack.all;
    use work.mnemonic_pack.all;
    use work.inst_encoding_pack.all;
    use work.constants_pack.all;

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package mem_pack is

    impure function init_memory (
        filename : string
    ) return mem_type;

    function init_memory_empty return mem_type;

    function to_mem_entry (

        mnemonic     : mnemonic_type;
        mnemonic_set : boolean;

        r1           : reg_type;
        r2           : reg_type;
        r3           : reg_type;
        r1_set       : boolean;
        r2_set       : boolean;
        r3_set       : boolean;

        imm          : asm_imm_type;
        imm_set      : boolean

    ) return mem_data;

    function hex_val (
        c : character
    ) return hex_digit_type;

    function hex_val (
        s : string
    ) return natural;

    function to_imm (
        s : asm_imm_string
    ) return asm_imm_type;

    function to_reg_type (
        s : asm_reg_string
    ) return reg_type;

end package mem_pack;

package body mem_pack is

    function find_register (
        s : asm_reg_string
    ) return bit_vector;

    procedure decode_register (
        s     : in asm_reg_string;
        value : out reg_type;
        valid : out boolean
    ) is

        constant bits : bit_vector := find_register(s);

    begin

        valid := bits'length = reg_addr_size;

        if (bits'length = reg_addr_size) then
            value := bits;
        else
            report "Invalid register name: " & s
                severity failure;
        end if;

    end procedure decode_register;

    impure function init_memory (
        filename : string
    ) return mem_type is

        file     f : text open read_mode is filename;
        variable l : line;

        variable mem : mem_type;

        variable success : boolean;

        variable i : addr_type_int := 0;

        variable imm     : asm_imm_type;
        variable imm_set : boolean;

        variable r1         : reg_type;
        variable r2         : reg_type;
        variable r3         : reg_type;
        variable parsed_reg : reg_type;
        variable r1_set     : boolean;
        variable r2_set     : boolean;
        variable r3_set     : boolean;

        variable constants : boolean;

        variable mnemonic     : mnemonic_type;
        variable mnemonic_set : boolean;

        variable v : string(1 to 20);
        variable a : natural := 0;

    begin

        line_loop : loop

            exit when endfile(f);
            readline(f, l);
            success := TRUE;

            word_loop : while success loop

                read(l, v(1), success);
                next word_loop when not success;
                next word_loop when v(1) = ' ';

                if (i > (2 ** memory_addr_size) / 2) then
                    constants := true;
                else
                    constants := false;
                end if;

                case (constants) is

                    when true =>

                        if (v(1) = '@') then
                            read(l, v(1 to 5), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            a := hex_val(v(1 to 5));
                            if (a >= 2 ** memory_addr_size) then
                                assert FALSE
                                    report "Address out of range for Address Space up to " & integer'image(addr_type_int'high)
                                    severity failure;
                                return mem;
                            elsif (a <= (2 ** memory_addr_size) / 2) then
                                constants := false;
                            end if;
                            i := a;
                            next line_loop;
                        elsif (v(1) = 'V') then
                            read(l, v(2 to 5), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            if ((v(2) = 'A') and (v(3) = 'L') and (v(5) = '#')) then
                                read(l, v(1 to 8), success); assert success
                                    report "Reading line failed , probably wrong format"
                                    severity failure;
                                mem(i) := bit_vector(to_unsigned(hex_val(v(1 to 4)), reg_data_size / 2)) & bit_vector(to_unsigned(hex_val(v(5 to 8)), reg_data_size / 2));
                            else
                                assert FALSE
                                    report "Wrong sementic for VAL in assembler file"
                                    severity failure;
                            end if;
                        else
                            assert FALSE
                                report "Only VAL can be used for the address space past " & integer'image(2 ** memory_addr_size / 2)
                                severity failure;
                        end if;

                    when others =>

                        if (v(1) = '@') then
                            read(l, v(1 to 5), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            a := hex_val(v(1 to 5));
                            if (a >= 2 ** memory_addr_size) then
                                assert FALSE
                                    report "Address out of range for Address Space up to " & integer'image(addr_type_int'high)
                                    severity failure;
                                return mem;
                            elsif (a > (2 ** memory_addr_size) / 2) then
                                constants := true;
                            end if;
                            i := a;
                            next line_loop;
                        elsif (v(1) = '#') then
                            read(l, v(1 to 5), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            imm     := to_imm(v(1 to 5));
                            imm_set := TRUE;
                        elsif (mnemonic_set) then
                            read(l, v(2 to 4), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            decode_register(v(1 to 4), parsed_reg, success);
                            if (not success) then
                                return mem;
                            end if;
                            if (r1_set) then
                                if (r2_set) then
                                    r3     := parsed_reg;
                                    r3_set := TRUE;
                                else
                                    r2     := parsed_reg;
                                    r2_set := TRUE;
                                end if;
                            else
                                r1     := parsed_reg;
                                r1_set := TRUE;
                            end if;
                        else
                            read(l, v(2 to 6), success); assert success
                                report "Reading line failed , probably wrong format"
                                severity failure;
                            mnemonic     := to_mnemonic(v(1 to 6));
                            mnemonic_set := TRUE;
                        end if;

                end case;

            end loop;

            if (mnemonic_set) then
                mem(i) := to_mem_entry(
                                       mnemonic, mnemonic_set,
                                       r1, r2, r3, r1_set, r2_set, r3_set,
                                       imm, imm_set);

                exit line_loop when i = 2 ** memory_addr_size - 1;
                i            := i + 1;
                r1_set       := FALSE;
                r2_set       := FALSE;
                r3_set       := FALSE;
                mnemonic_set := FALSE;
                imm_set      := FALSE;
            elsif (constants) then
                exit line_loop when i = 2 ** memory_addr_size - 1;
                i := i + 1;
            end if;

        end loop;

        return mem;

    end function init_memory;

    function init_memory_empty return mem_type is

        variable mem : mem_type := (others => (others => '0'));

    begin

        return mem;

    end function init_memory_empty;

    function to_mem_entry (

        mnemonic     : mnemonic_type;
        mnemonic_set : boolean;

        r1           : reg_type;
        r2           : reg_type;
        r3           : reg_type;
        r1_set       : boolean;
        r2_set       : boolean;
        r3_set       : boolean;

        imm          : asm_imm_type;
        imm_set      : boolean

    ) return mem_data is

        variable entry : mem_data := (others => '0');

    begin

        if (mnemonic_set) then

            case (mnemonic) is

                when LB_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := lb_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LB in assembler file"
                            severity failure;
                    end if;

                when LBU_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := lbu_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LBU in assembler file"
                            severity failure;
                    end if;

                when LH_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := lh_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LH in assembler file"
                            severity failure;
                    end if;

                when LHU_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := lhu_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LHU in assembler file"
                            severity failure;
                    end if;

                when LW_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := lw_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LW in assembler file"
                            severity failure;
                    end if;

                when SB_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_s_type'low) and (imm <= imm_s_type'high)
                            report "Integer " & integer'image(imm) & " out of range for S-Type instruction (must be "
                                   & integer'image(imm_s_type'low) & " to " & integer'image(imm_s_type'high) & ")"
                            severity failure;
                        entry := sb_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SB in assembler file"
                            severity failure;
                    end if;

                when SH_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_s_type'low) and (imm <= imm_s_type'high)
                            report "Integer " & integer'image(imm) & " out of range for S-Type instruction (must be "
                                   & integer'image(imm_s_type'low) & " to " & integer'image(imm_s_type'high) & ")"
                            severity failure;
                        entry := sh_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SH in assembler file"
                            severity failure;
                    end if;

                when SW_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_s_type'low) and (imm <= imm_s_type'high)
                            report "Integer " & integer'image(imm) & " out of range for S-Type instruction (must be "
                                   & integer'image(imm_s_type'low) & " to " & integer'image(imm_s_type'high) & ")"
                            severity failure;
                        entry := sw_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SW in assembler file"
                            severity failure;
                    end if;

                when ADD_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := add_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for ADD in assembler file"
                            severity failure;
                    end if;

                when SUB_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := sub_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SUB in assembler file"
                            severity failure;
                    end if;

                when ADDI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := addi_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for ADDI in assembler file"
                            severity failure;
                    end if;

                when LUI_mnemonic =>

                    if (r1_set and imm_set) then
                        entry := lui_code(r1, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for LUI in assembler file"
                            severity failure;
                    end if;

                when AUIPC_mnemonic =>

                    if (r1_set and imm_set) then
                        entry := auipc_code(r1, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for AUIPC in assembler file"
                            severity failure;
                    end if;

                when XOR_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := xor_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for XOR in assembler file"
                            severity failure;
                    end if;

                when OR_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := or_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for OR in assembler file"
                            severity failure;
                    end if;

                when AND_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := and_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for AND in assembler file"
                            severity failure;
                    end if;

                when XORI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := xori_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for XORI in assembler file"
                            severity failure;
                    end if;

                when ORI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := ori_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for ORI in assembler file"
                            severity failure;
                    end if;

                when ANDI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := andi_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for ANDI in assembler file"
                            severity failure;
                    end if;

                when SLL_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := sll_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SLL in assembler file"
                            severity failure;
                    end if;

                when SRL_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := srl_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SRL in assembler file"
                            severity failure;
                    end if;

                when SRA_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := sra_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SRA in assembler file"
                            severity failure;
                    end if;

                when SLT_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := slt_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SLT in assembler file"
                            severity failure;
                    end if;

                when SLTU_mnemonic =>

                    if (r1_set and r2_set and r3_set) then
                        entry := sltu_code(r1, r2, r3);
                    else
                        assert FALSE
                            report "Wrong sementic for SLTU in assembler file"
                            severity failure;
                    end if;

                when SLLI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= shamt_type_int'low) and (imm <= shamt_type_int'high)
                            report "Integer " & integer'image(imm) & " out of range for shift amount (must be "
                                   & integer'image(shamt_type_int'low) & " to " & integer'image(shamt_type_int'high) & ")"
                            severity failure;
                        entry := slli_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SLLI in assembler file"
                            severity failure;
                    end if;

                when SRLI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= shamt_type_int'low) and (imm <= shamt_type_int'high)
                            report "Integer " & integer'image(imm) & " out of range for shift amount (must be "
                                   & integer'image(shamt_type_int'low) & " to " & integer'image(shamt_type_int'high) & ")"
                            severity failure;
                        entry := srli_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SRLI in assembler file"
                            severity failure;
                    end if;

                when SLTI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := slti_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SLTI in assembler file"
                            severity failure;
                    end if;

                when SLTIU_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := sltiu_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SLTIU in assembler file"
                            severity failure;
                    end if;

                when SRAI_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= shamt_type_int'low) and (imm <= shamt_type_int'high)
                            report "Integer " & integer'image(imm) & " out of range for shift amount (must be "
                                   & integer'image(shamt_type_int'low) & " to " & integer'image(shamt_type_int'high) & ")"
                            severity failure;
                        entry := srai_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for SRAI in assembler file"
                            severity failure;
                    end if;

                when BEQ_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := beq_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BEQ in assembler file"
                            severity failure;
                    end if;

                when BNE_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := bne_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BNE in assembler file"
                            severity failure;
                    end if;

                when BLT_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := blt_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BLT in assembler file"
                            severity failure;
                    end if;

                when BGE_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := bge_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BGE in assembler file"
                            severity failure;
                    end if;

                when BLTU_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := bltu_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BLTU in assembler file"
                            severity failure;
                    end if;

                when BGEU_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_b_type'low) and (imm <= imm_b_type'high)
                            report "Integer " & integer'image(imm) & " out of range for B-Type instruction (must be "
                                   & integer'image(imm_b_type'low) & " to " & integer'image(imm_b_type'high) & ")"
                            severity failure;
                        entry := bgeu_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for BGEU in assembler file"
                            severity failure;
                    end if;

                when JAL_mnemonic =>

                    if (r1_set and imm_set) then
                        assert (imm >= imm_j_type'low) and (imm <= imm_j_type'high)
                            report "Integer " & integer'image(imm) & " out of range for J-Type instruction (must be "
                                   & integer'image(imm_j_type'low) & " to " & integer'image(imm_j_type'high) & ")"
                            severity failure;
                        entry := jal_code(r1, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for JAL in assembler file"
                            severity failure;
                    end if;

                when JALR_mnemonic =>

                    if (r1_set and imm_set and r2_set) then
                        assert (imm >= imm_i_type'low) and (imm <= imm_i_type'high)
                            report "Integer " & integer'image(imm) & " out of range for I-Type instruction (must be "
                                   & integer'image(imm_i_type'low) & " to " & integer'image(imm_i_type'high) & ")"
                            severity failure;
                        entry := jalr_code(r1, r2, imm);
                    else
                        assert FALSE
                            report "Wrong sementic for JALR in assembler file"
                            severity failure;
                    end if;

                when EBREAK_mnemonic =>

                    entry := ebreak_code;

                when others =>

                    assert FALSE
                        report "Incorrect instruction name"
                        severity failure;

            end case;

        end if;

        return entry;

    end function to_mem_entry;

    -- Helper Functions

    function hex_val (
        c : character
    ) return hex_digit_type is
    begin

        case c is

            when '0' =>

                return 0;

            when '1' =>

                return 1;

            when '2' =>

                return 2;

            when '3' =>

                return 3;

            when '4' =>

                return 4;

            when '5' =>

                return 5;

            when '6' =>

                return 6;

            when '7' =>

                return 7;

            when '8' =>

                return 8;

            when '9' =>

                return 9;

            when 'A' | 'a' =>

                return 10;

            when 'B' | 'b' =>

                return 11;

            when 'C' | 'c' =>

                return 12;

            when 'D' | 'd' =>

                return 13;

            when 'E' | 'e' =>

                return 14;

            when 'F' | 'f' =>

                return 15;

            when others =>

                return 0;

        end case;

    end function hex_val;

    -- value of a hex string (most significant digit first)

    function hex_val (
        s : string
    ) return natural is

        variable v : natural := 0;

    begin

        for i in s'range loop

            v := v * 16 + hex_val(s(i));

        end loop;

        return v;

    end function hex_val;

    function to_imm (
        s : asm_imm_string
    ) return asm_imm_type is

        variable v : natural := 0;

    begin

        v := hex_val(s);
        -- 20-bit two's complement: FFFFF = -1
        if (v >= 2 ** 19) then
            return v - 2 ** 20;
        else
            return v;
        end if;

    end function to_imm;

    function to_reg_type (
        s : asm_reg_string
    ) return reg_type is

        variable value : reg_type;
        variable valid : boolean;

    begin

        decode_register(s, value, valid);

        if (not valid) then
            return x00;
        end if;

        return value;

    end function to_reg_type;

    function find_register (
        s : asm_reg_string
    ) return bit_vector is
    begin

        case (s) is

            when "x00 " =>

                return x00;

            when "zero" =>

                return zero;

            when "x01 " =>

                return x01;

            when "ra  " =>

                return ra;

            when "x02 " =>

                return x02;

            when "sp  " =>

                return sp;

            when "x03 " =>

                return x03;

            when "gp  " =>

                return gp;

            when "x04 " =>

                return x04;

            when "tp  " =>

                return tp;

            when "x05 " =>

                return x05;

            when "t0  " =>

                return t0;

            when "x06 " =>

                return x06;

            when "t1  " =>

                return t1;

            when "x07 " =>

                return x07;

            when "t2  " =>

                return t2;

            when "x08 " =>

                return x08;

            when "s0  " =>

                return s0;

            when "fp  " =>

                return fp;

            when "x09 " =>

                return x09;

            when "s1  " =>

                return s1;

            when "x10 " =>

                return x10;

            when "a0  " =>

                return a0;

            when "x11 " =>

                return x11;

            when "a1  " =>

                return a1;

            when "x12 " =>

                return x12;

            when "a2  " =>

                return a2;

            when "x13 " =>

                return x13;

            when "a3  " =>

                return a3;

            when "x14 " =>

                return x14;

            when "a4  " =>

                return a4;

            when "x15 " =>

                return x15;

            when "a5  " =>

                return a5;

            when "x16 " =>

                return x16;

            when "a6  " =>

                return a6;

            when "x17 " =>

                return x17;

            when "a7  " =>

                return a7;

            when "x18 " =>

                return x18;

            when "s2  " =>

                return s2;

            when "x19 " =>

                return x19;

            when "s3  " =>

                return s3;

            when "x20 " =>

                return x20;

            when "s4  " =>

                return s4;

            when "x21 " =>

                return x21;

            when "s5  " =>

                return s5;

            when "x22 " =>

                return x22;

            when "s6  " =>

                return s6;

            when "x23 " =>

                return x23;

            when "s7  " =>

                return s7;

            when "x24 " =>

                return x24;

            when "s8  " =>

                return s8;

            when "x25 " =>

                return x25;

            when "s9  " =>

                return s9;

            when "x26 " =>

                return x26;

            when "s10 " =>

                return s10;

            when "x27 " =>

                return x27;

            when "s11 " =>

                return s11;

            when "x28 " =>

                return x28;

            when "t3  " =>

                return t3;

            when "x29 " =>

                return x29;

            when "t4  " =>

                return t4;

            when "x30 " =>

                return x30;

            when "t5  " =>

                return t5;

            when "x31 " =>

                return x31;

            when "t6  " =>

                return t6;

            when others =>

                return "";

        end case;

    end function find_register;

end package body mem_pack;
