library ieee;
use ieee.std_logic_1164.all;
use work.elevator_pkg.all;

entity scheduler_control is
    port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        any_call     : in  std_logic;
        any_eligible : in  std_logic;
        latch_en     : out std_logic;
        assign_en    : out std_logic;
        sched_state  : out scheduler_state_t
    );
end entity;

architecture rtl of scheduler_control is
    signal state      : scheduler_state_t := SCHED_WAIT;
    signal next_state : scheduler_state_t;
begin
    state_reg : process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= SCHED_WAIT;
            else
                state <= next_state;
            end if;
        end if;
    end process;

    next_state_logic : process (state, any_call, any_eligible)
    begin
        next_state <= state;
        case state is
            when SCHED_WAIT =>
                if any_call = '1' and any_eligible = '1' then
                    next_state <= SCHED_LATCH;
                end if;
            when SCHED_LATCH =>
                next_state <= SCHED_ASSIGN;
            when SCHED_ASSIGN =>
                next_state <= SCHED_WAIT;
        end case;
    end process;

    latch_en    <= '1' when state = SCHED_LATCH else '0';
    assign_en   <= '1' when state = SCHED_ASSIGN else '0';
    sched_state <= state;
end architecture;
