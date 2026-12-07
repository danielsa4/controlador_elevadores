library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_building_controller is
end entity;

architecture sim of tb_building_controller is
    constant CLK_PERIOD : time := 10 ns;
    constant ZERO_REQ   : request_vector_t := (others => '0');

    type log_t is array (0 to 1023) of natural;
    type nat_array_t is array (0 to NUM_ELEVATORS - 1) of natural;

    signal clk                 : std_logic := '0';
    signal rst                 : std_logic := '1';
    signal sim_done            : boolean := false;
    signal hall_call_up        : request_vector_t := (others => '0');
    signal hall_call_down      : request_vector_t := (others => '0');
    signal local_request_valid : elevator_mask_t := (others => '0');
    signal local_request_floor : floor_array_t := (others => (others => '0'));

    signal current_floor       : floor_array_t;
    signal current_direction   : direction_array_t;
    signal current_state       : state_array_t;
    signal pending_requests    : request_array_t;
    signal service_done        : elevator_mask_t;
    signal serviced_floor      : floor_array_t;
    signal served_up           : elevator_mask_t;
    signal served_down         : elevator_mask_t;
    signal doors_open          : elevator_mask_t;
    signal invalid_local       : elevator_mask_t;
    signal invalid_global      : elevator_mask_t;
    signal assign_valid        : elevator_mask_t;
    signal assign_floor        : floor_code_t;
    signal assign_direction    : direction_t;
    signal hall_pending_up     : request_vector_t;
    signal hall_pending_down   : request_vector_t;

    signal cycles          : natural := 0;
    signal parallel_cycles : natural := 0;
    signal mon_errs        : natural := 0;
    signal up_moves        : nat_array_t := (others => 0);
    signal down_moves      : nat_array_t := (others => 0);

    signal as_count : natural := 0;
    signal as_elev  : log_t := (others => 0);
    signal as_floor : log_t := (others => 0);
    signal as_up    : log_t := (others => 0);

    signal sv_count : natural := 0;
    signal sv_elev  : log_t := (others => 0);
    signal sv_floor : log_t := (others => 0);
    signal sv_kind  : log_t := (others => 0);
    signal sv_cycle : log_t := (others => 0);
