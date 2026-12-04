`timescale 1ns/1ps
module uart_echo_tb;
    localparam CLKS_PER_BIT = 16;
    localparam CLK_PERIOD   = 10;
    localparam BIT_PERIOD   = CLKS_PER_BIT * CLK_PERIOD;

    reg clk = 0, rst_n = 0, rx = 1;
    wire tx;
    integer errors = 0;

    uart_echo #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut (
        .clk(clk), .rst_n(rst_n), .rx(rx), .tx(tx));

    always #(CLK_PERIOD/2) clk = ~clk;

    // bo thu: tu giai ma duong tx va luu cac byte nhan duoc
    reg [7:0] rcv [0:15];
    integer rcv_count = 0;
    integer j;
    reg [7:0] tmp;
    initial begin
        forever begin
            @(negedge tx);                          // bat dau start bit
            #(BIT_PERIOD + BIT_PERIOD/2);           // giua data bit 0
            for (j = 0; j < 8; j = j + 1) begin
                tmp[j] = tx;
                if (j < 7) #(BIT_PERIOD);
            end
            rcv[rcv_count] = tmp;
            rcv_count = rcv_count + 1;
            #(BIT_PERIOD);                          // giua stop bit
        end
    end

    task send_frame(input [7:0] data, input stop_level);
        integer i;
        begin
            rx = 1'b0; #(BIT_PERIOD);
            for (i = 0; i < 8; i = i + 1) begin
                rx = data[i]; #(BIT_PERIOD);
            end
            rx = stop_level; #(BIT_PERIOD);
            rx = 1'b1;
        end
    endtask

    initial begin
        $dumpfile("uart_echo_tb.vcd");
        $dumpvars(0, uart_echo_tb);
        #(5*CLK_PERIOD) rst_n = 1;
        #(2*BIT_PERIOD);

        // A: 4 byte lien tiep, khong co khoang nghi
        send_frame(8'h48, 1'b1);    // 'H'
        send_frame(8'h69, 1'b1);    // 'i'
        send_frame(8'h21, 1'b1);    // '!'
        send_frame(8'hA5, 1'b1);
        #(20*BIT_PERIOD);
        if (rcv_count !== 4) begin
            $display("LOI: echo %0d byte, mong doi 4", rcv_count); errors = errors + 1;
        end else if (rcv[0] !== 8'h48 || rcv[1] !== 8'h69 ||
                     rcv[2] !== 8'h21 || rcv[3] !== 8'hA5) begin
            $display("LOI: noi dung echo sai: %h %h %h %h", rcv[0], rcv[1], rcv[2], rcv[3]);
            errors = errors + 1;
        end

        // B: frame loi (stop bit = 0) khong duoc echo
        send_frame(8'h99, 1'b0);
        #(20*BIT_PERIOD);
        if (rcv_count !== 4) begin
            $display("LOI: frame loi van duoc echo (rcv_count=%0d)", rcv_count);
            errors = errors + 1;
        end

        // C: frame dung sau loi phai duoc echo
        send_frame(8'h42, 1'b1);
        #(20*BIT_PERIOD);
        if (rcv_count !== 5 || rcv[4] !== 8'h42) begin
            $display("LOI: khong hoi phuc sau loi (rcv_count=%0d)", rcv_count);
            errors = errors + 1;
        end

        if (errors == 0) $display("PASS: echo dung");
        else             $display("FAIL: %0d loi", errors);
        $finish;
    end
endmodule
