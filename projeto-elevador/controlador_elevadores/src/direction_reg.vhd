library ieee;
use ieee.std_logic_1164.all;
use work.elevator_pkg.all;

entity direction_reg is
    port (
        clk            : in  std_logic;
        rst            : in  std_logic;
        load           : in  std_logic;
        next_direction : in  direction_t;
        direction      : out direction_t
    );
end entity;

architecture rtl of direction_reg is
    signal reg : direction_t := DIR_IDLE;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                reg <= DIR_IDLE;
            elsif load = '1' then
                reg <= next_direction;
            end if;
        end if;
    end process;

    direction <= reg;
end architecture;
