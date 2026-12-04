`timescale 1ns/1ps
module uart_loopback_tb;
    localparam CLKS_PER_BIT = 16;
    localparam CLK_PERIOD   = 10;

    reg clk = 0, rst_n = 0, tx_start = 0;
    reg [7:0] tx_data = 0;
    wire tx_line, tx_busy, tx_done;
    wire [7:0] rx_data;
    wire rx_valid, frame_error;
    integer errors = 0;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx_line), .tx_busy(tx_busy), .tx_done(tx_done));

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx(tx_line),
        .rx_data(rx_data), .rx_valid(rx_valid), .frame_error(frame_error));

    always #(CLK_PERIOD/2) clk = ~clk;

    task send_and_check(input [7:0] data);
        begin
            @(posedge clk); tx_data <= data; tx_start <= 1;
            @(posedge clk); tx_start <= 0;
            @(posedge rx_valid);
            #1;
            if (rx_data !== data) begin
                $display("LOI: gui %h nhan %h", data, rx_data); errors = errors + 1;
            end
            if (frame_error) begin
                $display("LOI: frame_error voi byte %h", data); errors = errors + 1;
            end
            wait (!tx_busy);
            repeat (3) @(posedge clk);
        end
    endtask

    integer k;
    initial begin
        $dumpfile("uart_loopback_tb.vcd");
        $dumpvars(0, uart_loopback_tb);
        #(5*CLK_PERIOD) rst_n = 1;
        repeat (2) @(posedge clk);
        send_and_check(8'hA5);
        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'h37);
        for (k = 0; k < 20; k = k + 1) send_and_check($random);
        if (errors == 0) $display("PASS: loopback dung het");
        else             $display("FAIL: %0d loi", errors);
        $finish;
    end

    // watchdog: neu RX khong bao rx_valid thi dung de khoi treo
    initial begin
        #(CLK_PERIOD * CLKS_PER_BIT * 12 * 40);
        $display("FAIL: timeout, RX khong nhan duoc byte");
        $finish;
    end
endmodule
