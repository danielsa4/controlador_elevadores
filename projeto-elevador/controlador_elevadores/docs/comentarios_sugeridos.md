# Comentarios sugeridos para o codigo

Os arquivos VHDL estao sem comentarios. Esta lista indica, para cada ponto nao trivial, o arquivo, a linha, o trecho de referencia e o comentario sugerido. Os numeros de linha valem para a versao atual dos arquivos; se o codigo mudar, use o trecho de referencia para localizar o ponto.

| Arquivo | Linha | Trecho de referencia | Comentario sugerido |
|---|---|---|---|
| `src/assign_latch.vhd` | 47 | `ptr_r <= (idx_r + 1) mod NUM_CALLS;` | O ponteiro rotativo avanca para depois da chamada atribuida. |
| `src/building_controller.vhd` | 76 | `assigned_request_floor => assign_floor_s,` | assign_floor e assign_direction sao compartilhados pelos tres elevadores. Somente aquele com assign_valid ativo registra a chamada. |
| `src/call_selector.vhd` | 29 | `idx := (rr_ptr + k) mod NUM_CALLS;` | Prioridade rotativa: a busca comeca logo apos a ultima chamada atribuida. Os indices 0 a 32 sao as chamadas de subida e 33 a 65 as de descida. Isso evita que chamadas de andares baixos adiem as de andares altos. |
| `src/call_store.vhd` | 63 | `pu <= (pu and not cu) or new_up;` | A chamada permanece pendente ate algum elevador confirmar o atendimento. Se o botao for apertado no mesmo ciclo do atendimento, a nova chamada e mantida. |
| `src/call_store.vhd` | 69 | `au(e) <= (au(e) and not clr_up(e)) or assign_up_mask;` | Cada elevador tem seu proprio vetor de chamadas atribuidas. Isso impede que a mesma chamada seja atribuida de novo e identifica o elevador responsavel pelo atendimento. |
| `src/call_store.vhd` | 79 | `free_up   <=` | Chamada livre = pendente e ainda nao atribuida a nenhum elevador. So essas chamadas entram na selecao. |
| `src/cost_unit.vhd` | 32 | `stopped_here <=` | Faixa 0: elevador parado no mesmo andar da chamada (regra 1 do enunciado). Portas abertas contam como parado. |
| `src/cost_unit.vhd` | 34 | `ahead <=` | Faixa 128: direcao compativel com a chamada e andar ainda a frente do elevador (regra 2). Chamada no andar atual ou atras nao conta. |
| `src/cost_unit.vhd` | 37 | `penalty <=` | Penalidade por carga: 4 por pedido pendente, saturada em 15 pedidos. O maximo (distancia + penalidade) fica abaixo de 128, entao as faixas nunca se misturam. |
| `src/door_timer.vhd` | 46 | `done <= '1' when cnt = 0` | done fica em 1 com o contador zerado; so e consultado no estado DOOR_OPEN. O tempo de porta aberta e OPEN_TIME + 1 ciclos. |
| `src/elevator_control_unit.vhd` | 38 | `up_pref   <=` | Politica de varredura: mantem a direcao enquanto houver pedidos a frente e so inverte quando o outro lado e o unico com pedidos. Se estiver parado com pedidos nos dois lados, sobe primeiro. |
| `src/elevator_control_unit.vhd` | 57 | `when IDLE \| DOOR_CLOSING =>` | Em DOOR_CLOSING a decisao e refeita: se chegou pedido no andar atual, as portas reabrem. Em IDLE a mesma decisao inicia o movimento. |
| `src/elevator_control_unit.vhd` | 70 | `elsif request_above = '0' then` | Protecao: se nao ha mais pedidos adiante nem no andar atual, o elevador nao fica preso em movimento. |
| `src/elevator_control_unit.vhd` | 114 | `elsif state = DOOR_CLOSING then` | Sem pedidos pendentes ao fechar as portas, a direcao volta a DIR_IDLE e a FSM retorna a IDLE. |
| `src/elevator_control_unit.vhd` | 120 | `move_up <= not request_at_current;` | O comando de movimento e bloqueado quando o andar atual ja tem pedido. O registrador de andar muda antes do estado, e sem esse bloqueio o elevador passaria direto pelo andar. |
| `src/elevator_controller.vhd` | 111 | `serviced_floor    <= floor_s;` | serviced_floor e valido no ciclo em que service_done e '1', porque o andar nao muda enquanto as portas estao em abertura. |
| `src/elevator_datapath.vhd` | 63 | `global_dir_ok <=` | Chamada global invalida: subida no andar 32, descida no andar 0 ou sem direcao definida. |
| `src/elevator_datapath.vhd` | 88 | `clr_up   <=` | A remocao das chamadas externas so ocorre para as efetivamente atendidas (served_*), nao para todas do andar. O pedido local do andar e limpo sempre. |
| `src/elevator_pkg.vhd` | 60 | `if is_valid_floor(f) then` | Codigos de andar invalidos (33 a 63) geram mascara toda zero. Assim nenhum vetor e indexado fora da faixa e o pedido invalido some sem efeito. |
| `src/elevator_pkg.vhd` | 70 | `function mask_above ... is` | As mascaras acima e abaixo sao usadas pelos comparadores para detectar pedidos adiante do andar atual, sem laco sequencial. |
| `src/floor_counter.vhd` | 24 | `elsif move_up = '1' and move_down = '0'` | Subir e descer ao mesmo tempo nao move o elevador. A saturacao em 0 e 32 garante que o andar nunca sai do intervalo valido. |
| `src/global_scheduler.vhd` | 85 | `clr_up(e) <=` | A chamada so e removida quando o elevador confirma o atendimento (service_done com served_up ou served_down) no andar correspondente. |
| `src/global_scheduler.vhd` | 93 | `assign_valid(e) <=` | O pulso de atribuicao vai apenas ao elevador vencedor, e em um unico ciclo. |
| `src/hall_edge_detect.vhd` | 22 | `up_masked   <=` | Chamada de subida no andar 32 e de descida no andar 0 nao existem e sao mascaradas na entrada. |
| `src/hall_edge_detect.vhd` | 38 | `new_up   <=` | Somente a borda de subida registra a chamada. Um botao mantido apertado nao recria a chamada depois que ela e atendida. |
| `src/min_selector.vhd` | 29 | `eff(e) := (others => '1');` | Elevador indisponivel recebe custo maximo e nunca vence (regra 7). |
| `src/min_selector.vhd` | 35 | `if eff(e) < eff(best) then` | Comparacao estrita: em empate permanece o menor indice (regra 4). |
| `src/request_compare.vhd` | 42 | `up_ok   <=` | Regra de parada: chamada de subida so e atendida se o elevador nao estiver descendo ou se nao houver mais nada abaixo. A de descida e simetrica. Isso evita o passageiro entrar em uma cabine indo para o lado oposto. |
| `src/request_compare.vhd` | 48 | `request_at_current <=` | Pedido local sempre para o elevador. Chamada externa so para se a regra de direcao permitir; caso contrario ela fica pendente para a varredura de volta. |
| `src/request_reg.vhd` | 23 | `set_mask <=` | Pedidos sao tratados por mascara one-hot, nao por indice, para que um codigo invalido nao cause erro de faixa. |
| `src/request_reg.vhd` | 32 | `reg <= (reg and not clr_mask) or set_mask;` | Se o mesmo andar for pedido e limpo no mesmo ciclo, o pedido novo prevalece (set tem prioridade sobre clear). |
| `src/scheduler_control.vhd` | 40 | `when SCHED_LATCH =>` | A chamada e o elevador vencedor sao registrados em LATCH e usados em ASSIGN. Assim a atribuicao enviada ao elevador fica estavel mesmo que as entradas mudem. |
| `tb/tb_building_controller.vhd` | 230 | `procedure wait_all_idle` | Espera 8 ciclos antes de testar IDLE para cobrir o atraso entre a chamada, o escalonador e o inicio do movimento. |
| `tb/tb_building_controller.vhd` | 395 | `wait_floor(1, 20);` | Sincroniza E0 e E1: quando E1 desce passando pelo 20, E0 comeca a subir e chega ao andar 4 quando E1 esta perto do 14. |
| `tb/tb_building_controller.vhd` | 441 | `check(parallel_cycles > par0` | Verifica que ao menos dois elevadores se moveram ao mesmo tempo durante o cenario. |
| `tb/tb_building_controller.vhd` | 511 | `check(sv_cycle(i) - t_press < 300` | Limite de espera de 300 ciclos para a chamada do andar 30, mesmo com chamadas novas chegando entre os andares 2 e 8. |
| `tb/tb_elevator_controller.vhd` | 99 | `if cur /= prev_floor and (current_state = DOOR_OPENING` | Monitor permanente: o elevador nunca pode se mover com as portas em abertura, abertas ou em fechamento. |
| `tb/tb_elevator_controller.vhd` | 158 | `procedure wait_idle` | Aguarda 3 ciclos antes de testar IDLE, porque logo apos o pedido o estado ainda e IDLE por um ciclo. |
| `tb/tb_elevator_controller.vhd` | 309 | `report "--- Extra: chamada de descida nao interrompe a subida"` | Teste da regra de parada: o elevador sobe para o 20 sem parar no 12 e atende a chamada de descida na volta. |
| `tb/tb_global_scheduler.vhd` | 208 | `report "--- Cenario 7b` | Casos em que apenas a direcao decide a escolha, sem depender do desempate por distancia. |
| `tb/tb_global_scheduler.vhd` | 321 | `report "--- Botao mantido pressionado"` | Botao mantido gera uma unica atribuicao e nao e registrado de novo depois do atendimento. |
