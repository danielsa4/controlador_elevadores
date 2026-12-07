library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_controller is
    port (
        clk                    : in  std_logic;
        rst                    : in  std_logic;
        local_request_valid    : in  std_logic;
        local_request_floor    : in  floor_code_t;
        assigned_request_valid : in  std_logic;
        assigned_request_floor : in  floor_code_t;
        assigned_direction     : in  direction_t;
        current_floor          : out floor_code_t;
        current_direction      : out direction_t;
        current_state          : out elevator_state_t;
        pending_requests       : out request_vector_t;
        service_done           : out std_logic;
        serviced_floor         : out floor_code_t;
        doors_open             : out std_logic;
        served_up              : out std_logic;
        served_down            : out std_logic;
        invalid_local          : out std_logic;
        invalid_global         : out std_logic
    );
end entity;

architecture structural of elevator_controller is
    signal floor_s            : floor_code_t;
    signal dir_s              : direction_t;
    signal state_s            : elevator_state_t;
    signal at_current_s       : std_logic;
    signal above_s            : std_logic;
    signal below_s            : std_logic;
    signal timer_done_s       : std_logic;
    signal local_floor_ok_s   : std_logic;
    signal global_floor_ok_s  : std_logic;
    signal load_local_s       : std_logic;
    signal load_global_s      : std_logic;
    signal clear_current_s    : std_logic;
    signal move_up_s          : std_logic;
    signal move_down_s        : std_logic;
    signal timer_load_s       : std_logic;
    signal timer_enable_s     : std_logic;
    signal direction_load_s   : std_logic;
    signal next_direction_s   : direction_t;
begin
    po : entity work.elevator_datapath
        port map (
            clk                        => clk,
            rst                        => rst,
            local_request_valid        => local_request_valid,
            local_request_floor        => local_request_floor,
            global_request_valid       => assigned_request_valid,
            global_request_floor       => assigned_request_floor,
            global_request_dir         => assigned_direction,
            load_local_request         => load_local_s,
            load_global_request        => load_global_s,
            clear_current_request      => clear_current_s,
            move_up                    => move_up_s,
            move_down                  => move_down_s,
            door_timer_load            => timer_load_s,
            door_timer_enable          => timer_enable_s,
            direction_load             => direction_load_s,
            next_direction             => next_direction_s,
            current_floor              => floor_s,
            current_direction          => dir_s,
            request_at_current         => at_current_s,
            request_above              => above_s,
            request_below              => below_s,
            door_timer_done            => timer_done_s,
            local_request_valid_floor  => local_floor_ok_s,
            global_request_valid_floor => global_floor_ok_s,
            invalid_local_request      => invalid_local,
            invalid_global_request     => invalid_global,
            served_up                  => served_up,
            served_down                => served_down,
            pending_requests           => pending_requests
        );

    pc : entity work.elevator_control_unit
        port map (
            clk                        => clk,
            rst                        => rst,
            request_at_current         => at_current_s,
            request_above              => above_s,
            request_below              => below_s,
            door_timer_done            => timer_done_s,
            current_direction          => dir_s,
            local_request_valid        => local_request_valid,
            global_request_valid       => assigned_request_valid,
            local_request_valid_floor  => local_floor_ok_s,
            global_request_valid_floor => global_floor_ok_s,
            load_local_request         => load_local_s,
            load_global_request        => load_global_s,
            clear_current_request      => clear_current_s,
            move_up                    => move_up_s,
            move_down                  => move_down_s,
            door_timer_load            => timer_load_s,
            door_timer_enable          => timer_enable_s,
            direction_load             => direction_load_s,
            next_direction             => next_direction_s,
            current_state              => state_s,
            service_done               => service_done
        );

    current_floor     <= floor_s;
    current_direction <= dir_s;
    current_state     <= state_s;
    serviced_floor    <= floor_s;
    doors_open        <= '1' when state_s = DOOR_OPEN else '0';
end architecture;
