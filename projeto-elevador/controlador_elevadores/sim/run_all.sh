#!/bin/sh
cd "$(dirname "$0")" || exit 1
SRC=../src
TB=../tb
WORK=work
mkdir -p $WORK logs waves

FILES=""
for F in elevator_pkg floor_validator floor_counter request_reg direction_reg \
         door_timer request_compare elevator_datapath elevator_control_unit \
         elevator_controller hall_edge_detect call_store call_selector cost_unit \
         min_selector assign_latch scheduler_control global_scheduler \
         building_controller; do
    FILES="$FILES $SRC/$F.vhd"
done

TESTS="tb_po_blocks tb_elevator_controller tb_global_scheduler tb_building_controller"
STATUS=0

ghdl -a --std=08 --workdir=$WORK $FILES $TB/*.vhd || exit 1

for T in $TESTS; do
    ghdl -e --std=08 --workdir=$WORK $T || exit 1
    ghdl -r --std=08 --workdir=$WORK $T --wave=waves/$T.ghw > logs/$T.log 2>&1
    if grep -q "SIMULACAO CONCLUIDA COM SUCESSO" logs/$T.log; then
        echo "$T: PASSOU"
    else
        echo "$T: FALHOU (ver logs/$T.log)"
        STATUS=1
    fi
done

exit $STATUS
