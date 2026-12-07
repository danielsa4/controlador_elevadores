library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity door_timer is
    generic (
        OPEN_TIME : natural range 0 to 255 := DOOR_OPEN_TIME
    );
    port (
        clk    : in  std_logic;
        rst    : in  std_logic;
        load   : in  std_logic;
        enable : in  std_logic;
        done   : out std_logic
    );
end entity;

architecture rtl of door_timer is
    function bits_for(n : natural range 0 to 255) return natural is
        variable w : natural range 1 to 8 := 1;
    begin
        while w < 8 and 2 ** w <= n loop
            w := w + 1;
        end loop;
        return w;
    end function;

    constant WIDTH : natural range 1 to 8 := bits_for(OPEN_TIME);

    signal cnt : unsigned(WIDTH - 1 downto 0) := (others => '0');
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cnt <= (others => '0');
            elsif load = '1' then
                cnt <= to_unsigned(OPEN_TIME, WIDTH);
            elsif enable = '1' and cnt /= 0 then
                cnt <= cnt - 1;
            end if;
        end if;
    end process;

    done <= '1' when cnt = 0 else '0';
end architecture;
