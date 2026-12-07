library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity request_reg is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        set_en    : in  std_logic;
        set_floor : in  floor_code_t;
        clr_en    : in  std_logic;
        clr_floor : in  floor_code_t;
        q         : out request_vector_t
    );
end entity;

architecture rtl of request_reg is
    signal reg      : request_vector_t := (others => '0');
    signal set_mask : request_vector_t;
    signal clr_mask : request_vector_t;
begin
    set_mask <= floor_mask(set_floor) when set_en = '1' else (others => '0');
    clr_mask <= floor_mask(clr_floor) when clr_en = '1' else (others => '0');

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                reg <= (others => '0');
            else
                reg <= (reg and not clr_mask) or set_mask;
            end if;
        end if;
    end process;

    q <= reg;
end architecture;
