# UART TX/RX (Verilog)

UART transmitter va receiver, 8N1 (1 start, 8 data LSB first, 1 stop, khong parity).
Tham so `CLKS_PER_BIT = f_clk / baud` (vi du 50 MHz / 115200 = 434).

## Cau truc
- `src/uart_tx.v`: transmitter (FSM IDLE/START/DATA/STOP)
- `src/uart_rx.v`: receiver (2-FF synchronizer, lay mau giua bit)
- `tb/uart_tx_tb.v`: testbench TX tu kiem tra
- `tb/uart_loopback_tb.v`: testbench loopback TX -> RX
- `run.sh`: chay tat ca simulation

## Cach chay
Can Icarus Verilog va GTKWave. Chay `./run.sh`, xem waveform bang
`gtkwave uart_loopback_tb.vcd`.
