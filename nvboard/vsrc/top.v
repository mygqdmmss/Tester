module top(
    input         clk,
    input         rst,
    input  [4:0]  btn,
    output [15:0] ledr,
    output [7:0]  seg0,
    output [7:0]  seg1,
    output [7:0]  seg2,
    output [7:0]  seg3,
    output [7:0]  seg4,
    output [7:0]  seg5,
    output [7:0]  seg6,
    output [7:0]  seg7,
    output        R16, G16, B16,
    output        R17, G17, B17
);

wire btn_start_raw = btn[2];  // BTNC
wire btn_react_raw = btn[0];  // BTNR
wire btn_reset_raw = btn[3];  // BTNU = soft reset

wire [7:0] core_seg0, core_seg1, core_seg2, core_seg3;
wire [3:0] core_led;
wire       core_buzzer;
wire       core_ms_tick;
wire [2:0] core_disp_mode;
wire [2:0] core_fsm_state;

// Debounce reset button using a simple synchronizer + counter
// (reuse the core's own clock; assert rst_n low when BTNU pressed)
reg [15:0] rst_btn_cnt;
reg        rst_btn_sync0, rst_btn_sync1;
reg        soft_rst;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        rst_btn_sync0 <= 1'b0;
        rst_btn_sync1 <= 1'b0;
        rst_btn_cnt   <= 16'd0;
        soft_rst      <= 1'b0;
    end else begin
        rst_btn_sync0 <= btn_reset_raw;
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

wire core_rst_n = ~rst & ~soft_rst;

reaction_timer_top #(
    .CLK_FREQ(400_000)
) u_core (
    .clk          (clk),
    .rst_n        (core_rst_n),
    .btn_start    (btn_start_raw),
    .btn_react    (btn_react_raw),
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

// Seg7 bit-order conversion
// Core: {dp,g,f,e,d,c,b,a} active-low
// NVBoard: {A,B,C,D,E,F,G,DP} active-low (just reverse bit order)
function [7:0] seg_convert(input [7:0] s);
    begin
        seg_convert = {s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]};
    end
endfunction

// Reaction time on seg3..seg0
assign seg0 = seg_convert(core_seg0);
assign seg1 = seg_convert(core_seg1);
assign seg2 = seg_convert(core_seg2);
assign seg3 = seg_convert(core_seg3);

// Hint text on seg7..seg4
// NVBoard active-low: {A,B,C,D,E,F,G,DP}, 0=ON, 1=OFF
localparam C_OFF  = 8'hFF;
localparam C_DASH = 8'b11111101; // only G on
localparam C_r    = 8'b11110101; // e,g
localparam C_d    = 8'b10000101; // b,c,d,e,g
localparam C_y    = 8'b10001001; // b,c,d,f,g
// NVBoard: {A,B,C,D,E,F,G,DP} active-low (0=ON)
// G: a,c,d,e,f,g on (no b) -> A=0,B=1,C=0,D=0,E=0,F=0,G=0,DP=1
localparam C_G    = 8'b01000001;
// o: c,d,e,g on            -> A=1,B=1,C=0,D=0,E=0,F=1,G=0,DP=1
localparam C_o    = 8'b11000101;
// A: a,b,c,e,f,g on (no d) -> A=0,B=0,C=0,D=1,E=0,F=0,G=0,DP=1
localparam C_A    = 8'b00010001;
// V: b,c,d,e,f on (like U) -> A=1,B=0,C=0,D=0,E=0,F=0,G=1,DP=1
localparam C_V    = 8'b10000011;

reg [7:0] hint7, hint6, hint5, hint4;
always @(*) begin
    case (core_fsm_state)
        3'd0: begin hint7=C_OFF; hint6=C_OFF; hint5=C_OFF; hint4=C_OFF; end
        3'd1: begin hint7=C_r;   hint6=C_d;   hint5=C_y;   hint4=C_DASH; end
        3'd2: begin hint7=C_DASH; hint6=C_G;  hint5=C_o;   hint4=C_DASH; end
        3'd3: begin hint7=C_OFF; hint6=C_OFF; hint5=C_OFF; hint4=C_OFF; end
        3'd4: begin hint7=C_A;   hint6=C_V;   hint5=C_G;   hint4=C_DASH; end
        default: begin hint7=C_OFF; hint6=C_OFF; hint5=C_OFF; hint4=C_OFF; end
    endcase
end

assign seg4 = hint4;
assign seg5 = hint5;
assign seg6 = hint6;
assign seg7 = hint7;

// LED effects - simple patterns driven by FSM state and ms_tick counter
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
        if (ms_cnt[6:0] == 7'd99)  // every ~100ms
            flow_pos <= (flow_pos >= 4'd15) ? 4'd0 : flow_pos + 4'd1;
        if (ms_cnt[7:0] == 8'd249) // every ~250ms
            blink <= ~blink;
    end
end

reg [15:0] led_pattern;
reg [2:0]  rgb0, rgb1;

// Flowing LED: 3-bit wide window that wraps around 16 positions
wire [31:0] flow_wide = {16'h0007, 16'h0007} << flow_pos;
wire [15:0] flow_led  = flow_wide[15:0] | flow_wide[31:16];

always @(*) begin
    case (core_fsm_state)
        3'd0: begin // IDLE - gentle single LED blink
            led_pattern = blink ? 16'h0180 : 16'h0000;
            rgb0 = 3'b000; rgb1 = 3'b000;
        end
        3'd1: begin // WAIT - flowing lights, red
            led_pattern = flow_led;
            rgb0 = 3'b100; rgb1 = 3'b100;
        end
        3'd2: begin // STIMULUS - all LEDs blink fast, green
            led_pattern = blink ? 16'hFFFF : 16'h0000;
            rgb0 = 3'b010; rgb1 = 3'b010;
        end
        3'd3: begin // RESULT - center glow, blue
            led_pattern = 16'h0FF0;
            rgb0 = 3'b001; rgb1 = 3'b001;
        end
        3'd4: begin // AVERAGE - alternating, cyan
            led_pattern = blink ? 16'hAAAA : 16'h5555;
            rgb0 = 3'b011; rgb1 = 3'b011;
        end
        default: begin
            led_pattern = 16'h0000;
            rgb0 = 3'b000; rgb1 = 3'b000;
        end
    endcase
end

assign ledr = led_pattern;
assign {R16, G16, B16} = rgb0;
assign {R17, G17, B17} = rgb1;

endmodule
