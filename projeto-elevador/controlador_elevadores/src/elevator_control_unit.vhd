library ieee;
use ieee.std_logic_1164.all;
use work.elevator_pkg.all;

entity elevator_control_unit is
    port (
        clk                        : in  std_logic;
        rst                        : in  std_logic;
        request_at_current         : in  std_logic;
        request_above              : in  std_logic;
        request_below              : in  std_logic;
        door_timer_done            : in  std_logic;
        current_direction          : in  direction_t;
        local_request_valid        : in  std_logic;
        global_request_valid       : in  std_logic;
        local_request_valid_floor  : in  std_logic;
        global_request_valid_floor : in  std_logic;
        load_local_request         : out std_logic;
        load_global_request        : out std_logic;
        clear_current_request      : out std_logic;
        move_up                    : out std_logic;
        move_down                  : out std_logic;
        door_timer_load            : out std_logic;
        door_timer_enable          : out std_logic;
        direction_load             : out std_logic;
        next_direction             : out direction_t;
        current_state              : out elevator_state_t;
        service_done               : out std_logic
    );
end entity;

architecture rtl of elevator_control_unit is
    signal state      : elevator_state_t := IDLE;
    signal next_state : elevator_state_t;
    signal up_pref    : std_logic;
    signal down_pref  : std_logic;
begin
    up_pref   <= '1' when request_above = '1' and (current_direction /= DIR_DOWN or request_below = '0') else '0';
    down_pref <= '1' when request_below = '1' and (current_direction /= DIR_UP or request_above = '0') else '0';

    state_reg : process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= IDLE;
            else
                state <= next_state;
            end if;
        end if;
    end process;

    next_state_logic : process (state, request_at_current, request_above, request_below,
                                door_timer_done, up_pref, down_pref)
    begin
        next_state <= state;
        case state is
            when IDLE | DOOR_CLOSING =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif up_pref = '1' then
                    next_state <= MOVING_UP;
                elsif down_pref = '1' then
                    next_state <= MOVING_DOWN;
                else
                    next_state <= IDLE;
                end if;
            when MOVING_UP =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif request_above = '0' then
                    next_state <= IDLE;
                end if;
            when MOVING_DOWN =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif request_below = '0' then
                    next_state <= IDLE;
                end if;
            when DOOR_OPENING =>
                next_state <= DOOR_OPEN;
            when DOOR_OPEN =>
                if door_timer_done = '1' then
                    next_state <= DOOR_CLOSING;
                end if;
            when OUT_OF_SERVICE =>
                next_state <= IDLE;
        end case;
    end process;

    output_logic : process (state, local_request_valid, global_request_valid,
                            local_request_valid_floor, global_request_valid_floor,
                            request_at_current, up_pref, down_pref)
    begin
        load_local_request    <= local_request_valid and local_request_valid_floor;
        load_global_request   <= global_request_valid and global_request_valid_floor;
        clear_current_request <= '0';
        move_up               <= '0';
        move_down             <= '0';
        door_timer_load       <= '0';
        door_timer_enable     <= '0';
        direction_load        <= '0';
        next_direction        <= DIR_IDLE;
        service_done          <= '0';

        case state is
            when IDLE | DOOR_CLOSING =>
                if request_at_current = '0' then
                    if up_pref = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_UP;
                    elsif down_pref = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_DOWN;
                    elsif state = DOOR_CLOSING then
                        direction_load <= '1';
                        next_direction <= DIR_IDLE;
                    end if;
                end if;
            when MOVING_UP =>
                move_up <= not request_at_current;
            when MOVING_DOWN =>
                move_down <= not request_at_current;
            when DOOR_OPENING =>
                clear_current_request <= '1';
                door_timer_load       <= '1';
                service_done          <= '1';
            when DOOR_OPEN =>
                door_timer_enable <= '1';
            when OUT_OF_SERVICE =>
                null;
        end case;
    end process;

    current_state <= state;
end architecture;
