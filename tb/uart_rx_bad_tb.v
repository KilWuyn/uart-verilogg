`timescale 1ns/1ps
module uart_rx_bad_tb;
    localparam CLKS_PER_BIT = 16;
    localparam CLK_PERIOD   = 10;
    localparam BIT_PERIOD   = CLKS_PER_BIT * CLK_PERIOD;

    reg clk = 0, rst_n = 0, rx = 1;
    wire [7:0] rx_data;
    wire rx_valid, frame_error;
    integer errors = 0;
    integer valid_count = 0;
    reg [7:0] last_data = 0;
    reg last_err = 0;

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut (
        .clk(clk), .rst_n(rst_n), .rx(rx),
        .rx_data(rx_data), .rx_valid(rx_valid), .frame_error(frame_error));

    always #(CLK_PERIOD/2) clk = ~clk;

    // ghi lai moi lan RX bao nhan duoc byte
    always @(posedge clk) begin
        if (rx_valid) begin
            valid_count <= valid_count + 1;
            last_data   <= rx_data;
            last_err    <= frame_error;
        end
    end

    // tu tao 1 frame tho, cho phep ep muc stop bit
    task send_frame(input [7:0] data, input stop_level);
        integer i;
        begin
            rx = 1'b0; #(BIT_PERIOD);                       // start
            for (i = 0; i < 8; i = i + 1) begin
                rx = data[i]; #(BIT_PERIOD);                // data LSB first
            end
            rx = stop_level; #(BIT_PERIOD);                 // stop
            rx = 1'b1; #(BIT_PERIOD);                       // idle
        end
    endtask

    task check_result(input integer exp_count, input [7:0] exp_data, input exp_err);
        begin
            if (valid_count !== exp_count) begin
                $display("LOI: so byte nhan = %0d, mong doi %0d", valid_count, exp_count);
                errors = errors + 1;
            end else if (last_data !== exp_data) begin
                $display("LOI: data = %h, mong doi %h", last_data, exp_data);
                errors = errors + 1;
            end else if (last_err !== exp_err) begin
                $display("LOI: frame_error = %b, mong doi %b", last_err, exp_err);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("uart_rx_bad_tb.vcd");
        $dumpvars(0, uart_rx_bad_tb);
        #(5*CLK_PERIOD) rst_n = 1;
        #(2*BIT_PERIOD);

        // A: frame dung
        send_frame(8'h3C, 1'b1);
        check_result(1, 8'h3C, 1'b0);

        // B: stop bit = 0, phai bao frame_error
        send_frame(8'hA5, 1'b0);
        check_result(2, 8'hA5, 1'b1);

        // C: glitch 3 clock roi len lai 1, RX khong duoc nhan byte moi
        rx = 1'b0; #(3*CLK_PERIOD);
        rx = 1'b1; #(12*BIT_PERIOD);
        check_result(2, 8'hA5, 1'b1);          // so byte van la 2

        // D: frame dung sau loi, RX phai hoi phuc
        send_frame(8'h5A, 1'b1);
        check_result(3, 8'h5A, 1'b0);

        if (errors == 0) $display("PASS: RX xu ly loi dung");
        else             $display("FAIL: %0d loi", errors);
        $finish;
    end
endmodule
