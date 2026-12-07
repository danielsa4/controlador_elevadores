library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity floor_validator is
    port (
        floor : in  floor_code_t;
        valid : out std_logic
    );
end entity;

architecture rtl of floor_validator is
begin
    valid <= '1' when is_valid_floor(floor) else '0';
end architecture;
