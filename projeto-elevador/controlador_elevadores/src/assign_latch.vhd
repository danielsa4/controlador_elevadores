library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity assign_latch is
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        latch_en   : in  std_logic;
        assign_en  : in  std_logic;
        in_idx     : in  natural range 0 to NUM_CALLS - 1;
        in_floor   : in  floor_code_t;
        in_dir     : in  direction_t;
        in_winner  : in  elevator_index_t;
        out_floor  : out floor_code_t;
        out_dir    : out direction_t;
        out_winner : out elevator_index_t;
        rr_ptr     : out natural range 0 to NUM_CALLS - 1
    );
end entity;

architecture rtl of assign_latch is
    signal floor_r  : floor_code_t := (others => '0');
    signal dir_r    : direction_t := DIR_IDLE;
    signal winner_r : elevator_index_t := 0;
    signal idx_r    : natural range 0 to NUM_CALLS - 1 := 0;
    signal ptr_r    : natural range 0 to NUM_CALLS - 1 := 0;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                floor_r  <= (others => '0');
                dir_r    <= DIR_IDLE;
                winner_r <= 0;
                idx_r    <= 0;
                ptr_r    <= 0;
            else
                if latch_en = '1' then
                    floor_r  <= in_floor;
                    dir_r    <= in_dir;
                    winner_r <= in_winner;
                    idx_r    <= in_idx;
                end if;
                if assign_en = '1' then
                    ptr_r <= (idx_r + 1) mod NUM_CALLS;
                end if;
            end if;
        end if;
    end process;

    out_floor  <= floor_r;
    out_dir    <= dir_r;
    out_winner <= winner_r;
    rr_ptr     <= ptr_r;
end architecture;
