library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity cost_unit is
    port (
        elev_floor         : in  floor_code_t;
        elev_direction     : in  direction_t;
        elev_state         : in  elevator_state_t;
        elev_pending_count : in  pending_count_t;
        call_floor         : in  floor_code_t;
        call_direction     : in  direction_t;
        cost               : out cost_t;
        eligible           : out std_logic
    );
end entity;

architecture rtl of cost_unit is
    constant BAND_AHEAD : cost_t := to_unsigned(128, 10);
    constant BAND_OTHER : cost_t := to_unsigned(256, 10);
    constant PEND_STEP  : natural := 4;
    constant PEND_MAX   : natural := 15;

    signal dist         : floor_code_t;
    signal stopped_here : boolean;
    signal ahead        : boolean;
    signal penalty      : cost_t;
begin
    dist <= abs_diff(elev_floor, call_floor);

    stopped_here <= dist = 0 and elev_state /= MOVING_UP and elev_state /= MOVING_DOWN;

    ahead <= (elev_direction = DIR_UP and call_direction = DIR_UP and call_floor > elev_floor)
          or (elev_direction = DIR_DOWN and call_direction = DIR_DOWN and call_floor < elev_floor);

    penalty <= to_unsigned(PEND_STEP * elev_pending_count, 10) when elev_pending_count <= PEND_MAX
               else to_unsigned(PEND_STEP * PEND_MAX, 10);

    cost <= (others => '0') when stopped_here
            else BAND_AHEAD + resize(dist, 10) + penalty when ahead
            else BAND_OTHER + resize(dist, 10) + penalty;

    eligible <= '0' when elev_state = OUT_OF_SERVICE else '1';
end architecture;
