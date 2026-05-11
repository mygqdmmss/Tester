`timescale 1ns / 1ps

module tb_reaction_timer;

localparam CLK_FREQ  = 1_000;
localparam CLK_HALF  = 5;  // 10ns period

reg        clk;
reg        rst_n;
reg        btn_start;
reg        btn_react;

wire [7:0] seg0, seg1, seg2, seg3;
wire [3:0] led;
wire       buzzer;
wire       ms_tick_out;
wire [2:0] disp_mode_out, fsm_state_out;

reaction_timer_top #(.CLK_FREQ(CLK_FREQ)) uut (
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

initial clk = 0;
always #CLK_HALF clk = ~clk;

// 1 design-ms = (CLK_FREQ/1000) clock cycles
// With CLK_FREQ=1000, that's 1 cycle = 2*CLK_HALF ns
// ONE_MS = time for one ms_tick = (CLK_FREQ/1000) * 2 * CLK_HALF ns
localparam CYCLES_PER_MS = CLK_FREQ / 1000;
localparam ONE_MS = (CYCLES_PER_MS < 1 ? 1 : CYCLES_PER_MS) * 2 * CLK_HALF;

task wait_ms(input integer n);
    begin
        #(n * ONE_MS);
    end
endtask

// Button press with debounce hold time
// With CLK_FREQ=1000, STABLE_MS=20, threshold = (1000/1000)*20 = 20 cycles
task press_start;
    begin
        btn_start = 1'b1;
        #(30 * 2 * CLK_HALF);
        btn_start = 1'b0;
        #(30 * 2 * CLK_HALF);
    end
endtask

task press_react;
    begin
        btn_react = 1'b1;
        #(30 * 2 * CLK_HALF);
        btn_react = 1'b0;
        #(30 * 2 * CLK_HALF);
    end
endtask

// Wait until FSM enters a specific state, with timeout
task wait_for_state(input [2:0] target_state, input integer timeout_ms);
    integer elapsed;
    begin
        elapsed = 0;
        while (uut.u_fsm.state !== target_state && elapsed < timeout_ms) begin
            wait_ms(1);
            elapsed = elapsed + 1;
        end
        if (elapsed >= timeout_ms)
            $display("  WARNING: Timed out waiting for state %0d after %0d ms", target_state, timeout_ms);
    end
endtask

// seg7 to character for debug
function [7:0] seg_char;
    input [7:0] seg;
    begin
        case (seg)
            8'b1_1000000: seg_char = "0";
            8'b1_1111001: seg_char = "1";
            8'b1_0100100: seg_char = "2";
            8'b1_0110000: seg_char = "3";
            8'b1_0011001: seg_char = "4";
            8'b1_0010010: seg_char = "5";
            8'b1_0000010: seg_char = "6";
            8'b1_1111000: seg_char = "7";
            8'b1_0000000: seg_char = "8";
            8'b1_0010000: seg_char = "9";
            8'b1_0001000: seg_char = "A";
            8'b1_0001110: seg_char = "F";
            8'b1_0111111: seg_char = "-";
            8'b1_1000111: seg_char = "L";
            8'hFF:        seg_char = " ";
            default:      seg_char = "?";
        endcase
    end
endfunction

task show_display;
    begin
        $display("  Display: %s%s%s%s  (mode=%0d, val=%0d)",
                 seg_char(seg3), seg_char(seg2), seg_char(seg1), seg_char(seg0),
                 uut.u_fsm.disp_mode, uut.u_fsm.display_val);
    end
endtask

integer test_pass;

initial begin
    $dumpfile("reaction_timer.vcd");
    $dumpvars(0, tb_reaction_timer);

    rst_n     = 1'b0;
    btn_start = 1'b0;
    btn_react = 1'b0;
    test_pass = 0;

    #(20 * 2 * CLK_HALF);
    rst_n = 1'b1;
    #(10 * 2 * CLK_HALF);

    // ========================================
    $display("");
    $display("=== Test 1: Normal reaction (~250ms) ===");
    // ========================================
    press_start;

    // Wait for FSM to reach STIMULUS state (||||)
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared! Waiting 250ms to react...");

    wait_ms(250);
    press_react;
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd3) begin
        $display("  PASS: Reaction time = %0d ms", uut.u_fsm.display_val);
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Unexpected mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("=== Test 2: Show average ===");
    // ========================================
    press_start;
    wait_ms(1);
    show_display;
    if (uut.u_fsm.disp_mode == 3'd5) begin
        $display("  PASS: Average display = %0d ms", uut.u_fsm.display_val);
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Unexpected mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("=== Test 3: Second reaction (~180ms) ===");
    // ========================================
    press_start;
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared! Waiting 180ms to react...");

    wait_ms(180);
    press_react;
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd3) begin
        $display("  PASS: Reaction time = %0d ms", uut.u_fsm.display_val);
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Unexpected mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("=== Test 4: Third reaction (~300ms), then check 3-test avg ===");
    // ========================================
    press_start;  // show average
    wait_ms(1);
    press_start;  // new test
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared! Waiting 300ms to react...");

    wait_ms(300);
    press_react;
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd3) begin
        $display("  PASS: Reaction time = %0d ms", uut.u_fsm.display_val);
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Unexpected mode %0d", uut.u_fsm.disp_mode);

    // Now check 3-test average
    press_start;
    wait_ms(1);
    show_display;
    $display("  3-test average = %0d ms", uut.u_fsm.display_val);

    // ========================================
    $display("");
    $display("=== Test 5: Cheating (press react during wait) ===");
    // ========================================
    press_start;  // start new test from average state
    wait_ms(100); // in the wait (----) phase
    $display("  Pressing REACT during wait phase (cheating)...");
    press_react;

    // Wait for stimulus to appear
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared. Pressing react...");
    wait_ms(200);
    press_react;
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd4) begin
        $display("  PASS: FAIL correctly detected (cheating)");
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Expected FAIL display, got mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("=== Test 6: Timeout (>5000ms, no reaction) ===");
    // ========================================
    press_start;  // average
    wait_ms(1);
    press_start;  // new test
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared. NOT pressing react...");

    // Wait for timeout (5000ms + margin)
    wait_for_state(3'd3, 5100);  // S_RESULT
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd4) begin
        $display("  PASS: FAIL correctly detected (timeout)");
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Expected FAIL display, got mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("=== Test 7: Too fast reaction (<100ms) ===");
    // ========================================
    press_start;  // average
    wait_ms(1);
    press_start;  // new test
    wait_for_state(3'd2, 6000);
    $display("  Stimulus appeared. Reacting after only 50ms...");

    wait_ms(50);
    press_react;
    wait_ms(1);

    show_display;
    if (uut.u_fsm.disp_mode == 3'd4) begin
        $display("  PASS: FAIL correctly detected (too fast)");
        test_pass = test_pass + 1;
    end else
        $display("  FAIL: Expected FAIL display, got mode %0d", uut.u_fsm.disp_mode);

    // ========================================
    $display("");
    $display("======================================");
    $display("Results: %0d / 7 tests passed", test_pass);
    $display("======================================");
    $display("");

    #(100 * 2 * CLK_HALF);
    $finish;
end

// Watchdog
initial begin
    #(200_000_000_000);  // 200 seconds sim time
    $display("ERROR: Simulation timeout watchdog!");
    $finish;
end

endmodule
