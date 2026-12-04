#!/bin/bash
# Chay tat ca simulation UART. Dung: ./run.sh
set -e
iverilog -g2012 -o sim_tx.out src/uart_tx.v tb/uart_tx_tb.v
vvp sim_tx.out
iverilog -g2012 -o sim_loop.out src/uart_tx.v src/uart_rx.v tb/uart_loopback_tb.v
vvp sim_loop.out
iverilog -g2012 -o sim_bad.out src/uart_rx.v tb/uart_rx_bad_tb.v
vvp sim_bad.out
