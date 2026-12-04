module uart_rx #(
    parameter CLKS_PER_BIT = 434
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx,
    output reg  [7:0] rx_data,
    output reg        rx_valid,     // xung 1 clock khi nhận xong 1 byte
    output reg        frame_error   // 1 nếu stop bit không phải mức 1
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    // 2 flip-flop synchronizer: đưa tín hiệu async vào clock domain của mình
    reg rx_ff1, rx_ff2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin rx_ff1 <= 1'b1; rx_ff2 <= 1'b1; end
        else        begin rx_ff1 <= rx;   rx_ff2 <= rx_ff1; end
    end

    reg [1:0]  state;
    reg [$clog2(CLKS_PER_BIT)-1:0] clk_cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shreg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE; clk_cnt <= 0; bit_idx <= 0; shreg <= 0;
            rx_data <= 0; rx_valid <= 1'b0; frame_error <= 1'b0;
        end else begin
            rx_valid <= 1'b0;
            case (state)
                IDLE: begin
                    clk_cnt <= 0; bit_idx <= 0;
                    if (rx_ff2 == 1'b0) state <= START;   // thấy cạnh xuống
                end
                START: begin
                    // đợi tới GIỮA start bit, kiểm tra còn mức 0 không
                    if (clk_cnt == (CLKS_PER_BIT-1)/2) begin
                        if (rx_ff2 == 1'b0) begin
                            clk_cnt <= 0; state <= DATA;
                        end else state <= IDLE;           // glitch, bỏ qua
                    end else clk_cnt <= clk_cnt + 1;
                end
                DATA: begin
                    if (clk_cnt == CLKS_PER_BIT-1) begin  // đúng giữa mỗi data bit
                        clk_cnt <= 0;
                        shreg[bit_idx] <= rx_ff2;
                        if (bit_idx == 3'd7) begin
                            bit_idx <= 0; state <= STOP;
                        end else bit_idx <= bit_idx + 1;
                    end else clk_cnt <= clk_cnt + 1;
                end
                STOP: begin
                    if (clk_cnt == CLKS_PER_BIT-1) begin  // giữa stop bit
                        clk_cnt     <= 0;
                        rx_data     <= shreg;
                        rx_valid    <= 1'b1;
                        frame_error <= (rx_ff2 != 1'b1);
                        state       <= IDLE;
                    end else clk_cnt <= clk_cnt + 1;
                end
            endcase
        end
    end
endmodule
