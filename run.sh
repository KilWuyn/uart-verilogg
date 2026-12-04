#!/bin/bash
# Chay tat ca simulation UART. Dung: ./run.sh
set -e
iverilog -g2012 -o sim_tx.out src/uart_tx.v tb/uart_tx_tb.v
vvp sim_tx.out
iverilog -g2012 -o sim_loop.out src/uart_tx.v src/uart_rx.v tb/uart_loopback_tb.v
vvp sim_loop.out
iverilog -g2012 -o sim_bad.out src/uart_rx.v tb/uart_rx_bad_tb.v
vvp sim_bad.out
iverilog -g2012 -o sim_real.out -Puart_loopback_tb.CLKS_PER_BIT=434 -Puart_loopback_tb.CLK_PERIOD=20 src/uart_tx.v src/uart_rx.v tb/uart_loopback_tb.v
vvp sim_real.out
iverilog -g2012 -o sim_fifo.out src/fifo.v tb/fifo_tb.v
vvp sim_fifo.out
iverilog -g2012 -o sim_fifo.out src/fifo.v tb/fifo_tb.v
vvp sim_fifo.out
iverilog -g2012 -o sim_echo.out src/uart_tx.v src/uart_rx.v src/fifo.v src/uart_echo.v tb/uart_echo_tb.v
vvp sim_echo.out
