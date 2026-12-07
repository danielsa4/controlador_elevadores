library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_elevator_controller is
end entity;

architecture sim of tb_elevator_controller is
    constant CLK_PERIOD : time := 10 ns;

    type log_t is array (0 to 255) of natural;

    signal clk                    : std_logic := '0';
    signal rst                    : std_logic := '1';
    signal local_request_valid    : std_logic := '0';
    signal local_request_floor    : floor_code_t := (others => '0');
    signal assigned_request_valid : std_logic := '0';
    signal assigned_request_floor : floor_code_t := (others => '0');
    signal assigned_direction     : direction_t := DIR_IDLE;

    signal current_floor     : floor_code_t;
    signal current_direction : direction_t;
    signal current_state     : elevator_state_t;
    signal pending_requests  : request_vector_t;
    signal service_done      : std_logic;
    signal serviced_floor    : floor_code_t;
    signal doors_open        : std_logic;
    signal served_up         : std_logic;
    signal served_down       : std_logic;
    signal invalid_local     : std_logic;
    signal invalid_global    : std_logic;

    signal sim_done   : boolean := false;
    signal svc_log    : log_t := (others => 0);
    signal svc_up_log : log_t := (others => 0);
    signal svc_dn_log : log_t := (others => 0);
    signal svc_count  : natural := 0;
    signal up_moves   : natural := 0;
    signal down_moves : natural := 0;
    signal mon_errors : natural := 0;
