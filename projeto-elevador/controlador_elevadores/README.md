# Controlador de 3 Elevadores em VHDL

Controlador digital para 3 elevadores em um edificio de 33 andares (0 a 32), descrito em VHDL estrutural.
Cada elevador e dividido em Parte Operativa (PO) e Parte de Controle (PC).

## Estrutura

    src/   modulos VHDL
    tb/    testbenches
    sim/   scripts, logs e formas de onda
    docs/  relatorio

## Modulos em src/

| Arquivo | Funcao |
|---|---|
| elevator_pkg.vhd | tipos, constantes e funcoes auxiliares |
| floor_validator.vhd | valida codigos de andar (0 a 32) |
| floor_counter.vhd | registrador do andar atual com incremento e decremento saturados |
| request_reg.vhd | vetor de pedidos pendentes (inclusao e remocao) |
| direction_reg.vhd | registrador de direcao |
| door_timer.vhd | temporizador de portas |
| request_compare.vhd | comparadores: pedido no andar, acima e abaixo |
| elevator_datapath.vhd | Parte Operativa do elevador |
| elevator_control_unit.vhd | Parte de Controle (FSM) do elevador |
| elevator_controller.vhd | controlador local: PO + PC |
| hall_edge_detect.vhd | detecta borda das chamadas externas e mascara chamadas inexistentes |
| call_store.vhd | registradores de chamadas pendentes e atribuidas por elevador |
| call_selector.vhd | escolhe a proxima chamada livre com prioridade rotativa |
| cost_unit.vhd | calcula o custo de cada elevador para uma chamada |
| min_selector.vhd | escolhe o elevador de menor custo (empate: menor indice) |
| assign_latch.vhd | registra a chamada escolhida e o ponteiro rotativo |
| scheduler_control.vhd | FSM do escalonador (WAIT, LATCH, ASSIGN) |
| global_scheduler.vhd | escalonador global: PO + PC |
| building_controller.vhd | integracao dos 3 elevadores e do escalonador |

## Simulacao

    sh sim/run_all.sh

Executa 4 testbenches: tb_po_blocks, tb_elevator_controller, tb_global_scheduler e tb_building_controller (cenarios 1 a 12 do enunciado). Requer GHDL. Detalhes em sim/scripts_de_simulacao.txt.

## Decisoes de projeto

- Reset sincrono, ativo em nivel alto (rst).
- Andares com 6 bits; codigos de 33 a 63 sao ignorados e sinalizados em invalid_local e invalid_global.
- Chamada de descida no andar 0 e de subida no andar 32 sao invalidas.
- Politica local por varredura: o elevador mantem a direcao enquanto houver pedidos a frente.
- Uma chamada externa so e atendida quando o elevador esta passando no sentido dela (ou nao ha mais pedidos adiante).
- Com pedidos acima e abaixo em IDLE, o elevador sobe primeiro.
- DOOR_OPEN dura DOOR_OPEN_TIME + 1 ciclos.
- Pedido novo e pedido atendido no mesmo ciclo: o novo pedido e mantido.

## Escalonador global

- Ciclo de vida de uma chamada: pendente (registrada), atribuida (marcada para um elevador) e atendida (confirmada por service_done do elevador responsavel).
- Chamada externa so e registrada na borda de subida do botao; botao mantido nao duplica a chamada.
- Custo = faixa + distancia + penalidade por pedidos pendentes (4 por pedido, ate 15):
  - faixa 0 (custo 0): elevador parado no andar da chamada;
  - faixa 128: elevador com direcao compativel e ainda antes do andar;
  - faixa 256: demais elevadores disponiveis.
- Empate: menor indice (E0, depois E1, depois E2).
- Uma chamada atribuida nao e reatribuida; o elevador fora de servico nunca e candidato.
- Atribuicao: uma chamada a cada 3 ciclos, com prioridade rotativa entre as 66 chamadas possiveis (33 de subida e 33 de descida). Toda chamada registrada e atribuida em, no maximo, 66 atribuicoes.
- O elevador atende por varredura: mantem a direcao enquanto houver pedidos a frente. Isso limita a espera por atendimento.

## Arquitetura PO/PC

No controlador local, `elevator_datapath` e a Parte Operativa: guarda andar, direcao e pedidos, atualiza o contador e o temporizador e produz os sinais de status. `elevator_control_unit` e a Parte de Controle: sua FSM decide quando carregar ou remover pedidos, mover o elevador, atualizar a direcao e temporizar as portas. `elevator_controller` conecta as duas partes.

| Status da PO para a PC | Funcao |
|---|---|
| `request_at_current` | Ha pedido atendivel no andar atual |
| `request_above`, `request_below` | Ha pedidos acima ou abaixo do andar atual |
| `door_timer_done` | Terminou o tempo de portas abertas |
| `local_request_valid_floor`, `global_request_valid_floor` | O andar/direcao recebido e valido |

| Controle da PC para a PO | Funcao |
|---|---|
| `load_local_request`, `load_global_request` | Registra um pedido interno ou uma chamada atribuida |
| `clear_current_request` | Remove o pedido local atendido no andar atual |
| `move_up`, `move_down` | Habilita o movimento de um andar por ciclo |
| `direction_load`, `next_direction` | Atualiza a direcao registrada |
| `door_timer_load`, `door_timer_enable` | Inicia e avanca o temporizador das portas |

O escalonador tambem separa decisao e armazenamento: `scheduler_control` sequencia WAIT, LATCH e ASSIGN; `call_store`, `call_selector`, `cost_unit`, `min_selector` e `assign_latch` mantem chamadas, selecionam uma chamada livre e calculam/registram o elevador vencedor. As chamadas externas so sao apagadas quando o elevador responsavel confirma o atendimento com `service_done` e o sentido correspondente em `served_up` ou `served_down`.

## Cobertura dos testes

O testbench integrado `tb_building_controller` cobre os cenarios do enunciado:

| Cenario | Requisito exercitado |
|---|---|
| 1 | Reset, posicoes iniciais, estado IDLE e ausencia de pedidos |
| 2 | Pedido local simples e movimento sequencial |
| 3 | Multiplos pedidos locais no mesmo sentido |
| 4 | Pedidos em sentidos opostos e inversao de direcao |
| 5 | Chamada externa no andar do elevador parado |
| 6 | Selecao por proximidade |
| 7 | Preferencia por direcao compativel |
| 8 | Chamadas concorrentes, atendimento unico e movimento paralelo |
| 9 | Desempate pelo menor indice |
| 10 | Limites, codigos invalidos e chamadas inexistentes |
| 11 | Inclusao dinamica de pedidos durante a operacao |
| 12 | Espera limitada da chamada distante sob carga finita de chamadas novas |

`tb_elevator_controller`, `tb_global_scheduler` e `tb_po_blocks` complementam a verificacao por modulo, incluindo validade de entradas, chamadas mantidas pressionadas, elevador fora de servico e sinais de atendimento. O cenario 12 verifica uma carga finita: a prioridade rotativa limita a espera **para atribuicao** (ate 66 atribuicoes quando ha elevador elegivel); nao constitui uma garantia formal de tempo maximo ate o atendimento em qualquer carga infinita.

Para a entrega do trabalho, ainda e necessario compor o relatorio IEEE em PDF com os diagramas, formas de onda, resultados e identificacao dos integrantes; esta documentacao do codigo nao substitui esse entregavel.
