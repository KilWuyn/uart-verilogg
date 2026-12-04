`timescale 1ns/1ps
module fifo_tb;
    localparam WIDTH = 8;
    localparam DEPTH_LOG2 = 2;

    reg clk = 0, rst_n = 0, wr_en = 0, rd_en = 0;
    reg [WIDTH-1:0] din = 0;
    wire [WIDTH-1:0] dout;
    wire full, empty;
    integer errors = 0, i;

    fifo #(.WIDTH(WIDTH), .DEPTH_LOG2(DEPTH_LOG2)) dut (
        .clk(clk), .rst_n(rst_n), .wr_en(wr_en), .din(din),
        .rd_en(rd_en), .dout(dout), .full(full), .empty(empty));

    always #5 clk = ~clk;

    // dieu khien tin hieu o canh xuong clk de tranh race voi canh len
    task push(input [WIDTH-1:0] d);
        begin
            @(negedge clk); din = d; wr_en = 1;
            @(negedge clk); wr_en = 0;
        end
    endtask

    task pop_check(input [WIDTH-1:0] exp);
        begin
            @(negedge clk);
            if (dout !== exp) begin
                $display("LOI: doc %h, mong doi %h", dout, exp);
                errors = errors + 1;
            end
            rd_en = 1;
            @(negedge clk); rd_en = 0;
        end
    endtask

    task check_flags(input exp_full, input exp_empty);
        begin
            if (full !== exp_full || empty !== exp_empty) begin
                $display("LOI co: full=%b empty=%b, mong doi full=%b empty=%b",
                         full, empty, exp_full, exp_empty);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("fifo_tb.vcd");
        $dumpvars(0, fifo_tb);
        #22 rst_n = 1;
        @(negedge clk);

        // 1. sau reset: rong
        check_flags(1'b0, 1'b1);

        // 2. day FIFO (4 phan tu), phai thanh day
        push(8'hA1); push(8'hB2); push(8'hC3); push(8'hD4);
        check_flags(1'b1, 1'b0);

        // 3. ghi them khi day: phai bi bo qua
        push(8'hE5);
        check_flags(1'b1, 1'b0);

        // 4. doc ra dung thu tu, E5 khong duoc xuat hien
        pop_check(8'hA1); pop_check(8'hB2); pop_check(8'hC3); pop_check(8'hD4);
        check_flags(1'b0, 1'b1);

        // 5. doc khi rong: khong duoc lam hong con tro
        @(negedge clk); rd_en = 1;
        @(negedge clk); rd_en = 0;
        push(8'h77);
        check_flags(1'b0, 1'b0);
        pop_check(8'h77);
        check_flags(1'b0, 1'b1);

        // 6. vong con tro (wraparound): ghi doc xen ke nhieu hon do sau
        for (i = 0; i < 10; i = i + 1) begin
            push(8'h10 + i);
            pop_check(8'h10 + i);
        end
        check_flags(1'b0, 1'b1);

        // 7. ghi va doc cung luc
        push(8'h11); push(8'h22);
        @(negedge clk); din = 8'h33; wr_en = 1; rd_en = 1;
        @(negedge clk); wr_en = 0; rd_en = 0;
        pop_check(8'h22);
        pop_check(8'h33);
        check_flags(1'b0, 1'b1);

        if (errors == 0) $display("PASS: FIFO dung");
        else             $display("FAIL: %0d loi", errors);
        $finish;
    end
endmodule
