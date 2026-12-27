----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package def_pack is

    ------------------------------------------------------------------------------
    -- Object sizes

    constant addr_size        : natural range 0 to 16 := 16;
    constant byte_addr_size   : natural range 0 to 2  := 2;
    constant memory_addr_size : natural range 0 to 14 := addr_size - byte_addr_size;

    constant instr_size : natural range 0 to 32 := 32;

    constant byte_size     : natural range 0 to 8  := 8;
    constant bus_data_size : natural range 0 to 32 := byte_size * 2 ** byte_addr_size;

    constant reg_data_size : natural range 0 to 32 := 32;
    constant reg_addr_size : natural range 0 to 5  := 5;

    ------------------------------------------------------------------------------
    -- Object types

    subtype addr_type_int is integer range 0 to 2 ** memory_addr_size - 1;

    subtype addr_type is bit_vector(addr_size - 1 downto 0);

    subtype instr_type is bit_vector(instr_size - 1 downto 0);

    subtype pc_type is natural range 0 to 2 ** addr_size - 1;

    subtype bus_data_type is bit_vector(bus_data_size - 1 downto 0);

    subtype reg_data_type is bit_vector(reg_data_size - 1 downto 0);

    subtype data_type is bit_vector(reg_data_size - 1 downto 0);

    subtype reg_type is bit_vector(reg_addr_size - 1 downto 0);

    subtype reg_index_type is natural range 0 to 2 ** reg_addr_size - 1;

    subtype byte_type is bit_vector(byte_size - 1 downto 0);

    subtype half_word_type is bit_vector(2 * byte_size - 1 downto 0);

    subtype mem_data is bus_data_type;

    type reg_file_type is array (integer range 0 to 2 ** reg_addr_size - 1) of reg_data_type;

    type mem_type is array (integer range 0 to 2 ** memory_addr_size - 1) of mem_data;

    ------------------------------------------------------------------------------
    -- Instruction fields

    subtype op_type is bit_vector(6 downto 0);

    subtype func3_type is bit_vector(2 downto 0);

    subtype func7_type is bit_vector(6 downto 0);

    subtype shamt_type is bit_vector(4 downto 0);

    subtype shamt_type_int is natural range 0 to 31;

    subtype imm_i_type is integer range -2048 to 2047;

    subtype imm_s_type is integer range -2048 to 2047;

    subtype imm_b_type is integer range -4096 to 4094;

    subtype imm_j_type is integer range -1048576 to 1048574;

    subtype imm_u_type is bit_vector(31 downto 0);

    ------------------------------------------------------------------------------
    -- Instruction ranges

    subtype op_range is natural range 6 downto 0;

    subtype rd_range is natural range 11 downto 7;

    subtype rs1_range is natural range 19 downto 15;

    subtype rs2_range is natural range 24 downto 20;

    subtype func3_range is natural range 14 downto 12;

    subtype func7_range is natural range 31 downto 25;

    subtype shamt_range is natural range 24 downto 20;

    ------------------------------------------------------------------------------
    -- Assembly parser and tracer

    subtype asm_imm_type is integer range -(2 ** 19) to 2 ** 19 - 1;

    subtype asm_imm_string is string(1 to 5);

    subtype asm_reg_string is string(1 to 4);

    subtype hex_digit_type is natural range 0 to 15;

    subtype hex_width_type is positive range 1 to 5;

    subtype high_bit_type is natural range 0 to bus_data_size - 1;

    ------------------------------------------------------------------------------
    -- Mnemonic type
    constant mnemonic_width : natural range 0 to 6 := 6;

    subtype mnemonic_type is string(1 to mnemonic_width);

    ------------------------------------------------------------------------------
    -- ALU

    type alu_func_type is (
        alu_add,
        alu_sub,

        alu_xor,
        alu_or,
        alu_and,

        alu_sll,
        alu_srl,
        alu_sra,

        alu_slt,
        alu_sltu,
        alu_beq,
        alu_bne,
        alu_blt,
        alu_bge,
        alu_bltu,
        alu_bgeu
    );

end package def_pack;
