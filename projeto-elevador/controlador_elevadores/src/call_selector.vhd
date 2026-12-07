library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity call_selector is
    port (
        free_up   : in  request_vector_t;
        free_down : in  request_vector_t;
        rr_ptr    : in  natural range 0 to NUM_CALLS - 1;
        any_call  : out std_logic;
        sel_floor : out floor_code_t;
        sel_dir   : out direction_t;
        sel_idx   : out natural range 0 to NUM_CALLS - 1
    );
end entity;

architecture rtl of call_selector is
begin
    process (free_up, free_down, rr_ptr)
        variable idx    : natural range 0 to NUM_CALLS - 1;
        variable chosen : natural range 0 to NUM_CALLS - 1;
        variable found  : boolean;
        variable cand   : std_logic;
    begin
        found  := false;
        chosen := 0;
        for k in 0 to NUM_CALLS - 1 loop
            idx := (rr_ptr + k) mod NUM_CALLS;
            if idx < NUM_FLOORS then
                cand := free_up(idx);
            else
                cand := free_down(idx - NUM_FLOORS);
            end if;
            if cand = '1' and not found then
                found  := true;
                chosen := idx;
            end if;
        end loop;

        if found then
            any_call <= '1';
            sel_idx  <= chosen;
            if chosen < NUM_FLOORS then
                sel_dir   <= DIR_UP;
                sel_floor <= to_unsigned(chosen, FLOOR_BITS);
            else
                sel_dir   <= DIR_DOWN;
                sel_floor <= to_unsigned(chosen - NUM_FLOORS, FLOOR_BITS);
            end if;
        else
            any_call  <= '0';
            sel_idx   <= 0;
            sel_dir   <= DIR_IDLE;
            sel_floor <= (others => '0');
        end if;
    end process;
end architecture;
