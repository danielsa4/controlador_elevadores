library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_datapath is
    port (
        clk                        : in  std_logic;
        rst                        : in  std_logic;
        local_request_valid        : in  std_logic;
        local_request_floor        : in  floor_code_t;
        global_request_valid       : in  std_logic;
        global_request_floor       : in  floor_code_t;
        global_request_dir         : in  direction_t;
        load_local_request         : in  std_logic;
        load_global_request        : in  std_logic;
        clear_current_request      : in  std_logic;
        move_up                    : in  std_logic;
        move_down                  : in  std_logic;
        door_timer_load            : in  std_logic;
        door_timer_enable          : in  std_logic;
        direction_load             : in  std_logic;
        next_direction             : in  direction_t;
        current_floor              : out floor_code_t;
        current_direction          : out direction_t;
        request_at_current         : out std_logic;
        request_above              : out std_logic;
        request_below              : out std_logic;
        door_timer_done            : out std_logic;
        local_request_valid_floor  : out std_logic;
        global_request_valid_floor : out std_logic;
        invalid_local_request      : out std_logic;
        invalid_global_request     : out std_logic;
        served_up                  : out std_logic;
        served_down                : out std_logic;
        pending_requests           : out request_vector_t
    );
end entity;

architecture structural of elevator_datapath is
    signal floor_s        : floor_code_t;
    signal dir_s          : direction_t;
    signal local_q        : request_vector_t;
    signal up_q           : request_vector_t;
    signal down_q         : request_vector_t;
    signal local_ok       : std_logic;
    signal global_floor_ok : std_logic;
    signal global_dir_ok  : std_logic;
    signal global_ok      : std_logic;
    signal set_up         : std_logic;
    signal set_down       : std_logic;
    signal clr_up         : std_logic;
    signal clr_down       : std_logic;
    signal served_up_s    : std_logic;
    signal served_down_s  : std_logic;
begin
    val_local : entity work.floor_validator
        port map (floor => local_request_floor, valid => local_ok);

    val_global : entity work.floor_validator
        port map (floor => global_request_floor, valid => global_floor_ok);

    global_dir_ok <= '1' when (global_request_dir = DIR_UP and global_request_floor /= TOP_FLOOR)
                           or (global_request_dir = DIR_DOWN and global_request_floor /= 0)
                     else '0';

    global_ok <= global_floor_ok and global_dir_ok;

    invalid_local_request  <= local_request_valid and not local_ok;
    invalid_global_request <= global_request_valid and not global_ok;

    local_request_valid_floor  <= local_ok;
    global_request_valid_floor <= global_ok;

    counter : entity work.floor_counter
        port map (clk => clk, rst => rst, move_up => move_up, move_down => move_down, floor => floor_s);

    dir_reg : entity work.direction_reg
        port map (clk => clk, rst => rst, load => direction_load,
                  next_direction => next_direction, direction => dir_s);

    timer : entity work.door_timer
        port map (clk => clk, rst => rst, load => door_timer_load,
                  enable => door_timer_enable, done => door_timer_done);

    set_up   <= load_global_request when global_request_dir = DIR_UP else '0';
    set_down <= load_global_request when global_request_dir = DIR_DOWN else '0';
    clr_up   <= clear_current_request and served_up_s;
    clr_down <= clear_current_request and served_down_s;

    local_reg : entity work.request_reg
        port map (clk => clk, rst => rst,
                  set_en => load_local_request, set_floor => local_request_floor,
                  clr_en => clear_current_request, clr_floor => floor_s, q => local_q);

    up_reg : entity work.request_reg
        port map (clk => clk, rst => rst,
                  set_en => set_up, set_floor => global_request_floor,
                  clr_en => clr_up, clr_floor => floor_s, q => up_q);

    down_reg : entity work.request_reg
        port map (clk => clk, rst => rst,
                  set_en => set_down, set_floor => global_request_floor,
                  clr_en => clr_down, clr_floor => floor_s, q => down_q);

    compare : entity work.request_compare
        port map (floor => floor_s, direction => dir_s,
                  local_req => local_q, up_req => up_q, down_req => down_q,
                  request_at_current => request_at_current,
                  request_above => request_above, request_below => request_below,
                  served_up => served_up_s, served_down => served_down_s);

    current_floor     <= floor_s;
    current_direction <= dir_s;
    served_up         <= served_up_s;
    served_down       <= served_down_s;
    pending_requests  <= local_q or up_q or down_q;
end architecture;
