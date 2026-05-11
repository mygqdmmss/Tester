// =============================================================================
// reaction_timer_basys3.v
// Basys3 (xc7a35tcpg236-1) 顶层包装：
//   - 板载 100MHz 时钟  -> reaction_timer_top 内部所有定时按 100MHz 配置
//   - 4 位共阳数码管分时扫描显示反应时间 (ms)
//   - 16 个 LED 复刻 nvboard 顶层的 LED 灯效
//   - 无蜂鸣器（buzzer 输出留空，与 nvboard 顶层一致）
// =============================================================================
module reaction_timer_basys3 #(
    parameter CLK_HZ   = 100_000_000,   // 板载 100MHz；仿真时可覆盖
    parameter SCAN_DIV = 100_000        // 扫描分频：每位刷新周期=SCAN_DIV/CLK_HZ 秒
)(
    input  wire        clk,        // W5  100MHz
    input  wire        rst_n,      // V17 SW0 (上=正常, 下=复位)
    input  wire        btn_reset,  // T18 BTNU 软复位 (按住=复位, 松开=正常)
    input  wire        btn_start,  // U18 BTNC
    input  wire        btn_react,  // T17 BTNR

    output wire [7:0]  seg,        // {DP,CG,CF,CE,CD,CC,CB,CA} active-low
    output wire [3:0]  an,         // AN3..AN0 active-low
    output wire [15:0] led
);

// ---- 软复位：BTNU 同步+消抖 (复刻 nvboard 顶层的逻辑) ----
reg [15:0] rst_btn_cnt;
reg        rst_btn_sync0, rst_btn_sync1;
reg        soft_rst;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rst_btn_sync0 <= 1'b0;
        rst_btn_sync1 <= 1'b0;
        rst_btn_cnt   <= 16'd0;
        soft_rst      <= 1'b0;
    end else begin
        rst_btn_sync0 <= btn_reset;
        rst_btn_sync1 <= rst_btn_sync0;
        if (rst_btn_sync1) begin
            if (rst_btn_cnt < 16'd8000)
                rst_btn_cnt <= rst_btn_cnt + 16'd1;
            else
                soft_rst <= 1'b1;
        end else begin
            rst_btn_cnt <= 16'd0;
            soft_rst    <= 1'b0;
        end
    end
end

wire core_rst_n = rst_n & ~soft_rst;

// ---- 例化原核心 ----
wire [7:0] core_seg0, core_seg1, core_seg2, core_seg3;
wire [3:0] core_led;
wire       core_buzzer;     // 不使用，留空
wire       core_ms_tick;
wire [2:0] core_disp_mode;
wire [2:0] core_fsm_state;

reaction_timer_top #(.CLK_FREQ(CLK_HZ)) u_core (
    .clk          (clk),
    .rst_n        (core_rst_n),
    .btn_start    (btn_start),
    .btn_react    (btn_react),
    .seg0         (core_seg0),
    .seg1         (core_seg1),
    .seg2         (core_seg2),
    .seg3         (core_seg3),
    .led          (core_led),
    .buzzer       (core_buzzer),
    .ms_tick_out  (core_ms_tick),
    .disp_mode_out(core_disp_mode),
    .fsm_state_out(core_fsm_state)
);

// ---- 数码管分时扫描 (每位 1ms, 整体 250Hz 刷新, 无闪烁) ----
localparam SCAN_W     = (SCAN_DIV > 1) ? $clog2(SCAN_DIV) : 1;
localparam SCAN_DIV_M = SCAN_DIV - 1;

reg [SCAN_W-1:0] scan_cnt;
reg [1:0]        digit_sel;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        scan_cnt  <= {SCAN_W{1'b0}};
        digit_sel <= 2'd0;
    end else if (scan_cnt >= SCAN_DIV_M[SCAN_W-1:0]) begin
        scan_cnt  <= {SCAN_W{1'b0}};
        digit_sel <= digit_sel + 2'd1;
    end else begin
        scan_cnt  <= scan_cnt + {{(SCAN_W-1){1'b0}}, 1'b1};
    end
end

reg [7:0] cur_seg;
reg [3:0] cur_an;
always @(*) begin
    case (digit_sel)
        2'd0: begin cur_seg = core_seg0; cur_an = 4'b1110; end // AN0 个位
        2'd1: begin cur_seg = core_seg1; cur_an = 4'b1101; end // AN1 十位
        2'd2: begin cur_seg = core_seg2; cur_an = 4'b1011; end // AN2 百位
        2'd3: begin cur_seg = core_seg3; cur_an = 4'b0111; end // AN3 千位
        default: begin cur_seg = 8'hFF; cur_an = 4'b1111; end
    endcase
end

// core seg 格式 {dp,g,f,e,d,c,b,a} 与 Basys3 seg[7:0]={DP,CG,CF,CE,CD,CC,CB,CA}
// 完全一致，直接透传
assign seg = cur_seg;
assign an  = cur_an;

// ---- LED 灯效 (复刻 nvboard 顶层) ----
reg [9:0]  ms_cnt;
reg [3:0]  flow_pos;
reg        blink;

always @(posedge clk or negedge core_rst_n) begin
    if (!core_rst_n) begin
        ms_cnt   <= 10'd0;
        flow_pos <= 4'd0;
        blink    <= 1'b0;
    end else if (core_ms_tick) begin
        ms_cnt <= (ms_cnt >= 10'd999) ? 10'd0 : ms_cnt + 10'd1;
        if (ms_cnt[6:0] == 7'd99)   // 每 ~100ms 流水一次
            flow_pos <= (flow_pos >= 4'd15) ? 4'd0 : flow_pos + 4'd1;
        if (ms_cnt[7:0] == 8'd249)  // 每 ~250ms 闪一下
            blink <= ~blink;
    end
end

wire [31:0] flow_wide = {16'h0007, 16'h0007} << flow_pos;
wire [15:0] flow_led  = flow_wide[15:0] | flow_wide[31:16];

reg [15:0] led_pattern;
always @(*) begin
    case (core_fsm_state)
        3'd0: led_pattern = blink ? 16'h0180 : 16'h0000; // IDLE: 中间一对慢闪
        3'd1: led_pattern = flow_led;                    // WAIT: 流水
        3'd2: led_pattern = blink ? 16'hFFFF : 16'h0000; // STIMULUS: 全部快闪
        3'd3: led_pattern = 16'h0FF0;                    // RESULT: 中间常亮
        3'd4: led_pattern = blink ? 16'hAAAA : 16'h5555; // AVERAGE: 交替
        default: led_pattern = 16'h0000;
    endcase
end

assign led = led_pattern;

endmodule
