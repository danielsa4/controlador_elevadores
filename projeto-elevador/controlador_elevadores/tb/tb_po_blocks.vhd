library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_po_blocks is
end entity;

architecture sim of tb_po_blocks is
    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal sim_done  : boolean := false;

    signal move_up   : std_logic := '0';
    signal move_down : std_logic := '0';
    signal floor     : floor_code_t;

    signal set_en    : std_logic := '0';
    signal set_floor : floor_code_t := (others => '0');
    signal clr_en    : std_logic := '0';
    signal clr_floor : floor_code_t := (others => '0');
    signal req_q     : request_vector_t;

    signal t_load    : std_logic := '0';
    signal t_enable  : std_logic := '0';
    signal t_done    : std_logic;

    signal cmp_floor : floor_code_t := (others => '0');
    signal cmp_dir   : direction_t := DIR_IDLE;
    signal cmp_local : request_vector_t := (others => '0');
    signal cmp_up    : request_vector_t := (others => '0');
    signal cmp_down  : request_vector_t := (others => '0');
    signal at_cur    : std_logic;
    signal above     : std_logic;
    signal below     : std_logic;
    signal s_up      : std_logic;
    signal s_down    : std_logic;

    signal v_floor   : floor_code_t := (others => '0');
    signal v_valid   : std_logic;
