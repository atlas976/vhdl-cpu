----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package defs_pack is

    ------------------------------------------------------------------------------
    -- Object sizes

    constant addrsize       : natural := 16;
    constant byteaddrsize   : natural := 2;
    constant memoryaddrsize : natural := addrsize - byteaddrsize;

    constant instrsize : natural := 32;

    constant bytesize    : natural := 8;
    constant busdatasize : natural := bytesize * 2 ** byteaddrsize;

    constant regdatasize : natural := 32;
    constant regaddrsize : natural := 5;

    ------------------------------------------------------------------------------
    -- Object types

    subtype addr_type is integer range 0 to 2 ** memoryaddrsize - 1;

    subtype addrtype is bit_vector(addrsize - 1 downto 0);

    subtype instrtype is bit_vector(instrsize - 1 downto 0);

    subtype busdatatype is bit_vector(busdatasize - 1 downto 0);

    subtype regdatatype is bit_vector(regdatasize - 1 downto 0);

    subtype data_type is bit_vector(regdatasize - 1 downto 0);

    subtype reg_type is bit_vector(regaddrsize - 1 downto 0);

    subtype bytetype is bit_vector(bytesize - 1 downto 0);

    subtype halfwordtype is bit_vector(2 * bytesize - 1 downto 0);

    subtype mem_data is busdatatype;

    type reg_file_type is array (integer range 0 to 2 ** regaddrsize - 1) of regdatatype;

    type mem_type is array (integer range 0 to 2 ** memoryaddrsize - 1) of mem_data;

    ------------------------------------------------------------------------------
    -- Instruction fields

    subtype optype is bit_vector(6 downto 0);

    subtype func3type is bit_vector(2 downto 0);

    subtype func7type is bit_vector(6 downto 0);

    subtype func12type is bit_vector(11 downto 0);

    subtype shamttype is bit_vector(4 downto 0);

    subtype imm12type is bit_vector(11 downto 0);

    subtype imm20type is bit_vector(19 downto 0);

    subtype oprange is natural range 6 downto 0;

    subtype rdrange is natural range 11 downto 7;

    subtype func3range is natural range 14 downto 12;

    subtype rs1range is natural range 19 downto 15;

    subtype rs2range is natural range 24 downto 20;

    subtype shamtrange is natural range 24 downto 20;

    subtype func7range is natural range 31 downto 25;

    subtype immityperange is natural range 31 downto 20;

    subtype immutyperange is natural range 31 downto 12;

    ------------------------------------------------------------------------------

    -- EBREAK (SYSTEM)
    constant f3_ebreak  : func3type  := "000";
    constant f12_ebreak : func12type := "000000000001";

end package defs_pack;
