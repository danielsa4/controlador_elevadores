library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity global_scheduler is
    port (
        clk              : in  std_logic;
        rst              : in  std_logic;
        hall_call_up     : in  request_vector_t;
        hall_call_down   : in  request_vector_t;
        elev_floor       : in  floor_array_t;
        elev_direction   : in  direction_array_t;
        elev_state       : in  state_array_t;
        elev_pending     : in  request_array_t;
        service_done     : in  elevator_mask_t;
        serviced_floor   : in  floor_array_t;
        served_up        : in  elevator_mask_t;
        served_down      : in  elevator_mask_t;
        assign_valid     : out elevator_mask_t;
        assign_floor     : out floor_code_t;
        assign_direction : out direction_t;
        pending_up       : out request_vector_t;
        pending_down     : out request_vector_t
    );
end entity;

architecture structural of global_scheduler is
    type count_array_t is array (0 to NUM_ELEVATORS - 1) of pending_count_t;

    signal new_up           : request_vector_t;
    signal new_down         : request_vector_t;
    signal free_up          : request_vector_t;
    signal free_down        : request_vector_t;
    signal clr_up           : request_array_t;
    signal clr_down         : request_array_t;
    signal rr_ptr           : natural range 0 to NUM_CALLS - 1;
    signal any_call         : std_logic;
    signal sel_floor        : floor_code_t;
    signal sel_dir          : direction_t;
    signal sel_idx          : natural range 0 to NUM_CALLS - 1;
    signal pend_count       : count_array_t;
    signal cost_s           : cost_array_t;
    signal eligible_s       : elevator_mask_t;
    signal winner           : elevator_index_t;
    signal any_eligible     : std_logic;
    signal latch_en         : std_logic;
    signal assign_en        : std_logic;
    signal sched_state      : scheduler_state_t;
    signal floor_r          : floor_code_t;
    signal dir_r            : direction_t;
    signal winner_r         : elevator_index_t;
    signal assign_up_mask   : request_vector_t;
    signal assign_down_mask : request_vector_t;
begin
    edge : entity work.hall_edge_detect
        port map (clk => clk, rst => rst,
                  hall_call_up => hall_call_up, hall_call_down => hall_call_down,
                  new_up => new_up, new_down => new_down);

    store : entity work.call_store
        port map (clk => clk, rst => rst,
                  new_up => new_up, new_down => new_down,
                  clr_up => clr_up, clr_down => clr_down,
                  assign_en => assign_en, assign_elevator => winner_r,
                  assign_up_mask => assign_up_mask, assign_down_mask => assign_down_mask,
                  pend_up => pending_up, pend_down => pending_down,
                  free_up => free_up, free_down => free_down);

    selector : entity work.call_selector
        port map (free_up => free_up, free_down => free_down, rr_ptr => rr_ptr,
                  any_call => any_call, sel_floor => sel_floor,
                  sel_dir => sel_dir, sel_idx => sel_idx);

    per_elevator : for e in 0 to NUM_ELEVATORS - 1 generate
    begin
        pend_count(e) <= count_set(elev_pending(e));

        cost : entity work.cost_unit
            port map (elev_floor => elev_floor(e), elev_direction => elev_direction(e),
                      elev_state => elev_state(e), elev_pending_count => pend_count(e),
                      call_floor => sel_floor, call_direction => sel_dir,
                      cost => cost_s(e), eligible => eligible_s(e));

        clr_up(e) <= floor_mask(serviced_floor(e))
                     when service_done(e) = '1' and served_up(e) = '1'
                     else (others => '0');

        clr_down(e) <= floor_mask(serviced_floor(e))
                       when service_done(e) = '1' and served_down(e) = '1'
                       else (others => '0');

        assign_valid(e) <= assign_en when winner_r = e else '0';
    end generate;

    chooser : entity work.min_selector
        port map (cost => cost_s, eligible => eligible_s,
                  winner => winner, any_eligible => any_eligible);

    control : entity work.scheduler_control
        port map (clk => clk, rst => rst, any_call => any_call, any_eligible => any_eligible,
                  latch_en => latch_en, assign_en => assign_en, sched_state => sched_state);

    latch : entity work.assign_latch
        port map (clk => clk, rst => rst, latch_en => latch_en, assign_en => assign_en,
                  in_idx => sel_idx, in_floor => sel_floor, in_dir => sel_dir, in_winner => winner,
                  out_floor => floor_r, out_dir => dir_r, out_winner => winner_r, rr_ptr => rr_ptr);

    assign_up_mask   <= floor_mask(floor_r) when dir_r = DIR_UP else (others => '0');
    assign_down_mask <= floor_mask(floor_r) when dir_r = DIR_DOWN else (others => '0');

    assign_floor     <= floor_r;
    assign_direction <= dir_r;
end architecture;
