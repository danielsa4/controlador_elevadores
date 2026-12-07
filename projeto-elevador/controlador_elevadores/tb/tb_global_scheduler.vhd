library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_global_scheduler is
end entity;

architecture sim of tb_global_scheduler is
    type log_t is array (0 to 255) of natural;

    signal clk              : std_logic := '0';
    signal rst              : std_logic := '1';
    signal sim_done         : boolean := false;
    signal hall_call_up     : request_vector_t := (others => '0');
    signal hall_call_down   : request_vector_t := (others => '0');
    signal elev_floor       : floor_array_t := (others => (others => '0'));
    signal elev_direction   : direction_array_t := (others => DIR_IDLE);
    signal elev_state       : state_array_t := (others => IDLE);
    signal elev_pending     : request_array_t := (others => (others => '0'));
    signal service_done     : elevator_mask_t := (others => '0');
    signal serviced_floor   : floor_array_t := (others => (others => '0'));
    signal served_up        : elevator_mask_t := (others => '0');
    signal served_down      : elevator_mask_t := (others => '0');
    signal assign_valid     : elevator_mask_t;
    signal assign_floor     : floor_code_t;
    signal assign_direction : direction_t;
    signal pending_up       : request_vector_t;
    signal pending_down     : request_vector_t;

    signal as_count : natural := 0;
    signal as_elev  : log_t := (others => 0);
    signal as_floor : log_t := (others => 0);
    signal as_up    : log_t := (others => 0);
    signal mon_errs : natural := 0;