begin
    cnt : entity work.floor_counter
        port map (clk => clk, rst => rst, move_up => move_up, move_down => move_down, floor => floor);

    reqr : entity work.request_reg
        port map (clk => clk, rst => rst, set_en => set_en, set_floor => set_floor,
                  clr_en => clr_en, clr_floor => clr_floor, q => req_q);

    tmr : entity work.door_timer
        port map (clk => clk, rst => rst, load => t_load, enable => t_enable, done => t_done);

    cmp : entity work.request_compare
        port map (floor => cmp_floor, direction => cmp_dir,
                  local_req => cmp_local, up_req => cmp_up, down_req => cmp_down,
                  request_at_current => at_cur, request_above => above, request_below => below,
                  served_up => s_up, served_down => s_down);

    val : entity work.floor_validator
        port map (floor => v_floor, valid => v_valid);

    clock : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
        end loop;
        wait;
    end process;

    stimulus : process
        variable errors : natural := 0;

        procedure check(cond : boolean; msg : string) is
        begin
            if not cond then
                errors := errors + 1;
                report "FALHA: " & msg severity error;
            end if;
        end procedure;

        procedure tick(n : natural := 1) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
            wait for 1 ns;
        end procedure;

        function fl(n : natural) return floor_code_t is
        begin
            return to_unsigned(n, FLOOR_BITS);
        end function;

        function bit_at(v : request_vector_t; n : natural) return std_logic is
        begin
            return v(n);
        end function;
    begin
        report "=== INICIO: tb_po_blocks ===" severity note;
        tick(2);
        rst <= '0';
        tick;

        report "--- floor_validator" severity note;
        for n in 0 to 63 loop
            v_floor <= fl(n);
            wait for 1 ns;
            if n <= 32 then
                check(v_valid = '1', "andar valido rejeitado: " & integer'image(n));
            else
                check(v_valid = '0', "andar invalido aceito: " & integer'image(n));
            end if;
        end loop;

        report "--- floor_counter" severity note;
        check(to_integer(floor) = 0, "contador deve resetar em 0");
        move_down <= '1';
        tick(3);
        check(to_integer(floor) = 0, "nao pode decrementar abaixo de 0");
        move_down <= '0';
        move_up <= '1';
        tick(5);
        check(to_integer(floor) = 5, "deve incrementar 1 por ciclo");
        move_up <= '1';
        move_down <= '1';
        tick(2);
        check(to_integer(floor) = 5, "up e down simultaneos nao devem mover");
        move_down <= '0';
        tick(40);
        check(to_integer(floor) = 32, "deve saturar em 32");
        move_up <= '0';
        move_down <= '1';
        tick(2);
        check(to_integer(floor) = 30, "deve decrementar 1 por ciclo");
        move_down <= '0';

        report "--- request_reg" severity note;
        check(req_q = (req_q'range => '0'), "vetor deve resetar zerado");
        set_en <= '1';
        set_floor <= fl(7);
        tick;
        set_floor <= fl(20);
        tick;
        set_en <= '0';
        check(req_q(7) = '1' and req_q(20) = '1', "pedidos devem ser registrados");
        check(req_q(8) = '0' and req_q(0) = '0' and req_q(32) = '0', "bits nao pedidos devem ficar em 0");
        clr_en <= '1';
        clr_floor <= fl(7);
        tick;
        clr_en <= '0';
        check(req_q(7) = '0' and req_q(20) = '1', "limpeza deve afetar apenas o andar indicado");
        set_en <= '1';
        set_floor <= fl(0);
        tick;
        set_floor <= fl(32);
        tick;
        set_en <= '0';
        check(req_q(0) = '1' and req_q(32) = '1', "extremos 0 e 32 devem ser registrados");
        set_en <= '1';
        set_floor <= fl(40);
        tick;
        set_floor <= fl(63);
        tick;
        set_en <= '0';
        check(req_q(0) = '1' and req_q(20) = '1' and req_q(32) = '1', "codigo invalido nao deve alterar o vetor");
        set_en <= '1';
        clr_en <= '1';
        set_floor <= fl(12);
        clr_floor <= fl(12);
        tick;
        set_en <= '0';
        clr_en <= '0';
        check(req_q(12) = '1', "set deve ter prioridade sobre clear no mesmo ciclo");

        report "--- door_timer" severity note;
        check(t_done = '1', "temporizador ocioso deve indicar done");
        t_load <= '1';
        tick;
        t_load <= '0';
        check(t_done = '0', "apos load nao deve estar done");
        t_enable <= '1';
        for i in 1 to DOOR_OPEN_TIME - 1 loop
            tick;
            check(t_done = '0', "ainda nao deve estar done");
        end loop;
        tick;
        check(t_done = '1', "deve chegar a done apos DOOR_OPEN_TIME ciclos");
        tick(3);
        check(t_done = '1', "deve permanecer em done");
        t_enable <= '0';

        report "--- request_compare" severity note;
        cmp_floor <= fl(10);
        cmp_dir   <= DIR_IDLE;
        cmp_local <= (others => '0');
        cmp_up    <= (others => '0');
        cmp_down  <= (others => '0');
        wait for 1 ns;
        check(at_cur = '0' and above = '0' and below = '0', "sem pedidos: tudo em 0");
        cmp_local(12) <= '1';
        wait for 1 ns;
        check(above = '1' and below = '0' and at_cur = '0', "pedido no 12: acima");
        cmp_local(12) <= '0';
        cmp_local(7) <= '1';
        wait for 1 ns;
        check(above = '0' and below = '1' and at_cur = '0', "pedido no 7: abaixo");
        cmp_local(10) <= '1';
        wait for 1 ns;
        check(at_cur = '1', "pedido local no andar atual");
        cmp_local <= (others => '0');
        cmp_down(10) <= '1';
        cmp_local(20) <= '1';
        cmp_dir <= DIR_UP;
        wait for 1 ns;
        check(at_cur = '0' and s_down = '0', "subindo com pedidos acima: nao atende descida");
        cmp_local(20) <= '0';
        wait for 1 ns;
        check(at_cur = '1' and s_down = '1', "subindo sem pedidos acima: atende descida");
        cmp_down <= (others => '0');
        cmp_up(10) <= '1';
        cmp_local(2) <= '1';
        cmp_dir <= DIR_DOWN;
        wait for 1 ns;
        check(at_cur = '0' and s_up = '0', "descendo com pedidos abaixo: nao atende subida");
        cmp_local(2) <= '0';
        wait for 1 ns;
        check(at_cur = '1' and s_up = '1', "descendo sem pedidos abaixo: atende subida");
        cmp_dir <= DIR_IDLE;
        cmp_local(2) <= '1';
        wait for 1 ns;
        check(at_cur = '1' and s_up = '1', "parado: atende qualquer chamada no andar");

        tick(2);
        if errors = 0 then
            report "=== SIMULACAO CONCLUIDA COM SUCESSO ===" severity note;
        else
            report "=== SIMULACAO FALHOU: " & integer'image(errors) & " erro(s) ===" severity failure;
        end if;
        sim_done <= true;
        wait;
    end process;
end architecture;
