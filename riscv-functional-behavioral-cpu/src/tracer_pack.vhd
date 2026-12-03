----------------------------------------------------------------------------------
-- Engineers: Lukas Fuchs, Aurel Schneider, Lorenz Palmarini, Felix Weißleder
----------------------------------------------------------------------------------

-- Libraries: --------------------------------------------------------------------

library std;
    use std.textio.all;

library work;
    use work.defs_pack.all;
    use work.mnemonic_pack.all;
    use work.constants_pack.all;

library ieee;
    use ieee.numeric_bit.all;

----------------------------------------------------------------------------------

-- Implementation: ---------------------------------------------------------------

package tracer_pack is

    procedure print_header (
        file f : text
    );

    procedure print_pc (
        l  : inout line;
        pc : pc_type
    );

    procedure print_cmd (
        l            : inout line;
        constant cmd : mnemonic_type;
        r1           : bus_data_type;
        r2           : bus_data_type;
        imm          : integer -- no constraint possible
    );

    procedure print_result (
        l      : inout line;
        file f : text;
        rd     : bus_data_type
    );

    function int_to_hex (
        int : integer; -- no constraint possible
        width : hex_width_type
    ) return string;

end package tracer_pack;

package body tracer_pack is

    procedure print_header (
        file f : text
    ) is

        variable l : line;

    begin

        write(l, string'("PC   | Cmd    | R1       | R2       | Imm   | RD       "));
        writeline(f, l);
        write(l, string'("-------------------------------------------------------"));
        writeline(f, l);

    end procedure print_header;

    procedure print_pc (
        l  : inout line;
        pc : pc_type
    ) is

    begin

        write(l, string'(int_to_hex(pc, 4) & " | "));

    end procedure print_pc;

    function word_to_hex (
        value : bus_data_type
    ) return string is

        variable result   : string(1 to bus_data_size / 4);
        variable high_bit : high_bit_type;

    begin

        for i in result'range loop

            high_bit       := value'left - 4 * (i - 1);
            result(i to i) := int_to_hex(to_integer(unsigned(value(high_bit downto high_bit - 3))), 1);

        end loop;

        return result;

    end function word_to_hex;

    procedure print_cmd (
        l            : inout line;
        constant cmd : mnemonic_type;
        r1           : bus_data_type;
        r2           : bus_data_type;
        imm          : integer
    ) is

    begin

        write(l, string'(parse_mnemonic(cmd) & " | " & word_to_hex(r1) & " | " & word_to_hex(r2) & " | "));
        write(l, string'(int_to_hex(imm, 5) & " | "));

    end procedure print_cmd;

    procedure print_result (
        l      : inout line;
        file f : text;
        rd     : bus_data_type
    ) is

    begin

        write(l, string'(word_to_hex(rd) & " "));
        writeline(f, l);

    end procedure print_result;

    -- Move to defs_pack

    function int_to_hex (
        int : integer;
        width : hex_width_type
    ) return string is

        variable hex : string(1 to width);
        variable v   : natural;

    begin

        v := int mod 16 ** width;

        if (width = 1) then

            case (v) is

                when 0 =>

                    return "0";

                when 1 =>

                    return "1";

                when 2 =>

                    return "2";

                when 3 =>

                    return "3";

                when 4 =>

                    return "4";

                when 5 =>

                    return "5";

                when 6 =>

                    return "6";

                when 7 =>

                    return "7";

                when 8 =>

                    return "8";

                when 9 =>

                    return "9";

                when 10 =>

                    return "A";

                when 11 =>

                    return "B";

                when 12 =>

                    return "C";

                when 13 =>

                    return "D";

                when 14 =>

                    return "E";

                when 15 =>

                    return "F";

                when others =>

                    assert FALSE
                        report "Number not in rage for hex conversion"
                        severity failure;

            end case;

        else
            hex := int_to_hex(v / 16, width - 1) & int_to_hex(v mod 16, 1);
        end if;

        return hex;

    end function int_to_hex;

end package body tracer_pack;

