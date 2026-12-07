library ieee;
use ieee.std_logic_1164.all;
use work.elevator_pkg.all;

entity hall_edge_detect is
    port (
        clk            : in  std_logic;
        rst            : in  std_logic;
        hall_call_up   : in  request_vector_t;
        hall_call_down : in  request_vector_t;
        new_up         : out request_vector_t;
        new_down       : out request_vector_t
    );
end entity;

architecture rtl of hall_edge_detect is
    signal up_masked   : request_vector_t;
    signal down_masked : request_vector_t;
    signal prev_up     : request_vector_t := (others => '0');
    signal prev_down   : request_vector_t := (others => '0');
begin
    up_masked   <= '0' & hall_call_up(TOP_FLOOR - 1 downto 0);
    down_masked <= hall_call_down(TOP_FLOOR downto 1) & '0';

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                prev_up   <= (others => '0');
                prev_down <= (others => '0');
            else
                prev_up   <= up_masked;
                prev_down <= down_masked;
            end if;
        end if;
    end process;

    new_up   <= up_masked and not prev_up;
    new_down <= down_masked and not prev_down;
end architecture;
