module reaction_timer_top #(
    parameter CLK_FREQ = 50_000_000
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       btn_start,
    input  wire       btn_react,

    output wire [7:0] seg0,
    output wire [7:0] seg1,
    output wire [7:0] seg2,
    output wire [7:0] seg3,

    output wire [3:0] led,
    output wire       buzzer,

    output wire       ms_tick_out,
    output wire [2:0] disp_mode_out,
    output wire [2:0] fsm_state_out
);

// 毫秒节拍
wire ms_tick;
ms_tick_gen #(.CLK_FREQ(CLK_FREQ)) u_ms_tick (
    .clk    (clk),
    .rst_n  (rst_n),
    .ms_tick(ms_tick)
);

// 按键消抖
wire start_db, start_pulse;
wire react_db, react_pulse;

debounce #(.STABLE_MS(20), .CLK_FREQ(CLK_FREQ)) u_deb_start (
    .clk        (clk),
    .rst_n      (rst_n),
    .btn_in     (btn_start),
    .btn_out    (start_db),
    .btn_posedge(start_pulse)
);

debounce #(.STABLE_MS(20), .CLK_FREQ(CLK_FREQ)) u_deb_react (
    .clk        (clk),
    .rst_n      (rst_n),
    .btn_in     (btn_react),
    .btn_out    (react_db),
    .btn_posedge(react_pulse)
);

// 随机数
wire [12:0] rand_delay;
lfsr_rng u_rng (
    .clk     (clk),
    .rst_n   (rst_n),
    .rand_val(rand_delay)
);

// 主控FSM
wire [12:0] display_val;
wire [2:0]  disp_mode;
wire        buzz_start, buzz_fail, buzz_good;
wire [3:0]  led_state;

wire [2:0] fsm_state;

reaction_fsm u_fsm (
    .clk        (clk),
    .rst_n      (rst_n),
    .ms_tick    (ms_tick),
    .start_pulse(start_pulse),
    .react_pulse(react_pulse),
    .rand_delay (rand_delay),
    .display_val(display_val),
    .disp_mode  (disp_mode),
    .buzz_start (buzz_start),
    .buzz_fail  (buzz_fail),
    .buzz_good  (buzz_good),
    .led_state  (led_state),
    .state_out  (fsm_state)
);

// 显示驱动
display_mux u_disp (
    .value(display_val),
    .mode (disp_mode),
    .seg0 (seg0),
    .seg1 (seg1),
    .seg2 (seg2),
    .seg3 (seg3)
);

// 蜂鸣器（预留）
buzzer_ctrl #(.CLK_FREQ(CLK_FREQ)) u_buzzer (
    .clk          (clk),
    .rst_n        (rst_n),
    .trigger_start(buzz_start),
    .trigger_fail (buzz_fail),
    .trigger_good (buzz_good),
    .buzzer_out   (buzzer)
);

// LED
assign led = led_state;

// 暴露内部信号给NVBoard顶层
assign ms_tick_out   = ms_tick;
assign disp_mode_out = disp_mode;
assign fsm_state_out = fsm_state;

endmodule
