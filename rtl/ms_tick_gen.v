module ms_tick_gen #(
    parameter CLK_FREQ = 50_000_000
)(
    input  wire clk,
    input  wire rst_n,
    output reg  ms_tick
);

localparam DIVISOR = CLK_FREQ / 1000;
localparam CNT_W      = (DIVISOR > 1) ? $clog2(DIVISOR) : 1;
localparam DIVISOR_M1 = DIVISOR - 1;

reg [CNT_W-1:0] cnt;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        cnt     <= {CNT_W{1'b0}};
        ms_tick <= 1'b0;
    end else if (cnt >= DIVISOR_M1[CNT_W-1:0]) begin
        cnt     <= {CNT_W{1'b0}};
        ms_tick <= 1'b1;
    end else begin
        cnt     <= cnt + {{(CNT_W-1){1'b0}}, 1'b1};
        ms_tick <= 1'b0;
    end
end

endmodule
