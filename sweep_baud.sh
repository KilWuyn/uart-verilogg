#!/bin/bash
# Dung: ./sweep_baud.sh [danh sach RX_CLKS]
# Khong truyen gi thi quet 90..110 buoc 2. TX co dinh 100 clk/bit.
LIST="$@"
[ -z "$LIST" ] && LIST=$(seq 90 2 110)
for rx in $LIST; do
  iverilog -g2012 -o sim_mm.out -Puart_mismatch_tb.RX_CLKS=$rx \
      src/uart_tx.v src/uart_rx.v tb/uart_mismatch_tb.v
  vvp sim_mm.out | grep -E "PASS|FAIL"
done
