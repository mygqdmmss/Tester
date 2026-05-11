module reaction_fsm (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        ms_tick,
    input  wire        start_pulse,
    input  wire        react_pulse,
    input  wire [12:0] rand_delay,

    output reg  [12:0] display_val,
    output reg  [2:0]  disp_mode,
    // disp_mode: 0=blank, 1=dash, 2=pipe, 3=number, 4=FAIL, 5=average

    output reg         buzz_start,
    output reg         buzz_fail,
    output reg         buzz_good,

    output reg  [3:0]  led_state,
    output wire [2:0]  state_out
);

localparam S_IDLE     = 3'd0;
localparam S_WAIT     = 3'd1;
localparam S_STIMULUS = 3'd2;
localparam S_RESULT   = 3'd3;
localparam S_AVERAGE  = 3'd4;

reg [2:0]  state;
assign state_out = state;
reg [12:0] delay_cnt;
reg [12:0] react_cnt;
reg [12:0] latched_delay;

// 最近3次有效成绩循环缓冲
reg [12:0] result_buf [0:2];
reg [1:0]  result_idx;
reg [1:0]  result_cnt;
reg        cheat_flag;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state        <= S_IDLE;
        delay_cnt    <= 13'd0;
        react_cnt    <= 13'd0;
        display_val  <= 13'd0;
        disp_mode    <= 3'd0;
        latched_delay<= 13'd0;
        result_idx   <= 2'd0;
        result_cnt   <= 2'd0;
        result_buf[0]<= 13'd0;
        result_buf[1]<= 13'd0;
        result_buf[2]<= 13'd0;
        buzz_start   <= 1'b0;
        buzz_fail    <= 1'b0;
        buzz_good    <= 1'b0;
        led_state    <= 4'b0000;
        cheat_flag   <= 1'b0;
    end else begin
        // 脉冲信号默认拉低
        buzz_start <= 1'b0;
        buzz_fail  <= 1'b0;
        buzz_good  <= 1'b0;

        case (state)
            S_IDLE: begin
                disp_mode  <= 3'd0;
                led_state  <= 4'b0000;
                cheat_flag <= 1'b0;
                if (start_pulse) begin
                    state         <= S_WAIT;
                    latched_delay <= rand_delay;
                    delay_cnt     <= 13'd0;
                    react_cnt     <= 13'd0;
                    disp_mode     <= 3'd1;
                    led_state     <= 4'b1111;
                end
            end

            S_WAIT: begin
                // 等待阶段按反应键 -> 标记作弊
                if (react_pulse)
                    cheat_flag <= 1'b1;

                if (ms_tick) begin
                    if (delay_cnt >= latched_delay) begin
                        state      <= S_STIMULUS;
                        react_cnt  <= 13'd0;
                        disp_mode  <= 3'd2;
                        buzz_start <= 1'b1;
                        led_state  <= 4'b1010;
                    end else begin
                        delay_cnt <= delay_cnt + 13'd1;
                    end
                end
            end

            S_STIMULUS: begin
                if (react_pulse) begin
                    if (cheat_flag || react_cnt < 13'd100) begin
                        // 作弊或过快 -> FAIL
                        state       <= S_RESULT;
                        disp_mode   <= 3'd4;
                        display_val <= 13'd0;
                        buzz_fail   <= 1'b1;
                        led_state   <= 4'b0101;
                    end else begin
                        state       <= S_RESULT;
                        disp_mode   <= 3'd3;
                        display_val <= react_cnt;
                        buzz_good   <= 1'b1;
                        led_state   <= 4'b1111;
                        // 存入循环缓冲
                        result_buf[result_idx] <= react_cnt;
                        result_idx <= (result_idx == 2'd2) ? 2'd0 : result_idx + 2'd1;
                        if (result_cnt < 2'd3)
                            result_cnt <= result_cnt + 2'd1;
                    end
                end else if (ms_tick) begin
                    if (react_cnt >= 13'd5000) begin
                        // 超时 -> FAIL
                        state       <= S_RESULT;
                        disp_mode   <= 3'd4;
                        display_val <= 13'd0;
                        buzz_fail   <= 1'b1;
                        led_state   <= 4'b0101;
                    end else begin
                        react_cnt <= react_cnt + 13'd1;
                    end
                end
            end

            S_RESULT: begin
                if (start_pulse) begin
                    // 计算平均值
                    state     <= S_AVERAGE;
                    disp_mode <= 3'd5;
                    if (result_cnt == 2'd0)
                        display_val <= 13'd0;
                    else if (result_cnt == 2'd1)
                        display_val <= result_buf[0];
                    else if (result_cnt == 2'd2)
                        display_val <= (result_buf[0] + result_buf[1]) / 2;
                    else
                        display_val <= (result_buf[0] + result_buf[1] + result_buf[2]) / 3;
                end
            end

            S_AVERAGE: begin
                if (start_pulse) begin
                    state         <= S_WAIT;
                    latched_delay <= rand_delay;
                    delay_cnt     <= 13'd0;
                    react_cnt     <= 13'd0;
                    disp_mode     <= 3'd1;
                    led_state     <= 4'b1111;
                    cheat_flag    <= 1'b0;
                end
            end

            default: state <= S_IDLE;
        endcase
    end
end

endmodule
