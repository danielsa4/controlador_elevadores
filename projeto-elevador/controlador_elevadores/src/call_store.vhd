library ieee;
use ieee.std_logic_1164.all;
use work.elevator_pkg.all;

entity call_store is
    port (
        clk              : in  std_logic;
        rst              : in  std_logic;
        new_up           : in  request_vector_t;
        new_down         : in  request_vector_t;
        clr_up           : in  request_array_t;
        clr_down         : in  request_array_t;
        assign_en        : in  std_logic;
        assign_elevator  : in  elevator_index_t;
        assign_up_mask   : in  request_vector_t;
        assign_down_mask : in  request_vector_t;
        pend_up          : out request_vector_t;
        pend_down        : out request_vector_t;
        free_up          : out request_vector_t;
        free_down        : out request_vector_t
    );
end entity;

architecture rtl of call_store is
    signal pu     : request_vector_t := (others => '0');
    signal pd     : request_vector_t := (others => '0');
    signal au     : request_array_t := (others => (others => '0'));
    signal ad     : request_array_t := (others => (others => '0'));
    signal any_au : request_vector_t;
    signal any_ad : request_vector_t;
begin
    process (au, ad)
        variable ou : request_vector_t;
        variable od : request_vector_t;
    begin
        ou := (others => '0');
        od := (others => '0');
        for e in 0 to NUM_ELEVATORS - 1 loop
            ou := ou or au(e);
            od := od or ad(e);
        end loop;
        any_au <= ou;
        any_ad <= od;
    end process;

    process (clk)
        variable cu : request_vector_t;
        variable cd : request_vector_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pu <= (others => '0');
                pd <= (others => '0');
                au <= (others => (others => '0'));
                ad <= (others => (others => '0'));
            else
                cu := (others => '0');
                cd := (others => '0');
                for e in 0 to NUM_ELEVATORS - 1 loop
                    cu := cu or clr_up(e);
                    cd := cd or clr_down(e);
                end loop;
                pu <= (pu and not cu) or new_up;
                pd <= (pd and not cd) or new_down;
                for e in 0 to NUM_ELEVATORS - 1 loop
                    au(e) <= au(e) and not clr_up(e);
                    ad(e) <= ad(e) and not clr_down(e);
                    if assign_en = '1' and assign_elevator = e then
                        au(e) <= (au(e) and not clr_up(e)) or assign_up_mask;
                        ad(e) <= (ad(e) and not clr_down(e)) or assign_down_mask;
                    end if;
                end loop;
            end if;
        end if;
    end process;

    pend_up   <= pu;
    pend_down <= pd;
    free_up   <= pu and not any_au;
    free_down <= pd and not any_ad;
end architecture;
