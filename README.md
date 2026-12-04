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

## Do dung sai lech baud (baud mismatch)

Cau hinh: TX co dinh 100 clk/bit, RX thay doi RX_CLKS. Moi lan gui 26 byte
(00, FF, 55, AA, 80, 01 va 20 byte ngau nhien) qua loopback.

| RX_CLKS | Lech | Ket qua |
|---|---|---|
| 90, 92, 93, 94 | -10% .. -6% | FAIL |
| 95 .. 100 | -5% .. 0% | PASS |
| 100 .. 105 | 0% .. +5% | PASS |
| 106, 107, 108, 110 | +6% .. +10% | FAIL |

Ket luan: RX nhan dung khi lech trong khoang -5% den +5% (do phan giai 1%).
- Phia RX cham: gioi han boi data bit 7 (lay mau o ~8,5 bit, vuot qua 9 bit
  thi doc nham sang stop bit).
- Phia RX nhanh: gioi han boi stop bit (lay mau o ~9,5 bit, som hon bit thu 9
  thi roi nguoc vao bit 7 va bao frame_error).
Ly thuyet: 0,5 / 9,5 ~ 5,3%. Thach anh thuc te lech duoi 1% moi dau nen con
du dia lon.

Chay lai: `./sweep_baud.sh 93 94 95 96 104 105 106 107` (ket qua trong baud_fine.txt)

## Chay voi tham so thuc te

CLKS_PER_BIT = 434 (clock 50 MHz, 115200 baud, 8N1): loopback PASS, 25 byte.
Start bit tren waveform ~8680 ns, khop ly thuyet 1/115200 = 8680,6 ns (sai so ~0,007%).
Thoi gian mo phong 2,17 ms / 25 byte = ~86,9 us/byte = 10 bit x 8,68 us.

Chay lai: iverilog -g2012 -o sim_real.out -Puart_loopback_tb.CLKS_PER_BIT=434 -Puart_loopback_tb.CLK_PERIOD=20 src/uart_tx.v src/uart_rx.v tb/uart_loopback_tb.v && vvp sim_real.out
