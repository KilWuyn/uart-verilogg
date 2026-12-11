# UART TX/RX (Verilog)

UART transmitter va receiver, 8N1 (1 start, 8 data LSB first, 1 stop, khong parity).
Tham so `CLKS_PER_BIT = f_clk / baud` (vi du 50 MHz / 115200 = 434).

## Cau truc
- `src/uart_tx.v`: transmitter (FSM IDLE/START/DATA/STOP)
- `src/uart_rx.v`: receiver (2-FF synchronizer, lay mau giua bit, bao frame_error)
- `tb/uart_tx_tb.v`: testbench TX tu kiem tra
- `tb/uart_loopback_tb.v`: testbench loopback TX -> RX (co the doi CLKS_PER_BIT / CLK_PERIOD bang -P)
- `tb/uart_rx_bad_tb.v`: testbench RX voi loi (stop bit sai, glitch, hoi phuc sau loi)
- `tb/uart_mismatch_tb.v`: testbench lech baud giua TX va RX
- `run.sh`: chay tat ca simulation
- `sweep_baud.sh`: quet RX_CLKS de do dung sai baud (ket qua trong `baud_fine.txt`)

## Cach chay
Can Icarus Verilog va GTKWave (mo phong), Verilator (lint), Yosys (tong hop).
Chay `./run.sh`, xem waveform bang `gtkwave uart_loopback_tb.vcd`.

## Kiem thu RX voi loi

Testbench `uart_rx_bad_tb.v` kiem tra 4 tinh huong: frame dung; stop bit = 0 (phai bao
frame_error = 1); xung nhieu ngan (RX khong duoc nhan byte); frame dung sau loi (RX phai hoi phuc).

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
Thoi gian mo phong 2,17 ms / 25 byte = ~86,9 us/byte = 10 bit x 8,68 us (khop ly thuyet).

Chay lai: iverilog -g2012 -o sim_real.out -Puart_loopback_tb.CLKS_PER_BIT=434 -Puart_loopback_tb.CLK_PERIOD=20 src/uart_tx.v src/uart_rx.v tb/uart_loopback_tb.v && vvp sim_real.out

## Bao cao tai nguyen (Yosys 0.52, iCE40, CLKS_PER_BIT=434)

Lenh: yosys -p "read_verilog src/uart_tx.v; synth_ice40 -top uart_tx; stat"

Lint: verilator --lint-only -Wall (khong co warning)

| Module | Phien ban | SB_LUT4 | Flip-flop | SB_CARRY | Tong cell |
|---|---|---|---|---|---|
| uart_tx | clk_cnt 16 bit | 43 | 31 | 15 | 89 |
| uart_tx | clk_cnt $clog2 (9 bit) | 39 | 24 | 8 | 71 |
| uart_rx | clk_cnt 16 bit | 81 | 43 | 17 | 141 |
| uart_rx | clk_cnt $clog2 (9 bit) | 62 | 36 | 10 | 108 |

Toi uu: thu nho bo dem clk_cnt tu 16 bit xuong 9 bit (du dem toi 433) giam 7 flip-flop
moi module, giam tong cell 20% (TX) va 23% (RX). Sau toi uu, run.sh van PASS het va
dung sai baud van la +-5% (FAIL o 94 va 106, PASS o 95 va 105).

## Anh huong cua do sau FIFO len tai nguyen (uart_echo, Yosys, iCE40)

| Thiet ke | SB_LUT4 | Flip-flop | SB_CARRY | Tong cell |
|---|---|---|---|---|
| uart_echo, FIFO 16 phan tu (DEPTH_LOG2 = 4) | 267 | 197 | 24 | 491 |
| uart_echo, FIFO 4 phan tu (DEPTH_LOG2 = 2) | 137 | 97 | 20 | 257 |

Giam do sau tu 16 xuong 4 phan tu giam khoang 48% tong cell. 6 bai test van PASS,
gom gui don 4 byte lien tiep. Day la ket qua cho kich ban da test, khong chung minh
do sau 4 du cho moi luong du lieu.

## Tham so cua uart_echo

`uart_echo` co hai tham so: `CLKS_PER_BIT` (mac dinh 434) va `DEPTH_LOG2` (mac dinh 4, FIFO 16 phan tu).

## Anh huong cua do sau FIFO len tai nguyen (uart_echo, Yosys, iCE40)

| Thiet ke | SB_LUT4 | Flip-flop | SB_CARRY | Tong cell |
|---|---|---|---|---|
| uart_echo, FIFO 16 phan tu (DEPTH_LOG2 = 4) | 267 | 197 | 24 | 491 |
| uart_echo, FIFO 4 phan tu (DEPTH_LOG2 = 2) | 137 | 97 | 20 | 257 |

Giam do sau tu 16 xuong 4 phan tu giam khoang 48% tong cell. 6 bai test van PASS,
gom gui don 4 byte lien tiep. Day la ket qua cho kich ban da test, khong chung minh
do sau 4 du cho moi luong du lieu.