begin
    dut : entity work.elevator_controller
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => local_request_valid,
            local_request_floor    => local_request_floor,
            assigned_request_valid => assigned_request_valid,
            assigned_request_floor => assigned_request_floor,
            assigned_direction     => assigned_direction,
            current_floor          => current_floor,
            current_direction      => current_direction,
            current_state          => current_state,
            pending_requests       => pending_requests,
            service_done           => service_done,
            serviced_floor         => serviced_floor,
            doors_open             => doors_open,
            served_up              => served_up,
            served_down            => served_down,
            invalid_local          => invalid_local,
            invalid_global         => invalid_global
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
        variable prev_floor : integer := 0;
        variable cur        : integer;
        variable count      : natural := 0;
        variable ups        : natural := 0;
        variable downs      : natural := 0;
        variable errs       : natural := 0;
    begin
        if rising_edge(clk) and rst = '0' then
            cur := to_integer(current_floor);
            if cur > TOP_FLOOR then
                errs := errs + 1;
                report "MONITOR: andar fora do intervalo valido" severity error;
            end if;
            if abs(cur - prev_floor) > 1 then
                errs := errs + 1;
                report "MONITOR: salto de mais de um andar por ciclo" severity error;
            end if;
            if cur > prev_floor then
                ups := ups + 1;
            elsif cur < prev_floor then
                downs := downs + 1;
            end if;
            if cur /= prev_floor and (current_state = DOOR_OPENING or current_state = DOOR_OPEN
                                      or current_state = DOOR_CLOSING) then
                errs := errs + 1;
                report "MONITOR: elevador se moveu com as portas abertas" severity error;
            end if;
            if service_done = '1' then
                svc_log(count)    <= to_integer(serviced_floor);
                svc_up_log(count) <= 1 when served_up = '1' else 0;
                svc_dn_log(count) <= 1 when served_down = '1' else 0;
                count := count + 1;
            end if;
            prev_floor := cur;
            svc_count  <= count;
            up_moves   <= ups;
            down_moves <= downs;
            mon_errors <= errs;
        end if;
    end process;

    stimulus : process
        variable errors : natural := 0;
        variable base   : natural;
        variable ups0   : natural;
        variable downs0 : natural;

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

        procedure pulse_local(f : natural) is
        begin
            local_request_valid <= '1';
            local_request_floor <= to_unsigned(f, FLOOR_BITS);
            tick;
            local_request_valid <= '0';
        end procedure;

        procedure pulse_assigned(f : natural; d : direction_t) is
        begin
            assigned_request_valid <= '1';
            assigned_request_floor <= to_unsigned(f, FLOOR_BITS);
            assigned_direction     <= d;
            tick;
            assigned_request_valid <= '0';
            assigned_direction     <= DIR_IDLE;
        end procedure;

        procedure wait_idle(limit : natural := 600) is
            variable n : natural := 0;
        begin
            tick(3);
            while current_state /= IDLE and n < limit loop
                tick;
                n := n + 1;
            end loop;
            check(n < limit, "timeout aguardando IDLE");
        end procedure;

        impure function floor_is(f : natural) return boolean is
        begin
            return to_integer(current_floor) = f;
        end function;

        impure function no_pending return boolean is
        begin
            return pending_requests = (pending_requests'range => '0');
        end function;
    begin
        report "=== INICIO: tb_elevator_controller ===" severity note;
        rst <= '1';
        tick(3);
        rst <= '0';
        tick(2);

        report "--- Cenario 1: inicializacao" severity note;
        check(floor_is(0), "andar inicial deve ser 0");
        check(current_state = IDLE, "estado inicial deve ser IDLE");
        check(no_pending, "nao deve haver pedidos pendentes");
        check(doors_open = '0', "portas devem iniciar fechadas");
        check(current_direction = DIR_IDLE, "direcao inicial deve ser IDLE");
        check(service_done = '0', "service_done deve iniciar em 0");

        report "--- Cenario 2: solicitacao local simples (andar 10)" severity note;
        base := svc_count;
        ups0 := up_moves;
        pulse_local(10);
        check(pending_requests(10) = '1', "pedido do andar 10 deve ser registrado");
        tick(2);
        check(current_state = MOVING_UP, "deve iniciar movimento ascendente");
        wait_idle;
        check(svc_count = base + 1, "deve haver um unico atendimento");
        check(svc_log(base) = 10, "atendimento deve ocorrer no andar 10");
        check(up_moves - ups0 = 10, "deve subir exatamente 10 andares");
        check(floor_is(10), "deve parar no andar 10");
        check(no_pending, "pedido do andar 10 deve ser removido");
        check(current_state = IDLE, "deve retornar a IDLE");

        report "--- Cenario 3: multiplas solicitacoes locais (5, 12, 20)" severity note;
        pulse_local(0);
        wait_idle;
        check(floor_is(0), "deve estar no andar 0 antes do cenario");
        base   := svc_count;
        downs0 := down_moves;
        pulse_local(5);
        pulse_local(12);
        pulse_local(20);
        wait_idle;
        check(svc_count = base + 3, "devem ocorrer tres atendimentos");
        check(svc_log(base) = 5 and svc_log(base + 1) = 12 and svc_log(base + 2) = 20,
              "ordem de atendimento deve ser 5, 12, 20");
        check(down_moves = downs0, "nao deve descer durante o cenario");
        check(no_pending, "nao deve restar pedido pendente");
        check(floor_is(20), "deve terminar no andar 20");

        report "--- Cenario 4: direcoes opostas (15 -> 22 e 8)" severity note;
        pulse_local(15);
        wait_idle;
        check(floor_is(15), "deve estar no andar 15");
        base := svc_count;
        pulse_local(17);
        tick(2);
        pulse_local(22);
        pulse_local(8);
        wait_idle;
        check(svc_count = base + 3, "devem ocorrer tres atendimentos");
        check(svc_log(base) = 17 and svc_log(base + 1) = 22 and svc_log(base + 2) = 8,
              "ordem deve ser 17, 22, 8");
        check(floor_is(8), "deve terminar no andar 8");
        check(no_pending, "nao deve restar pedido pendente");

        report "--- Cenario 10: limites de andar" severity note;
        pulse_local(0);
        wait_idle;
        base   := svc_count;
        downs0 := down_moves;
        pulse_local(0);
        wait_idle;
        check(floor_is(0), "deve permanecer no andar 0");
        check(down_moves = downs0, "nao pode descer abaixo do andar 0");
        check(svc_count = base + 1 and svc_log(base) = 0, "pedido para o andar atual deve abrir a porta");

        for code in 33 to 63 loop
            local_request_valid <= '1';
            local_request_floor <= to_unsigned(code, FLOOR_BITS);
            wait for 2 ns;
            check(invalid_local = '1', "codigo invalido deve ser sinalizado: " & integer'image(code));
            tick;
            local_request_valid <= '0';
            check(no_pending, "codigo invalido nao deve ser registrado: " & integer'image(code));
        end loop;
        tick(3);
        check(current_state = IDLE and floor_is(0), "codigos invalidos nao devem mover o elevador");

        assigned_request_valid <= '1';
        assigned_request_floor <= to_unsigned(0, FLOOR_BITS);
        assigned_direction     <= DIR_DOWN;
        wait for 2 ns;
        check(invalid_global = '1', "descida no andar 0 deve ser invalida");
        tick;
        assigned_request_floor <= to_unsigned(32, FLOOR_BITS);
        assigned_direction     <= DIR_UP;
        wait for 2 ns;
        check(invalid_global = '1', "subida no andar 32 deve ser invalida");
        tick;
        assigned_request_floor <= to_unsigned(10, FLOOR_BITS);
        assigned_direction     <= DIR_IDLE;
        wait for 2 ns;
        check(invalid_global = '1', "chamada sem direcao deve ser invalida");
        tick;
        assigned_request_floor <= to_unsigned(40, FLOOR_BITS);
        assigned_direction     <= DIR_UP;
        wait for 2 ns;
        check(invalid_global = '1', "chamada global para andar 40 deve ser invalida");
        tick;
        assigned_request_valid <= '0';
        assigned_direction     <= DIR_IDLE;
        tick(3);
        check(no_pending and current_state = IDLE, "chamadas globais invalidas nao devem ser registradas");

        pulse_local(32);
        wait_idle;
        check(floor_is(32), "deve chegar ao andar 32");
        base   := svc_count;
        ups0   := up_moves;
        pulse_local(32);
        wait_idle;
        check(floor_is(32) and up_moves = ups0, "nao pode subir acima do andar 32");
        check(svc_count = base + 1 and svc_log(base) = 32, "pedido para o andar 32 deve abrir a porta");

        report "--- Extra: chamada global atribuida (descida no 25)" severity note;
        base := svc_count;
        pulse_assigned(25, DIR_DOWN);
        check(pending_requests(25) = '1', "chamada global deve ser registrada");
        wait_idle;
        check(svc_count = base + 1 and svc_log(base) = 25, "chamada global deve ser atendida no andar 25");
        check(svc_dn_log(base) = 1 and svc_up_log(base) = 0, "deve indicar atendimento de descida");
        check(no_pending, "chamada global deve ser removida apos o atendimento");

        report "--- Extra: chamada de descida nao interrompe a subida" severity note;
        pulse_local(5);
        wait_idle;
        base := svc_count;
        pulse_local(20);
        tick(2);
        pulse_assigned(12, DIR_DOWN);
        wait_idle;
        check(svc_count = base + 2, "devem ocorrer dois atendimentos");
        check(svc_log(base) = 20 and svc_log(base + 1) = 12, "deve atender 20 subindo e 12 na descida");
        check(svc_dn_log(base + 1) = 1, "o atendimento do 12 deve ser de descida");
        check(no_pending, "nao deve restar pedido pendente");

        tick(5);
        check(mon_errors = 0, "monitor registrou violacoes");
        if errors = 0 then
            report "=== SIMULACAO CONCLUIDA COM SUCESSO ===" severity note;
        else
            report "=== SIMULACAO FALHOU: " & integer'image(errors) & " erro(s) ===" severity failure;
        end if;
        sim_done <= true;
        wait;
    end process;
end architecture;
