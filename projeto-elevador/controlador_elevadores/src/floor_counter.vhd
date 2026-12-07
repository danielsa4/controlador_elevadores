library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity floor_counter is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        move_up   : in  std_logic;
        move_down : in  std_logic;
        floor     : out floor_code_t
    );
end entity;

architecture rtl of floor_counter is
    signal reg : floor_code_t := (others => '0');
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                reg <= (others => '0');
            elsif move_up = '1' and move_down = '0' and reg < TOP_FLOOR then
                reg <= reg + 1;
            elsif move_down = '1' and move_up = '0' and reg > 0 then
                reg <= reg - 1;
            end if;
        end if;
    end process;

    floor <= reg;
end architecture;
