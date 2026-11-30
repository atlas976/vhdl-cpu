----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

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
  constant LB_mnemonic     : mnemonic_type := "LB    ";
  constant LH_mnemonic     : mnemonic_type := "LH    ";
  constant LW_mnemonic     : mnemonic_type := "LW    ";
  constant LBU_mnemonic    : mnemonic_type := "LBU   ";
  constant LHU_mnemonic    : mnemonic_type := "LHU   ";

  -- Stores
  constant SB_mnemonic     : mnemonic_type := "SB    ";
  constant SH_mnemonic     : mnemonic_type := "SH    ";
  constant SW_mnemonic     : mnemonic_type := "SW    ";

  -- Arithmetic
  constant ADD_mnemonic    : mnemonic_type := "ADD   ";
  constant SUB_mnemonic    : mnemonic_type := "SUB   ";
  constant ADDI_mnemonic   : mnemonic_type := "ADDI  ";

  -- Special arithmetic / load / move
  constant LUI_mnemonic    : mnemonic_type := "LUI   ";
  constant AUIPC_mnemonic  : mnemonic_type := "AUIPC ";

  -- Logical
  constant XOR_mnemonic    : mnemonic_type := "XOR   ";
  constant OR_mnemonic     : mnemonic_type := "OR    ";
  constant AND_mnemonic    : mnemonic_type := "AND   ";
  constant XORI_mnemonic   : mnemonic_type := "XORI  ";
  constant ORI_mnemonic    : mnemonic_type := "ORI   ";
  constant ANDI_mnemonic   : mnemonic_type := "ANDI  ";

  -- Shift
  constant SLL_mnemonic    : mnemonic_type := "SLL   ";
  constant SRL_mnemonic    : mnemonic_type := "SRL   ";
  constant SRA_mnemonic    : mnemonic_type := "SRA   ";
  constant SLLI_mnemonic   : mnemonic_type := "SLLI  ";
  constant SRLI_mnemonic   : mnemonic_type := "SRLI  ";
  constant SRAI_mnemonic   : mnemonic_type := "SRAI  ";

  -- Compare
  constant SLT_mnemonic    : mnemonic_type := "SLT   ";
  constant SLTU_mnemonic   : mnemonic_type := "SLTU  ";
  constant SLTI_mnemonic   : mnemonic_type := "SLTI  ";
  constant SLTIU_mnemonic  : mnemonic_type := "SLTIU ";

  -- Branch
  constant BEQ_mnemonic    : mnemonic_type := "BEQ   ";
  constant BNE_mnemonic    : mnemonic_type := "BNE   ";
  constant BLT_mnemonic    : mnemonic_type := "BLT   ";
  constant BGE_mnemonic    : mnemonic_type := "BGE   ";
  constant BLTU_mnemonic   : mnemonic_type := "BLTU  ";
  constant BGEU_mnemonic   : mnemonic_type := "BGEU  ";

  -- Jump
  constant JAL_mnemonic    : mnemonic_type := "JAL   ";
  constant JALR_mnemonic   : mnemonic_type := "JALR  ";

  -- Ebreak
  constant EBREAK_mnemonic : mnemonic_type := "EBREAK";

  -- Pseudo instruction (ADDI x0, x0, 0)
  constant NOP_mnemonic    : mnemonic_type := "NOP   ";

  ------------------------------------------------------------------------------
  -- Assembler directive
  constant VAL_mnemonic    : mnemonic_type := "VAL   ";

  ------------------------------------------------------------------------------
  -- Conversion

  function to_mnemonic (constant s : in string) return mnemonic_type;

  function parse_mnemonic (constant m : in mnemonic_type) return string;

end mnemonic_pack;


package body mnemonic_pack is


  function to_mnemonic (constant s : in string) return mnemonic_type is

    constant len    : natural       := minimum(s'length, mnemonic_width);
    variable result : mnemonic_type := (others => ' ');

  begin
    result(1 to len) := s(s'left to s'left + len - 1);

    return result;

  end to_mnemonic;


  function parse_mnemonic (constant m : in mnemonic_type) return string is

  begin

    return m;

  end parse_mnemonic;

end mnemonic_pack;