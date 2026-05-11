module buzzer_ctrl #(
    parameter CLK_FREQ = 50_000_000
)(
    input  wire clk,
    input  wire rst_n,
    input  wire trigger_start,  // 刺激出现脉冲
    input  wire trigger_fail,   // 失败脉冲
    input  wire trigger_good,   // 成功脉冲
    output reg  buzzer_out
);

localparam TONE_1K  = CLK_FREQ / 2000;   // 1kHz 半周期
localparam TONE_500 = CLK_FREQ / 1000;   // 500Hz 半周期
localparam TONE_1K5 = CLK_FREQ / 3000;   // 1.5kHz 半周期
localparam DUR_MS   = 200;
localparam DUR_CLK  = CLK_FREQ / 1000 * DUR_MS;
localparam DUR_W    = $clog2(DUR_CLK + 1);

reg [1:0]       mode;  // 0=关, 1=1kHz, 2=500Hz, 3=1.5kHz
reg [DUR_W-1:0] dur_cnt;
reg [16:0]      tone_cnt;
reg              tone_toggle;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        mode        <= 2'd0;
        dur_cnt     <= {DUR_W{1'b0}};
        tone_cnt    <= 17'd0;
        tone_toggle <= 1'b0;
        buzzer_out  <= 1'b0;
    end else begin
        if (trigger_start) begin
            mode     <= 2'd1;
            dur_cnt  <= {DUR_W{1'b0}};
            tone_cnt <= 17'd0;
            tone_toggle <= 1'b0;
        end else if (trigger_fail) begin
            mode     <= 2'd2;
            dur_cnt  <= {DUR_W{1'b0}};
            tone_cnt <= 17'd0;
            tone_toggle <= 1'b0;
        end else if (trigger_good) begin
            mode     <= 2'd3;
            dur_cnt  <= {DUR_W{1'b0}};
            tone_cnt <= 17'd0;
            tone_toggle <= 1'b0;
        end

        if (mode != 2'd0) begin
            if (dur_cnt >= DUR_CLK[DUR_W-1:0]) begin
                mode       <= 2'd0;
                buzzer_out <= 1'b0;
            end else begin
                dur_cnt <= dur_cnt + {{(DUR_W-1){1'b0}}, 1'b1};
                case (mode)
                    2'd1: begin
                        if (tone_cnt >= TONE_1K[16:0]) begin
                            tone_cnt    <= 17'd0;
                            tone_toggle <= ~tone_toggle;
                        end else
                            tone_cnt <= tone_cnt + 17'd1;
                    end
                    2'd2: begin
                        if (tone_cnt >= TONE_500[16:0]) begin
                            tone_cnt    <= 17'd0;
                            tone_toggle <= ~tone_toggle;
                        end else
                            tone_cnt <= tone_cnt + 17'd1;
                    end
                    2'd3: begin
                        if (tone_cnt >= TONE_1K5[16:0]) begin
                            tone_cnt    <= 17'd0;
                            tone_toggle <= ~tone_toggle;
                        end else
                            tone_cnt <= tone_cnt + 17'd1;
                    end
                    default: tone_toggle <= 1'b0;
                endcase
                buzzer_out <= tone_toggle;
            end
        end
    end
end

endmodule
