library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity building_controller is
    port (
        clk                 : in  std_logic;
        rst                 : in  std_logic;
        hall_call_up        : in  request_vector_t;
        hall_call_down      : in  request_vector_t;
        local_request_valid : in  elevator_mask_t;
        local_request_floor : in  floor_array_t;
        current_floor       : out floor_array_t;
        current_direction   : out direction_array_t;
        current_state       : out state_array_t;
        pending_requests    : out request_array_t;
        service_done        : out elevator_mask_t;
        serviced_floor      : out floor_array_t;
        served_up           : out elevator_mask_t;
        served_down         : out elevator_mask_t;
        doors_open          : out elevator_mask_t;
        invalid_local       : out elevator_mask_t;
        invalid_global      : out elevator_mask_t;
        assign_valid        : out elevator_mask_t;
        assign_floor        : out floor_code_t;
        assign_direction    : out direction_t;
        hall_pending_up     : out request_vector_t;
        hall_pending_down   : out request_vector_t
    );
end entity;

architecture structural of building_controller is
    signal floor_s         : floor_array_t;
    signal direction_s     : direction_array_t;
    signal state_s         : state_array_t;
    signal pending_s       : request_array_t;
    signal service_done_s  : elevator_mask_t;
    signal serviced_s      : floor_array_t;
    signal served_up_s     : elevator_mask_t;
    signal served_down_s   : elevator_mask_t;
    signal assign_valid_s  : elevator_mask_t;
    signal assign_floor_s  : floor_code_t;
    signal assign_dir_s    : direction_t;
begin
    scheduler : entity work.global_scheduler
        port map (
            clk              => clk,
            rst              => rst,
            hall_call_up     => hall_call_up,
            hall_call_down   => hall_call_down,
            elev_floor       => floor_s,
            elev_direction   => direction_s,
            elev_state       => state_s,
            elev_pending     => pending_s,
            service_done     => service_done_s,
            serviced_floor   => serviced_s,
            served_up        => served_up_s,
            served_down      => served_down_s,
            assign_valid     => assign_valid_s,
            assign_floor     => assign_floor_s,
            assign_direction => assign_dir_s,
            pending_up       => hall_pending_up,
            pending_down     => hall_pending_down
        );

    elevators : for i in 0 to NUM_ELEVATORS - 1 generate
    begin
        ctrl : entity work.elevator_controller
            port map (
                clk                    => clk,
                rst                    => rst,
                local_request_valid    => local_request_valid(i),
                local_request_floor    => local_request_floor(i),
                assigned_request_valid => assign_valid_s(i),
                assigned_request_floor => assign_floor_s,
                assigned_direction     => assign_dir_s,
                current_floor          => floor_s(i),
                current_direction      => direction_s(i),
                current_state          => state_s(i),
                pending_requests       => pending_s(i),
                service_done           => service_done_s(i),
                serviced_floor         => serviced_s(i),
                doors_open             => doors_open(i),
                served_up              => served_up_s(i),
                served_down            => served_down_s(i),
                invalid_local          => invalid_local(i),
                invalid_global         => invalid_global(i)
            );
    end generate;

    current_floor     <= floor_s;
    current_direction <= direction_s;
    current_state     <= state_s;
    pending_requests  <= pending_s;
    service_done      <= service_done_s;
    serviced_floor    <= serviced_s;
    served_up         <= served_up_s;
    served_down       <= served_down_s;
    assign_valid      <= assign_valid_s;
    assign_floor      <= assign_floor_s;
    assign_direction  <= assign_dir_s;
end architecture;
