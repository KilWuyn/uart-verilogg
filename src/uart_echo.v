module uart_echo #(
    parameter CLKS_PER_BIT = 434,
    parameter DEPTH_LOG2 = 4
)(
    input  wire clk,
    input  wire rst_n,
    input  wire rx,
    output wire tx
);
    wire [7:0] rx_data, fifo_dout;
    wire rx_valid, frame_error, tx_busy, tx_done, full, empty;

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx(rx),
        .rx_data(rx_data), .rx_valid(rx_valid), .frame_error(frame_error));

    wire send = !empty && !tx_busy;     // TX ranh va FIFO co du lieu

    fifo #(.WIDTH(8), .DEPTH_LOG2(DEPTH_LOG2)) u_fifo (
        .clk(clk), .rst_n(rst_n),
        .wr_en(rx_valid && !frame_error), .din(rx_data),
        .rd_en(send), .dout(fifo_dout), .full(full), .empty(empty));

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(send), .tx_data(fifo_dout),
        .tx(tx), .tx_busy(tx_busy), .tx_done(tx_done));
endmodule
