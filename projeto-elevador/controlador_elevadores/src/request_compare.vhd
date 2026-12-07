library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity request_compare is
    port (
        floor              : in  floor_code_t;
        direction          : in  direction_t;
        local_req          : in  request_vector_t;
        up_req             : in  request_vector_t;
        down_req           : in  request_vector_t;
        request_at_current : out std_logic;
        request_above      : out std_logic;
        request_below      : out std_logic;
        served_up          : out std_logic;
        served_down        : out std_logic
    );
end entity;

architecture rtl of request_compare is
    signal all_req       : request_vector_t;
    signal above_s       : std_logic;
    signal below_s       : std_logic;
    signal local_here    : std_logic;
    signal up_here       : std_logic;
    signal down_here     : std_logic;
    signal up_ok         : std_logic;
    signal down_ok       : std_logic;
    signal served_up_s   : std_logic;
    signal served_down_s : std_logic;
begin
    all_req <= local_req or up_req or down_req;

    above_s <= any_set(all_req and mask_above(floor));
    below_s <= any_set(all_req and mask_below(floor));

    local_here <= any_set(local_req and floor_mask(floor));
    up_here    <= any_set(up_req and floor_mask(floor));
    down_here  <= any_set(down_req and floor_mask(floor));

    up_ok   <= '1' when direction /= DIR_DOWN or below_s = '0' else '0';
    down_ok <= '1' when direction /= DIR_UP or above_s = '0' else '0';

    served_up_s   <= up_here and up_ok;
    served_down_s <= down_here and down_ok;

    request_at_current <= local_here or served_up_s or served_down_s;
    request_above      <= above_s;
    request_below      <= below_s;
    served_up          <= served_up_s;
    served_down        <= served_down_s;
end architecture;
