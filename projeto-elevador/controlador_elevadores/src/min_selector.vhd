library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity min_selector is
    port (
        cost         : in  cost_array_t;
        eligible     : in  elevator_mask_t;
        winner       : out elevator_index_t;
        any_eligible : out std_logic
    );
end entity;

architecture rtl of min_selector is
begin
    process (cost, eligible)
        type eff_array_t is array (0 to NUM_ELEVATORS - 1) of unsigned(10 downto 0);
        variable eff  : eff_array_t;
        variable best : elevator_index_t;
        variable any_e : std_logic;
    begin
        any_e := '0';
        for e in 0 to NUM_ELEVATORS - 1 loop
            if eligible(e) = '1' then
                eff(e) := resize(cost(e), 11);
                any_e  := '1';
            else
                eff(e) := (others => '1');
            end if;
        end loop;

        best := 0;
        for e in 1 to NUM_ELEVATORS - 1 loop
            if eff(e) < eff(best) then
                best := e;
            end if;
        end loop;

        winner       <= best;
        any_eligible <= any_e;
    end process;
end architecture;
