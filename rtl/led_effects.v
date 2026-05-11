module led_effects #(
    parameter CLK_FREQ = 50_000_000
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        ms_tick,
    input  wire [2:0]  fsm_state,  // 0=IDLE 1=WAIT 2=STIMULUS 3=RESULT 4=AVERAGE

    output reg  [15:0] led_out,
    output reg  [2:0]  rgb0,       // {R, G, B}
    output reg  [2:0]  rgb1
);

reg [9:0]  ms_cnt;
reg [3:0]  flow_pos;
reg        blink_state;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ms_cnt      <= 10'd0;
        flow_pos    <= 4'd0;
        blink_state <= 1'b0;
    end else if (ms_tick) begin
        if (ms_cnt >= 10'd999)
            ms_cnt <= 10'd0;
        else
            ms_cnt <= ms_cnt + 10'd1;

        // 流水灯步进 100ms
        if (ms_cnt % 100 == 0) begin
            if (flow_pos >= 4'd15)
                flow_pos <= 4'd0;
            else
                flow_pos <= flow_pos + 4'd1;
        end

        // 闪烁翻转 250ms
        if (ms_cnt % 250 == 0)
            blink_state <= ~blink_state;
    end
end

always @(*) begin
    case (fsm_state)
        3'd0: begin // IDLE
            led_out = 16'h0000;
            rgb0 = 3'b000;
            rgb1 = 3'b000;
        end
        3'd1: begin // WAIT: 流水灯, 红
            led_out = (16'h0007 << flow_pos) | (16'h0007 >> (16 - flow_pos));
            rgb0 = 3'b100;
            rgb1 = 3'b100;
        end
        3'd2: begin // STIMULUS: 全闪, 绿
            led_out = blink_state ? 16'hFFFF : 16'h0000;
            rgb0 = 3'b010;
            rgb1 = 3'b010;
        end
        3'd3: begin // RESULT: 中间常亮, 蓝
            led_out = 16'h0FF0;
            rgb0 = 3'b001;
            rgb1 = 3'b001;
        end
        3'd4: begin // AVERAGE: 奇偶交替, 青
            led_out = blink_state ? 16'hAAAA : 16'h5555;
            rgb0 = 3'b011;
            rgb1 = 3'b011;
        end
        default: begin
            led_out = 16'h0000;
            rgb0 = 3'b000;
            rgb1 = 3'b000;
        end
    endcase
end

endmodule
