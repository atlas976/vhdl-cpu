----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package defs_pack is

    ------------------------------------------------------------------------------
    -- Object sizes

    constant AddrSize       : natural := 16;
    constant ByteAddrSize   : natural := 2;
    constant MemoryAddrSize : natural := AddrSize - ByteAddrSize;

    constant InstrSize      : natural := 32;

    constant ByteSize       : natural := 8;
    constant BusDataSize    : natural := ByteSize * 2**ByteAddrSize;

    constant RegDataSize    : natural := 32;
    constant RegAddrSize    : natural := 5;

    ------------------------------------------------------------------------------
    -- Object types

    subtype addr_type     is integer range 0 to 2**MemoryAddrSize - 1;

    subtype AddrType      is bit_vector(AddrSize - 1     downto 0);
    subtype InstrType     is bit_vector(InstrSize - 1    downto 0);
    subtype BusDataType   is bit_vector(BusDataSize - 1  downto 0);
    subtype RegDataType   is bit_vector(RegDataSize - 1  downto 0);
    subtype data_type     is bit_vector(RegDataSize - 1  downto 0);
    subtype reg_type      is bit_vector(RegAddrSize - 1  downto 0);

    subtype ByteType      is bit_vector(ByteSize - 1     downto 0);
    subtype HalfWordType  is bit_vector(2*ByteSize - 1   downto 0);

    subtype mem_data      is BusDataType;

    type reg_file_type is array (integer range 0 to 2**RegAddrSize - 1)    of RegDataType;
    type mem_type      is array (integer range 0 to 2**MemoryAddrSize - 1) of mem_data;

    ------------------------------------------------------------------------------
    -- Instruction fields

    subtype OpType     is bit_vector( 6 downto 0);
    subtype Func3Type  is bit_vector( 2 downto 0);
    subtype Func7Type  is bit_vector( 6 downto 0);
    subtype Func12Type is bit_vector(11 downto 0);
    subtype ShamtType  is bit_vector( 4 downto 0);
    subtype Imm12Type  is bit_vector(11 downto 0);
    subtype Imm20Type  is bit_vector(19 downto 0);

    subtype OpRange        is natural range  6 downto  0;
    subtype RdRange        is natural range 11 downto  7;
    subtype Func3Range     is natural range 14 downto 12;
    subtype Rs1Range       is natural range 19 downto 15;
    subtype Rs2Range       is natural range 24 downto 20;
    subtype ShamtRange     is natural range 24 downto 20;
    subtype Func7Range     is natural range 31 downto 25;
    subtype ImmITypeRange  is natural range 31 downto 20;
    subtype ImmUTypeRange  is natural range 31 downto 12;

    ------------------------------------------------------------------------------

    -- EBREAK (SYSTEM)
    constant f3_ebreak  : Func3Type  := "000";
    constant f12_ebreak : Func12Type := "000000000001";

end package defs_pack;
