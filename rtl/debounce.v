module debounce #(
    parameter STABLE_MS = 20,
    parameter CLK_FREQ  = 50_000_000
)(
    input  wire clk,
    input  wire rst_n,
    input  wire btn_in,
    output reg  btn_out,
    output reg  btn_posedge
);

localparam CLK_PER_MS = CLK_FREQ / 1000;
localparam THRESHOLD  = CLK_PER_MS * STABLE_MS;
localparam CNT_W      = (THRESHOLD > 1) ? $clog2(THRESHOLD + 1) : 1;

reg [CNT_W-1:0] cnt;
reg              btn_sync0, btn_sync1;
reg              btn_prev;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        btn_sync0 <= 1'b0;
        btn_sync1 <= 1'b0;
    end else begin
        btn_sync0 <= btn_in;
        btn_sync1 <= btn_sync0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        cnt     <= {CNT_W{1'b0}};
        btn_out <= 1'b0;
    end else if (btn_sync1 != btn_out) begin
        if (cnt >= THRESHOLD[CNT_W-1:0]) begin
            cnt     <= {CNT_W{1'b0}};
            btn_out <= btn_sync1;
        end else begin
            cnt <= cnt + {{(CNT_W-1){1'b0}}, 1'b1};
        end
    end else begin
        cnt <= {CNT_W{1'b0}};
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        btn_prev    <= 1'b0;
        btn_posedge <= 1'b0;
    end else begin
        btn_prev    <= btn_out;
        btn_posedge <= btn_out & ~btn_prev;
    end
end

endmodule
