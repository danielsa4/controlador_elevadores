library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package elevator_pkg is
    constant NUM_FLOORS     : natural := 33;
    constant NUM_ELEVATORS  : natural := 3;
    constant FLOOR_BITS     : natural := 6;
    constant DOOR_OPEN_TIME : natural := 3;
    constant TOP_FLOOR      : natural := NUM_FLOORS - 1;
    constant NUM_CALLS      : natural := 2 * NUM_FLOORS;

    subtype floor_t is integer range 0 to NUM_FLOORS - 1;
    subtype floor_code_t is unsigned(FLOOR_BITS - 1 downto 0);
    subtype request_vector_t is std_logic_vector(NUM_FLOORS - 1 downto 0);
    subtype elevator_index_t is natural range 0 to NUM_ELEVATORS - 1;
    subtype elevator_mask_t is std_logic_vector(0 to NUM_ELEVATORS - 1);
    subtype cost_t is unsigned(9 downto 0);
    subtype pending_count_t is natural range 0 to NUM_FLOORS;

    type direction_t is (DIR_DOWN, DIR_IDLE, DIR_UP);

    type elevator_state_t is (
        IDLE,
        MOVING_UP,
        MOVING_DOWN,
        DOOR_OPENING,
        DOOR_OPEN,
        DOOR_CLOSING,
        OUT_OF_SERVICE
    );

    type scheduler_state_t is (SCHED_WAIT, SCHED_LATCH, SCHED_ASSIGN);

    type floor_array_t is array (0 to NUM_ELEVATORS - 1) of floor_code_t;
    type direction_array_t is array (0 to NUM_ELEVATORS - 1) of direction_t;
    type state_array_t is array (0 to NUM_ELEVATORS - 1) of elevator_state_t;
    type request_array_t is array (0 to NUM_ELEVATORS - 1) of request_vector_t;
    type cost_array_t is array (0 to NUM_ELEVATORS - 1) of cost_t;

    function is_valid_floor(f : floor_code_t) return boolean;
    function floor_mask(f : floor_code_t) return request_vector_t;
    function mask_above(f : floor_code_t) return request_vector_t;
    function mask_below(f : floor_code_t) return request_vector_t;
    function any_set(v : request_vector_t) return std_logic;
    function count_set(v : request_vector_t) return pending_count_t;
    function abs_diff(a : floor_code_t; b : floor_code_t) return floor_code_t;
end package;

package body elevator_pkg is

    function is_valid_floor(f : floor_code_t) return boolean is
    begin
        return f <= to_unsigned(TOP_FLOOR, FLOOR_BITS);
    end function;

    function floor_mask(f : floor_code_t) return request_vector_t is
        variable r : request_vector_t := (others => '0');
    begin
        if is_valid_floor(f) then
            for i in r'range loop
                if i = to_integer(f) then
                    r(i) := '1';
                end if;
            end loop;
        end if;
        return r;
    end function;

    function mask_above(f : floor_code_t) return request_vector_t is
        variable r : request_vector_t := (others => '0');
    begin
        for i in r'range loop
            if i > to_integer(f) then
                r(i) := '1';
            end if;
        end loop;
        return r;
    end function;

    function mask_below(f : floor_code_t) return request_vector_t is
        variable r : request_vector_t := (others => '0');
    begin
        for i in r'range loop
            if i < to_integer(f) then
                r(i) := '1';
            end if;
        end loop;
        return r;
    end function;

    function any_set(v : request_vector_t) return std_logic is
    begin
        if v /= (v'range => '0') then
            return '1';
        end if;
        return '0';
    end function;

    function count_set(v : request_vector_t) return pending_count_t is
        variable n : pending_count_t := 0;
    begin
        for i in v'range loop
            if v(i) = '1' then
                n := n + 1;
            end if;
        end loop;
        return n;
    end function;

    function abs_diff(a : floor_code_t; b : floor_code_t) return floor_code_t is
    begin
        if a >= b then
            return a - b;
        end if;
        return b - a;
    end function;

end package body;
