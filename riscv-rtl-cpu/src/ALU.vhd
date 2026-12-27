library ieee;
    use ieee.numeric_bit.all;

library work;
    use work.def_pack.all;

entity alu is
    port (
        f         : in    alu_func_type;
        a         : in    data_type;
        b         : in    data_type;
        result    : out   data_type;
        condition : out   bit
    );
end entity alu;

architecture rtl of alu is

    signal cmp_res   : data_type;
    signal cmp_cond  : bit;
    signal logic_res : data_type;
    signal add_res   : data_type;
    signal shift_res : data_type;

begin

    cmp : process (a, b, f) is

        variable equal       : boolean;
        variable less_than_s : boolean;
        variable less_than_u : boolean;

    begin

        equal       := (a = b);
        less_than_s := (signed(a) < signed(b));
        less_than_u := (unsigned(a) < unsigned(b));
        cmp_res     <= (others => '0');
        cmp_cond    <= '0';

        case f is

            when alu_slt =>

                if (less_than_s) then
                    cmp_res <= (0 => '1', others => '0');
                end if;

            when alu_sltu =>

                if (less_than_u) then
                    cmp_res <= (0 => '1', others => '0');
                end if;

            when alu_beq =>

                if (equal) then
                    cmp_cond <= '1';
                end if;

            when alu_bne =>

                if (not equal) then
                    cmp_cond <= '1';
                end if;

            when alu_blt =>

                if (less_than_s) then
                    cmp_cond <= '1';
                end if;

            when alu_bge =>

                if (not less_than_s) then
                    cmp_cond <= '1';
                end if;

            when alu_bltu =>

                if (less_than_u) then
                    cmp_cond <= '1';
                end if;

            when alu_bgeu =>

                if (not less_than_u) then
                    cmp_cond <= '1';
                end if;

            when others =>

                null;

        end case;

    end process cmp;

    logic : process (a, b, f) is
    begin

        logic_res <= (others => '0');

        case f is

            when alu_xor =>

                logic_res <= a xor b;

            when alu_or =>

                logic_res <= a or b;

            when alu_and =>

                logic_res <= a and b;

            when others =>

                null;

        end case;

    end process logic;

    add : process (a, b, f) is
    begin

        add_res <= (others => '0');

        if (f = alu_add) then
            add_res <= bit_vector(unsigned(a) + unsigned(b));
        else
            add_res <= bit_vector(unsigned(a) - unsigned(b));
        end if;

    end process add;

    shift : process (a, b, f) is

        variable shamt : natural range 0 to 31;

    begin

        shamt     := to_integer(unsigned(b(4 downto 0)));
        shift_res <= (others => '0');

        case f is

            when alu_sll =>

                shift_res <= bit_vector(shift_left(unsigned(a), shamt));

            when alu_srl =>

                shift_res <= bit_vector(shift_right(unsigned(a), shamt));

            when alu_sra =>

                shift_res <= bit_vector(shift_right(signed(a), shamt));

            when others =>

                null;

        end case;

    end process shift;

    mux : process (cmp_res, cmp_cond, logic_res, add_res, shift_res, f) is
    begin

        result    <= (others => '0');
        condition <= '0';

        case f is

            when alu_slt | alu_sltu =>

                result <= cmp_res;

            when alu_beq | alu_bne | alu_blt | alu_bge | alu_bltu | alu_bgeu =>

                condition <= cmp_cond;

            when alu_xor | alu_or | alu_and =>

                result <= logic_res;

            when alu_add | alu_sub =>

                result <= add_res;

            when alu_sll | alu_srl | alu_sra =>

                result <= shift_res;

            when others =>

                null;

        end case;

    end process mux;

end architecture rtl;



