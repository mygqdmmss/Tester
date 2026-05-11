`timescale 1ns / 1ps

// ----------------------------------------------------------------------------
// 时序仿真 (Post-Implementation Timing Simulation) 专用 testbench
//
// 与 tb_reaction_timer.v 的区别：
//   1. 不访问 DUT 内部信号 (如 uut.u_fsm.state)，只驱动/观察外部端口。
//      原因：实现后网表被综合器优化/扁平化，内部层次与 RTL 不一致。
//   2. 不重载 CLK_FREQ 参数，因为网表中的参数已被固化为综合时的常量。
//   3. 只跑极短的时间 (~1us)，用于展示门级延迟；不再做功能覆盖测试
//      (功能正确性由 tb_reaction_timer.v 做的 behavioral 仿真保证)。
// ----------------------------------------------------------------------------

module tb_timing_sim;

reg        clk;
reg        rst_n;
reg        btn_start;
reg        btn_react;

wire [7:0] seg0, seg1, seg2, seg3;
wire [3:0] led;
wire       buzzer;
wire       ms_tick_out;
wire [2:0] disp_mode_out;
wire [2:0] fsm_state_out;

// 注意：此处不再传入 .CLK_FREQ() 参数 —— 时序网表不接受
reaction_timer_top uut (
    .clk          (clk),
    .rst_n        (rst_n),
    .btn_start    (btn_start),
    .btn_react    (btn_react),
    .seg0         (seg0),
    .seg1         (seg1),
    .seg2         (seg2),
    .seg3         (seg3),
    .led          (led),
    .buzzer       (buzzer),
    .ms_tick_out  (ms_tick_out),
    .disp_mode_out(disp_mode_out),
    .fsm_state_out(fsm_state_out)
);

// 50MHz 时钟 (20ns 周期，匹配 XDC)
initial clk = 0;
always #10 clk = ~clk;

initial begin
    // 初始状态
    rst_n     = 1'b0;
    btn_start = 1'b0;
    btn_react = 1'b0;

    // 保持复位 100ns
    #100;
    rst_n = 1'b1;

    // 等待一段时间让内部状态稳定
    #200;

    // 按一下 START（短脉冲，不指望去抖通过，仅观察门级传播）
    btn_start = 1'b1;
    #200;
    btn_start = 1'b0;

    #200;

    // 按一下 REACT
    btn_react = 1'b1;
    #200;
    btn_react = 1'b0;

    #400;

    $display("Timing simulation finished at %0t", $time);
    $finish;
end

endmodule
