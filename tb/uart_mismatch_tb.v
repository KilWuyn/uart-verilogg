`timescale 1ns/1ps
module uart_mismatch_tb;
    parameter TX_CLKS = 100;
    parameter RX_CLKS = 100;
    localparam CLK_PERIOD = 10;

    reg clk = 0, rst_n = 0, tx_start = 0;
    reg [7:0] tx_data = 0;
    wire tx_line, tx_busy, tx_done;
    wire [7:0] rx_data;
    wire rx_valid, frame_error;
    integer errors = 0, k;

    uart_tx #(.CLKS_PER_BIT(TX_CLKS)) u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx_line), .tx_busy(tx_busy), .tx_done(tx_done));
    uart_rx #(.CLKS_PER_BIT(RX_CLKS)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx(tx_line),
        .rx_data(rx_data), .rx_valid(rx_valid), .frame_error(frame_error));

    always #(CLK_PERIOD/2) clk = ~clk;

    task send_and_check(input [7:0] data);
        begin
            @(posedge clk); tx_data <= data; tx_start <= 1;
            @(posedge clk); tx_start <= 0;
            @(posedge rx_valid);
            #1;
            if (rx_data !== data || frame_error) errors = errors + 1;
            wait (!tx_busy);
            repeat (3) @(posedge clk);
        end
    endtask

    initial begin
        #(5*CLK_PERIOD) rst_n = 1;
        repeat (2) @(posedge clk);
        send_and_check(8'h00); send_and_check(8'hFF);
        send_and_check(8'h55); send_and_check(8'hAA);
        send_and_check(8'h80); send_and_check(8'h01);
        for (k = 0; k < 20; k = k + 1) send_and_check($random);
        if (errors == 0) $display("PASS RX_CLKS=%0d", RX_CLKS);
        else             $display("FAIL RX_CLKS=%0d (%0d loi)", RX_CLKS, errors);
        $finish;
    end

    initial begin   // watchdog
        #(CLK_PERIOD * TX_CLKS * 12 * 40);
        $display("FAIL RX_CLKS=%0d (timeout)", RX_CLKS);
        $finish;
    end
endmodule