begin
    dut : entity work.building_controller
        port map (
            clk => clk, rst => rst,
            hall_call_up => hall_call_up, hall_call_down => hall_call_down,
            local_request_valid => local_request_valid, local_request_floor => local_request_floor,
            current_floor => current_floor, current_direction => current_direction,
            current_state => current_state, pending_requests => pending_requests,
            service_done => service_done, serviced_floor => serviced_floor,
            served_up => served_up, served_down => served_down, doors_open => doors_open,
            invalid_local => invalid_local, invalid_global => invalid_global,
            assign_valid => assign_valid, assign_floor => assign_floor,
            assign_direction => assign_direction,
            hall_pending_up => hall_pending_up, hall_pending_down => hall_pending_down
        );

    clock : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    monitor : process (clk)
        type int_array_t is array (0 to NUM_ELEVATORS - 1) of integer;
        variable prev_floor : int_array_t := (others => 0);
        variable cur        : integer;
        variable ups        : nat_array_t := (others => 0);
        variable downs      : nat_array_t := (others => 0);
        variable errs       : natural := 0;
        variable moving     : natural;
        variable n_assign   : natural;
        variable a_count    : natural := 0;
        variable s_count    : natural := 0;
        variable cyc        : natural := 0;
        variable par        : natural := 0;
        variable kind       : natural;
    begin
        if rising_edge(clk) and rst = '0' then
            cyc := cyc + 1;
            moving := 0;
            n_assign := 0;
            for e in 0 to NUM_ELEVATORS - 1 loop
                cur := to_integer(current_floor(e));
                if cur > TOP_FLOOR then
                    errs := errs + 1;
                    report "MONITOR: andar fora do intervalo valido" severity error;
                end if;
                if abs(cur - prev_floor(e)) > 1 then
                    errs := errs + 1;
                    report "MONITOR: salto de mais de um andar por ciclo" severity error;
                end if;
                if cur > prev_floor(e) then
                    ups(e) := ups(e) + 1;
                elsif cur < prev_floor(e) then
                    downs(e) := downs(e) + 1;
                end if;
                if cur /= prev_floor(e) and (current_state(e) = DOOR_OPENING
                   or current_state(e) = DOOR_OPEN or current_state(e) = DOOR_CLOSING) then
                    errs := errs + 1;
                    report "MONITOR: elevador se moveu com as portas abertas" severity error;
                end if;
                if current_state(e) = MOVING_UP or current_state(e) = MOVING_DOWN then
                    moving := moving + 1;
                end if;
                prev_floor(e) := cur;

                if assign_valid(e) = '1' then
                    n_assign := n_assign + 1;
                    as_elev(a_count)  <= e;
                    as_floor(a_count) <= to_integer(assign_floor);
                    if assign_direction = DIR_UP then
                        as_up(a_count) <= 1;
                    else
                        as_up(a_count) <= 0;
                    end if;
                    a_count := a_count + 1;
                end if;

                if service_done(e) = '1' then
                    kind := 0;
                    if served_up(e) = '1' then
                        kind := kind + 1;
                    end if;
                    if served_down(e) = '1' then
                        kind := kind + 2;
                    end if;
                    sv_elev(s_count)  <= e;
                    sv_floor(s_count) <= to_integer(serviced_floor(e));
                    sv_kind(s_count)  <= kind;
                    sv_cycle(s_count) <= cyc;
                    s_count := s_count + 1;
                end if;
            end loop;
            if n_assign > 1 then
                errs := errs + 1;
                report "MONITOR: chamada atribuida a mais de um elevador no mesmo ciclo" severity error;
            end if;
            if moving >= 2 then
                par := par + 1;
            end if;
            cycles          <= cyc;
            parallel_cycles <= par;
            up_moves        <= ups;
            down_moves      <= downs;
            as_count        <= a_count;
            sv_count        <= s_count;
            mon_errs        <= errs;
        end if;
    end process;

    stimulus : process
        variable errors     : natural := 0;
        variable base_s     : natural;
        variable base_a     : natural;
        variable ups0       : nat_array_t;
        variable downs0     : nat_array_t;
        variable par0       : natural;
        variable t_press    : natural;
        variable n          : natural;

        procedure check(cond : boolean; msg : string) is
        begin
            if not cond then
                errors := errors + 1;
                report "FALHA: " & msg severity error;
            end if;
        end procedure;

        procedure tick(k : natural := 1) is
        begin
            for i in 1 to k loop
                wait until rising_edge(clk);
            end loop;
            wait for 1 ns;
        end procedure;

        procedure local(e : natural; f : natural) is
        begin
            local_request_valid(e) <= '1';
            local_request_floor(e) <= to_unsigned(f, FLOOR_BITS);
            tick;
            local_request_valid(e) <= '0';
        end procedure;

        procedure hall_up(f : natural) is
        begin
            hall_call_up(f) <= '1';
            tick;
            hall_call_up(f) <= '0';
        end procedure;

        procedure hall_down(f : natural) is
        begin
            hall_call_down(f) <= '1';
            tick;
            hall_call_down(f) <= '0';
        end procedure;

        impure function all_idle return boolean is
        begin
            for e in 0 to NUM_ELEVATORS - 1 loop
                if current_state(e) /= IDLE or pending_requests(e) /= ZERO_REQ then
                    return false;
                end if;
            end loop;
            return hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ;
        end function;

        procedure wait_all_idle(limit : natural := 2500) is
            variable k : natural := 0;
        begin
            tick(8);
            while not all_idle and k < limit loop
                tick;
                k := k + 1;
            end loop;
            check(k < limit, "timeout aguardando todos os elevadores em IDLE");
        end procedure;

        procedure park(f0 : natural; f1 : natural; f2 : natural) is
        begin
            local_request_valid <= "111";
            local_request_floor(0) <= to_unsigned(f0, FLOOR_BITS);
            local_request_floor(1) <= to_unsigned(f1, FLOOR_BITS);
            local_request_floor(2) <= to_unsigned(f2, FLOOR_BITS);
            tick;
            local_request_valid <= "000";
            wait_all_idle;
        end procedure;

        procedure wait_floor(e : natural; f : natural; limit : natural := 200) is
            variable k : natural := 0;
        begin
            while to_integer(current_floor(e)) /= f and k < limit loop
                tick;
                k := k + 1;
            end loop;
            check(k < limit, "timeout aguardando elevador no andar " & integer'image(f));
        end procedure;

        impure function floor_of(e : natural) return natural is
        begin
            return to_integer(current_floor(e));
        end function;

        impure function served_n(from : natural; e : integer; fl : natural; kind : natural) return natural is
            variable k : natural := 0;
        begin
            for i in from to sv_count - 1 loop
                if sv_floor(i) = fl and sv_kind(i) = kind and (e < 0 or sv_elev(i) = e) then
                    k := k + 1;
                end if;
            end loop;
            return k;
        end function;

        impure function served_by(from : natural; e : natural) return natural is
            variable k : natural := 0;
        begin
            for i in from to sv_count - 1 loop
                if sv_elev(i) = e then
                    k := k + 1;
                end if;
            end loop;
            return k;
        end function;

        impure function first_idx(from : natural; e : natural; fl : natural) return natural is
        begin
            for i in from to sv_count - 1 loop
                if sv_elev(i) = e and sv_floor(i) = fl then
                    return i;
                end if;
            end loop;
            return 100000;
        end function;

        impure function assigned_n(from : natural; fl : natural; up : natural) return natural is
            variable k : natural := 0;
        begin
            for i in from to as_count - 1 loop
                if as_floor(i) = fl and as_up(i) = up then
                    k := k + 1;
                end if;
            end loop;
            return k;
        end function;
    begin
        report "=== INICIO: tb_building_controller ===" severity note;
        rst <= '1';
        tick(3);
        rst <= '0';
        tick(2);

        report "--- Cenario 1: inicializacao" severity note;
        for e in 0 to NUM_ELEVATORS - 1 loop
            check(floor_of(e) = 0, "andar inicial deve ser 0");
            check(current_state(e) = IDLE, "estado inicial deve ser IDLE");
            check(pending_requests(e) = ZERO_REQ, "nao deve haver pedidos pendentes");
            check(doors_open(e) = '0', "portas devem iniciar fechadas");
            check(current_direction(e) = DIR_IDLE, "direcao inicial deve ser IDLE");
        end loop;
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "nao deve haver chamada global pendente");
        check(assign_valid = "000" and as_count = 0, "nenhuma chamada deve estar atribuida");

        report "--- Cenario 2: solicitacao local simples (E0 -> 10)" severity note;
        base_s := sv_count;
        ups0 := up_moves;
        local(0, 10);
        check(pending_requests(0)(10) = '1', "E0 deve registrar o pedido do andar 10");
        wait_all_idle;
        check(served_n(base_s, 0, 10, 0) = 1 and sv_count = base_s + 1, "E0 deve atender o andar 10 uma vez");
        check(up_moves(0) - ups0(0) = 10, "E0 deve passar por 10 andares em sequencia");
        check(floor_of(0) = 10 and current_state(0) = IDLE, "E0 deve parar no 10 e voltar a IDLE");
        check(floor_of(1) = 0 and floor_of(2) = 0, "E1 e E2 nao devem se mover");

        report "--- Cenario 3: multiplas solicitacoes locais (E0: 5, 12, 20)" severity note;
        park(0, 0, 0);
        base_s := sv_count;
        downs0 := down_moves;
        local(0, 5);
        local(0, 12);
        local(0, 20);
        wait_all_idle;
        check(sv_count = base_s + 3, "devem ocorrer tres atendimentos");
        check(first_idx(base_s, 0, 5) < first_idx(base_s, 0, 12) and first_idx(base_s, 0, 12) < first_idx(base_s, 0, 20),
              "ordem de atendimento deve ser 5, 12, 20");
        check(down_moves(0) = downs0(0), "E0 nao deve descer entre os atendimentos");
        check(floor_of(0) = 20, "E0 deve terminar no andar 20");

        report "--- Cenario 4: direcoes opostas (E1: 15, depois 22 e 8)" severity note;
        park(20, 15, 0);
        base_s := sv_count;
        local(1, 17);
        tick(2);
        local(1, 22);
        local(1, 8);
        wait_all_idle;
        check(served_by(base_s, 1) = 3, "E1 deve realizar tres atendimentos");
        check(first_idx(base_s, 1, 17) < first_idx(base_s, 1, 22) and first_idx(base_s, 1, 22) < first_idx(base_s, 1, 8),
              "ordem de atendimento deve ser 17, 22, 8");
        check(floor_of(1) = 8, "E1 deve terminar no andar 8");

        report "--- Cenario 5: chamada global no mesmo andar" severity note;
        park(7, 8, 0);
        base_s := sv_count;
        base_a := as_count;
        ups0 := up_moves;
        downs0 := down_moves;
        hall_up(7);
        wait_all_idle;
        check(as_count = base_a + 1, "deve haver uma unica atribuicao");
        check(as_elev(base_a) = 0 and as_floor(base_a) = 7 and as_up(base_a) = 1, "chamada deve ser atribuida ao E0");
        check(up_moves(0) = ups0(0) and down_moves(0) = downs0(0), "E0 nao deve se mover verticalmente");
        check(served_n(base_s, 0, 7, 1) = 1 and sv_count = base_s + 1, "E0 deve abrir a porta no andar 7");
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "chamada deve ser removida apos o atendimento");

        report "--- Cenario 6: escolha por proximidade" severity note;
        park(2, 15, 28);
        base_s := sv_count;
        base_a := as_count;
        hall_up(12);
        wait_all_idle;
        check(as_count = base_a + 1 and as_elev(base_a) = 1 and as_floor(base_a) = 12, "chamada deve ir ao E1");
        check(served_n(base_s, 1, 12, 1) = 1 and sv_count = base_s + 1, "E1 deve atender o andar 12");
        check(served_by(base_s, 0) = 0 and served_by(base_s, 2) = 0, "E0 e E2 nao devem atender a chamada");
        check(floor_of(0) = 2 and floor_of(2) = 28 and floor_of(1) = 12, "posicoes finais incoerentes");

        report "--- Cenario 7: escolha por direcao" severity note;
        park(0, 30, 25);
        base_s := sv_count;
        base_a := as_count;
        local(1, 2);
        wait_floor(1, 20);
        local(0, 24);
        n := 0;
        while not (floor_of(0) = 4 and current_state(0) = MOVING_UP) and n < 100 loop
            tick;
            n := n + 1;
        end loop;
        check(n < 100, "E0 deveria estar no andar 4 subindo");
        check(current_state(1) = MOVING_DOWN and floor_of(1) < 20, "E1 deveria estar descendo");
        hall_up(9);
        wait_all_idle;
        check(as_count = base_a + 1, "deve haver uma unica atribuicao");
        check(as_elev(base_a) = 0 and as_floor(base_a) = 9 and as_up(base_a) = 1, "E0 subindo deve ser priorizado");
        check(served_n(base_s, 0, 9, 1) = 1, "E0 deve atender a chamada no andar 9 durante a subida");
        check(served_by(base_s, 2) = 0, "E2 nao deve atender nada");
        check(floor_of(0) = 24 and floor_of(1) = 2, "posicoes finais incoerentes");

        report "--- Cenario 9: empate entre elevadores" severity note;
        park(8, 12, 28);
        base_s := sv_count;
        base_a := as_count;
        hall_up(10);
        wait_all_idle;
        check(as_count = base_a + 1 and as_elev(base_a) = 0, "empate deve ser resolvido para o E0");
        check(served_n(base_s, 0, 10, 1) = 1 and served_by(base_s, 1) = 0, "somente o E0 deve atender");

        report "--- Cenario 8: chamadas concorrentes" severity note;
        park(0, 0, 0);
        base_s := sv_count;
        base_a := as_count;
        par0 := parallel_cycles;
        hall_up(3);
        tick(2);
        hall_down(11);
        tick(2);
        hall_up(19);
        tick(2);
        hall_down(27);
        wait_all_idle;
        check(as_count = base_a + 4, "devem ocorrer quatro atribuicoes");
        check(assigned_n(base_a, 3, 1) = 1 and assigned_n(base_a, 11, 0) = 1
              and assigned_n(base_a, 19, 1) = 1 and assigned_n(base_a, 27, 0) = 1,
              "cada chamada deve ser atribuida exatamente uma vez");
        check(served_n(base_s, -1, 3, 1) = 1 and served_n(base_s, -1, 11, 2) = 1
              and served_n(base_s, -1, 19, 1) = 1 and served_n(base_s, -1, 27, 2) = 1,
              "cada chamada deve ser atendida exatamente uma vez");
        check(parallel_cycles > par0, "ao menos dois elevadores devem operar em paralelo");
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "nenhuma chamada deve restar");

        report "--- Cenario 10: limites de andar" severity note;
        park(0, 32, 0);
        base_s := sv_count;
        ups0 := up_moves;
        downs0 := down_moves;
        local(0, 0);
        local(1, 32);
        wait_all_idle;
        check(floor_of(0) = 0 and down_moves(0) = downs0(0), "E0 nao pode descer abaixo do andar 0");
        check(floor_of(1) = 32 and up_moves(1) = ups0(1), "E1 nao pode subir acima do andar 32");
        check(served_n(base_s, 0, 0, 0) = 1 and served_n(base_s, 1, 32, 0) = 1, "pedidos nos extremos devem abrir a porta");
        base_a := as_count;
        hall_down(0);
        hall_up(32);
        tick(15);
        check(as_count = base_a, "descida no 0 e subida no 32 devem ser ignoradas");
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "chamadas invalidas nao devem ficar pendentes");
        for code in 33 to 63 loop
            local_request_valid(2) <= '1';
            local_request_floor(2) <= to_unsigned(code, FLOOR_BITS);
            wait for 2 ns;
            check(invalid_local(2) = '1', "codigo invalido deve ser sinalizado: " & integer'image(code));
            tick;
            local_request_valid(2) <= '0';
            check(pending_requests(2) = ZERO_REQ, "codigo invalido nao deve ser registrado: " & integer'image(code));
        end loop;
        tick(5);
        check(all_idle and floor_of(2) = 0, "codigos invalidos nao devem mover o elevador");

        report "--- Cenario 11: sobrecarga de solicitacoes" severity note;
        park(0, 0, 0);
        base_s := sv_count;
        base_a := as_count;
        local(0, 8);
        local(0, 16);
        tick(5);
        local(0, 12);
        hall_up(14);
        tick(2);
        hall_down(3);
        wait_all_idle;
        check(served_n(base_s, 0, 8, 0) = 1 and served_n(base_s, 0, 12, 0) = 1 and served_n(base_s, 0, 16, 0) = 1,
              "E0 deve atender os pedidos locais 8, 12 e 16");
        check(first_idx(base_s, 0, 8) < first_idx(base_s, 0, 12) and first_idx(base_s, 0, 12) < first_idx(base_s, 0, 16),
              "E0 deve atender 8, 12, 16 em ordem crescente");
        check(served_n(base_s, -1, 14, 1) = 1, "chamada de subida no 14 deve ser atendida uma vez");
        check(served_n(base_s, -1, 3, 2) = 1, "chamada de descida no 3 deve ser atendida uma vez");
        check(assigned_n(base_a, 14, 1) = 1 and assigned_n(base_a, 3, 0) = 1, "cada chamada global deve ser atribuida uma vez");
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "nenhuma chamada deve ser perdida");

        report "--- Cenario 12: ausencia de starvation" severity note;
        park(0, 0, 0);
        base_s := sv_count;
        t_press := cycles;
        hall_up(30);
        for i in 1 to 40 loop
            if i mod 2 = 0 then
                hall_up(2 + (i mod 7));
            else
                hall_down(2 + (i mod 7));
            end if;
            tick(11);
        end loop;
        wait_all_idle;
        check(served_n(base_s, -1, 30, 1) = 1, "chamada no andar 30 deve ser atendida");
        for i in base_s to sv_count - 1 loop
            if sv_floor(i) = 30 then
                check(sv_cycle(i) - t_press < 300, "chamada do andar 30 demorou demais");
                report "chamada do andar 30 atendida em " & integer'image(sv_cycle(i) - t_press) & " ciclos" severity note;
            end if;
        end loop;
        check(hall_pending_up = ZERO_REQ and hall_pending_down = ZERO_REQ, "nenhuma chamada deve restar");

        tick(5);
        check(mon_errs = 0, "monitor registrou violacoes");
        report "ciclos simulados: " & integer'image(cycles) severity note;
        if errors = 0 then
            report "=== SIMULACAO CONCLUIDA COM SUCESSO ===" severity note;
        else
            report "=== SIMULACAO FALHOU: " & integer'image(errors) & " erro(s) ===" severity failure;
        end if;
        sim_done <= true;
        wait;
    end process;
end architecture;