begin
    dut : entity work.global_scheduler
        port map (
            clk => clk, rst => rst,
            hall_call_up => hall_call_up, hall_call_down => hall_call_down,
            elev_floor => elev_floor, elev_direction => elev_direction,
            elev_state => elev_state, elev_pending => elev_pending,
            service_done => service_done, serviced_floor => serviced_floor,
            served_up => served_up, served_down => served_down,
            assign_valid => assign_valid, assign_floor => assign_floor,
            assign_direction => assign_direction,
            pending_up => pending_up, pending_down => pending_down
        );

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

    monitor : process (clk)
        variable count : natural := 0;
        variable errs  : natural := 0;
        variable n     : natural;
    begin
        if rising_edge(clk) and rst = '0' then
            n := 0;
            for e in 0 to NUM_ELEVATORS - 1 loop
                if assign_valid(e) = '1' then
                    n := n + 1;
                    as_elev(count)  <= e;
                    as_floor(count) <= to_integer(assign_floor);
                    if assign_direction = DIR_UP then
                        as_up(count) <= 1;
                    else
                        as_up(count) <= 0;
                    end if;
                end if;
            end loop;
            if n > 1 then
                errs := errs + 1;
                report "MONITOR: chamada atribuida a mais de um elevador no mesmo ciclo" severity error;
            end if;
            count := count + n;
            as_count <= count;
            mon_errs <= errs;
        end if;
    end process;

    stimulus : process
        variable errors : natural := 0;
        variable base   : natural;
        variable owner  : natural;
        variable fl     : natural;
        variable upflag : natural;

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

        procedure set_elev(e : natural; f : natural; d : direction_t; s : elevator_state_t) is
        begin
            elev_floor(e)     <= to_unsigned(f, FLOOR_BITS);
            elev_direction(e) <= d;
            elev_state(e)     <= s;
            elev_pending(e)   <= (others => '0');
        end procedure;

        procedure press_up(f : natural) is
        begin
            hall_call_up(f) <= '1';
            tick;
            hall_call_up(f) <= '0';
        end procedure;

        procedure press_down(f : natural) is
        begin
            hall_call_down(f) <= '1';
            tick;
            hall_call_down(f) <= '0';
        end procedure;

        procedure finish_call(e : natural; f : natural; up : boolean) is
        begin
            service_done(e)   <= '1';
            serviced_floor(e) <= to_unsigned(f, FLOOR_BITS);
            if up then
                served_up(e) <= '1';
            else
                served_down(e) <= '1';
            end if;
            tick;
            service_done(e) <= '0';
            served_up(e)    <= '0';
            served_down(e)  <= '0';
        end procedure;

        impure function no_hall_pending return boolean is
        begin
            return pending_up = (pending_up'range => '0') and pending_down = (pending_down'range => '0');
        end function;
    begin
        report "=== INICIO: tb_global_scheduler ===" severity note;
        tick(3);
        rst <= '0';
        tick(2);

        report "--- Reset: nenhuma chamada pendente ou atribuida" severity note;
        check(no_hall_pending, "nao deve haver chamadas pendentes apos reset");
        check(assign_valid = "000", "nenhuma atribuicao apos reset");

        report "--- Cenario 5: chamada no andar do elevador parado" severity note;
        set_elev(0, 7, DIR_IDLE, IDLE);
        set_elev(1, 15, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(7);
        tick(8);
        check(as_count = base + 1, "deve haver uma unica atribuicao");
        check(as_elev(base) = 0 and as_floor(base) = 7 and as_up(base) = 1, "deve atribuir subida no 7 ao E0");
        check(pending_up(7) = '1', "chamada deve permanecer pendente ate o atendimento");
        tick(10);
        check(as_count = base + 1, "chamada atribuida nao deve ser reatribuida");
        finish_call(0, 7, true);
        tick(2);
        check(no_hall_pending, "chamada deve ser removida apos o atendimento");

        report "--- Cenario 6: escolha por proximidade" severity note;
        set_elev(0, 2, DIR_IDLE, IDLE);
        set_elev(1, 15, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(12);
        tick(8);
        check(as_count = base + 1, "deve haver uma unica atribuicao");
        check(as_elev(base) = 1 and as_floor(base) = 12, "deve atribuir ao E1");
        finish_call(1, 12, true);
        tick(2);
        check(no_hall_pending, "nao deve restar chamada");

        report "--- Cenario 7: escolha por direcao" severity note;
        set_elev(0, 4, DIR_UP, MOVING_UP);
        set_elev(1, 14, DIR_DOWN, MOVING_DOWN);
        set_elev(2, 25, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(9);
        tick(8);
        check(as_count = base + 1, "deve haver uma unica atribuicao");
        check(as_elev(base) = 0 and as_floor(base) = 9 and as_up(base) = 1, "E0 subindo deve ser priorizado");
        finish_call(0, 9, true);
        tick(2);

        report "--- Cenario 7b: a direcao decide mesmo com elevador mais distante" severity note;
        set_elev(0, 2, DIR_UP, MOVING_UP);
        set_elev(1, 8, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(9);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 0, "E0 subindo deve vencer o E1 parado mais proximo");
        finish_call(0, 9, true);
        tick(2);

        report "--- Cenario 7c: direcao incompativel nao e priorizada" severity note;
        set_elev(0, 2, DIR_UP, MOVING_UP);
        set_elev(1, 8, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_down(9);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 1, "chamada de descida deve ir ao E1 parado mais proximo");
        finish_call(1, 9, false);
        tick(2);

        report "--- Cenario 7d: elevador que ja passou do andar nao e priorizado" severity note;
        set_elev(0, 12, DIR_UP, MOVING_UP);
        set_elev(1, 8, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(9);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 1, "E0 acima do andar da chamada nao deve ser priorizado");
        finish_call(1, 9, true);
        tick(2);

        report "--- Cenario 9: empate" severity note;
        set_elev(0, 8, DIR_IDLE, IDLE);
        set_elev(1, 12, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(10);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 0, "empate deve ir para o menor indice (E0)");
        finish_call(0, 10, true);
        base := as_count;
        press_down(10);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 0 and as_up(base) = 0, "empate em chamada de descida tambem vai ao E0");
        finish_call(0, 10, false);
        tick(2);
        check(no_hall_pending, "nao deve restar chamada");

        report "--- Regra 7: elevador fora de servico" severity note;
        set_elev(0, 7, DIR_IDLE, OUT_OF_SERVICE);
        set_elev(1, 15, DIR_IDLE, IDLE);
        set_elev(2, 28, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_up(7);
        tick(8);
        check(as_count = base + 1 and as_elev(base) = 1, "E0 fora de servico nao pode receber chamada");
        finish_call(1, 7, true);
        tick(2);

        report "--- Chamadas invalidas ignoradas" severity note;
        set_elev(0, 0, DIR_IDLE, IDLE);
        set_elev(1, 0, DIR_IDLE, IDLE);
        set_elev(2, 0, DIR_IDLE, IDLE);
        tick(2);
        base := as_count;
        press_down(0);
        press_up(32);
        tick(10);
        check(as_count = base, "descida no 0 e subida no 32 nao geram atribuicao");
        check(no_hall_pending, "chamadas invalidas nao devem ficar pendentes");

        report "--- Cenario 8: chamadas concorrentes" severity note;
        base := as_count;
        hall_call_up(3)    <= '1';
        hall_call_down(11) <= '1';
        hall_call_up(19)   <= '1';
        hall_call_down(27) <= '1';
        tick;
        hall_call_up(3)    <= '0';
        hall_call_down(11) <= '0';
        hall_call_up(19)   <= '0';
        hall_call_down(27) <= '0';
        tick(2);
        check(pending_up(3) = '1' and pending_up(19) = '1', "chamadas de subida devem ser registradas");
        check(pending_down(11) = '1' and pending_down(27) = '1', "chamadas de descida devem ser registradas");
        tick(20);
        check(as_count = base + 4, "devem ocorrer exatamente quatro atribuicoes");
        for i in 0 to 3 loop
            for j in i + 1 to 3 loop
                check(not (as_floor(base + i) = as_floor(base + j) and as_up(base + i) = as_up(base + j)),
                      "chamada atribuida mais de uma vez");
            end loop;
        end loop;
        check(pending_up(3) = '1' and pending_down(27) = '1', "chamadas devem permanecer pendentes ate o atendimento");
        for i in 0 to 3 loop
            owner  := as_elev(base + i);
            fl     := as_floor(base + i);
            upflag := as_up(base + i);
            finish_call(owner, fl, upflag = 1);
            if i < 3 then
                check(not no_hall_pending, "ainda deve haver chamadas pendentes");
            end if;
        end loop;
        tick(2);
        check(no_hall_pending, "todas as chamadas devem ser removidas apos o atendimento");

        report "--- Botao mantido pressionado" severity note;
        base := as_count;
        hall_call_up(5) <= '1';
        tick(30);
        check(as_count = base + 1, "botao mantido deve gerar uma unica atribuicao");
        finish_call(as_elev(base), 5, true);
        tick(10);
        check(no_hall_pending, "botao mantido nao deve ser registrado de novo apos o atendimento");
        check(as_count = base + 1, "nao deve haver nova atribuicao");
        hall_call_up(5) <= '0';
        tick(3);
        press_up(5);
        tick(8);
        check(as_count = base + 2, "novo acionamento deve gerar nova atribuicao");
        finish_call(as_elev(base + 1), 5, true);
        tick(2);

        tick(5);
        check(mon_errs = 0, "monitor registrou violacoes");
        if errors = 0 then
            report "=== SIMULACAO CONCLUIDA COM SUCESSO ===" severity note;
        else
            report "=== SIMULACAO FALHOU: " & integer'image(errors) & " erro(s) ===" severity failure;
        end if;
        sim_done <= true;
        wait;
    end process;
end architecture;
