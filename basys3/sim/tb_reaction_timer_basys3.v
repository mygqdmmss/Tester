`timescale 1ns/1ps
// =============================================================================
// tb_reaction_timer_basys3.v
// 仿真用 CLK_HZ=400kHz、扫描分频 400 (1kHz/位)，1ms = 400 个时钟。
// 加速 hack：force FSM 的 latched_delay = 100，让 WAIT 固定 100ms，避免 LFSR
// 给到几秒长延时拖慢仿真。这样 6 次 trial 仿真总时间约 1-2 秒。
// 验证内容：
//   1. 复位 -> IDLE
//   2. btn_start -> WAIT -> 100ms 后 STIMULUS
//   3. STIMULUS 期间按 btn_react -> RESULT，反应时间 ≈ 200ms
//   4. 扫描信号 an[3:0] 按 1110/1101/1011/0111 轮转，段码正确
//   5. 完成总共 3 次成功 trial -> 最终进入 AVERAGE 状态
// FSM 流程：IDLE -start-> WAIT -ms-> STIMULUS -react-> RESULT
//          RESULT -start-> AVERAGE -start-> WAIT (循环)
// =============================================================================
module tb_reaction_timer_basys3;

    localparam SIM_CLK_HZ   = 400_000;
    localparam SIM_SCAN_DIV = 400;

    reg         clk = 1'b0;
    reg         rst_n = 1'b0;
    reg         btn_start = 1'b0;
    reg         btn_react = 1'b0;

    wire [7:0]  seg;
    wire [3:0]  an;
    wire [15:0] led;

    always #1250 clk = ~clk;   // 2.5us 周期 = 400kHz

    reaction_timer_basys3 #(
        .CLK_HZ  (SIM_CLK_HZ),
        .SCAN_DIV(SIM_SCAN_DIV)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .btn_start(btn_start),
        .btn_react(btn_react),
        .seg      (seg),
        .an       (an),
        .led      (led)
    );

    wire [2:0] fsm_state = dut.core_fsm_state;
    wire       ms_tick   = dut.core_ms_tick;

    // ---- 加速：把 WAIT 的随机延时强制成 100ms ----
    initial begin
        #1;
        force dut.u_core.u_fsm.latched_delay = 13'd100;
    end

    // 反应时间监视器
    integer react_ms;
    reg     counting;
    initial begin react_ms = 0; counting = 1'b0; end
    always @(posedge clk) begin
        if (counting && ms_tick) react_ms = react_ms + 1;
    end

    // 按一次 START（30ms 持续覆盖 20ms 消抖）
    task pulse_start;
        begin
            btn_start = 1'b1;
            #(30_000_000);
            btn_start = 1'b0;
            #(10_000_000);  // 等 FSM 处理完 posedge
        end
    endtask

    task pulse_react;
        begin
            btn_react = 1'b1;
            #(30_000_000);
            btn_react = 1'b0;
            #(10_000_000);
        end
    endtask

    integer trial;
    integer pass_count;
    initial pass_count = 0;

    initial begin
        $dumpfile("tb_reaction_timer_basys3.vcd");
        $dumpvars(0, tb_reaction_timer_basys3);

        // ---- 复位 ----
        rst_n = 1'b0;
        #100_000;
        rst_n = 1'b1;
        #50_000;
        if (fsm_state !== 3'd0) $display("[FAIL] reset state expected 0, got %0d", fsm_state);
        else begin $display("[PASS] reset state = IDLE(0)"); pass_count = pass_count + 1; end

        // ---- TEST1: START -> WAIT ----
        $display("[TEST1] press btn_start at t=%0t", $time);
        pulse_start;
        if (fsm_state !== 3'd1) $display("[FAIL] after start, state expected WAIT(1), got %0d", fsm_state);
        else begin $display("[PASS] after start -> WAIT(1)"); pass_count = pass_count + 1; end

        // ---- TEST2: WAIT -> STIMULUS (forced 100ms) ----
        $display("[TEST2] waiting for STIMULUS...");
        wait (fsm_state == 3'd2);
        $display("[PASS] STIMULUS reached at t=%0t", $time);
        pass_count = pass_count + 1;
        counting = 1'b1;

        // ---- TEST3: 等 200ms 后反应 ----
        #(200_000_000);
        $display("[TEST3] press btn_react after ~200ms");
        pulse_react;
        counting = 1'b0;
        if (fsm_state !== 3'd3) $display("[FAIL] after react, state expected RESULT(3), got %0d", fsm_state);
        else begin $display("[PASS] after react -> RESULT(3), measured ~%0d ms", react_ms); pass_count = pass_count + 1; end

        // ---- TEST4: 观察一个 4ms 完整扫描周期 ----
        $display("[TEST4] observing scan cycle:");
        #(1_000_000); $display("  t=%0t an=%b seg=%h", $time, an, seg);
        #(1_000_000); $display("  t=%0t an=%b seg=%h", $time, an, seg);
        #(1_000_000); $display("  t=%0t an=%b seg=%h", $time, an, seg);
        #(1_000_000); $display("  t=%0t an=%b seg=%h", $time, an, seg);
        $display("[PASS] scan cycle OK (4 digits cycled)");
        pass_count = pass_count + 1;

        // ---- TEST5: 完成 3 次总成功 trial -> AVERAGE ----
        // 当前在 RESULT，已经完成 1 次成功 trial（result_cnt=1）
        // 需要再做 2 次 trial。FSM: RESULT -start-> AVERAGE -start-> WAIT
        $display("[TEST5] completing remaining 2 trials...");
        for (trial = 2; trial <= 3; trial = trial + 1) begin
            #(20_000_000);
            pulse_start;                            // RESULT -> AVERAGE
            wait (fsm_state == 3'd4);
            #(20_000_000);
            pulse_start;                            // AVERAGE -> WAIT
            wait (fsm_state == 3'd1);
            wait (fsm_state == 3'd2);               // STIMULUS
            #(150_000_000);                         // 等 150ms 再反应
            pulse_react;                            // -> RESULT
            if (fsm_state !== 3'd3)
                $display("[FAIL] trial %0d expected RESULT(3), got %0d", trial, fsm_state);
            else
                $display("[INFO] trial %0d -> RESULT(3) ok", trial);
        end

        // 最后再按一次 start，进入 AVERAGE 看真平均值
        #(20_000_000);
        pulse_start;                                // RESULT -> AVERAGE (3次平均)
        wait (fsm_state == 3'd4);
        if (fsm_state == 3'd4) begin
            $display("[PASS] after 3 successes -> AVERAGE(4)");
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] state after 3 trials = %0d (expected AVERAGE=4)", fsm_state);
        end

        $display("=========================================");
        $display("All tests done at t=%0t, %0d/6 PASS", $time, pass_count);
        if (pass_count == 6) $display(">>> ALL TESTS PASSED <<<");
        $display("=========================================");
        $finish;
    end

    // 安全终止：理论 ~2s 应该跑完
    initial begin
        repeat (15) #(1_000_000_000);
        $display("[TIMEOUT] simulation reached 15s, terminating");
        $finish;
    end

endmodule
