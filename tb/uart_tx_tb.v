`timescale 1ns/1ps
module uart_tx_tb;
    localparam CLKS_PER_BIT = 16;
    localparam CLK_PERIOD   = 10;
    localparam BIT_PERIOD   = CLKS_PER_BIT * CLK_PERIOD;

    reg clk = 0, rst_n = 0, tx_start = 0;
    reg [7:0] tx_data = 0;
    wire tx, tx_busy, tx_done;
    integer errors = 0;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start),
        .tx_data(tx_data), .tx(tx), .tx_busy(tx_busy), .tx_done(tx_done));

    always #(CLK_PERIOD/2) clk = ~clk;

    task send_and_check(input [7:0] data);
        reg [7:0] got;
        integer i;
        begin
            @(posedge clk); tx_data <= data; tx_start <= 1;
            @(posedge clk); tx_start <= 0;
            @(negedge tx);                 // start bit bắt đầu
            #(BIT_PERIOD/2);               // giữa start bit
            if (tx !== 1'b0) begin $display("LOI start bit"); errors = errors + 1; end
            for (i = 0; i < 8; i = i + 1) begin
                #(BIT_PERIOD); got[i] = tx;  // giữa mỗi data bit
            end
            #(BIT_PERIOD);                 // giữa stop bit
            if (tx !== 1'b1) begin $display("LOI stop bit"); errors = errors + 1; end
            if (got !== data) begin
                $display("LOI: gui %h nhan %h", data, got); errors = errors + 1;
            end
            wait (!tx_busy);
            repeat (3) @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("uart_tx_tb.vcd");
        $dumpvars(0, uart_tx_tb);
        #(5*CLK_PERIOD) rst_n = 1;
        repeat (2) @(posedge clk);
        send_and_check(8'hA5);
        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'h37);
        if (errors == 0) $display("PASS: tat ca byte dung");
        else             $display("FAIL: %0d loi", errors);
        $finish;
    end
endmodule
