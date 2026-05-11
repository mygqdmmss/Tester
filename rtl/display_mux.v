module display_mux (
    input  wire [12:0] value,
    input  wire [2:0]  mode,
    // mode: 0=全灭, 1=横杠, 2=竖线, 3=数值, 4=FaiL, 5=均值

    output wire [7:0]  seg0,  // 个位
    output wire [7:0]  seg1,  // 十位
    output wire [7:0]  seg2,  // 百位
    output wire [7:0]  seg3   // 千位
);

wire is_blank = (mode == 3'd0);
wire is_dash  = (mode == 3'd1);
wire is_pipe  = (mode == 3'd2);
wire is_fail  = (mode == 3'd4);

// BCD转换
wire [15:0] bcd;
bin2bcd u_bcd (
    .bin (value),
    .bcd (bcd)
);

// FaiL 显示: F(0xF), A(0xA), i(数字1), L(特殊段码)
wire [3:0] fail_d3 = 4'hF;
wire [3:0] fail_d2 = 4'hA;
wire [3:0] fail_d1 = 4'h1;
wire [3:0] fail_d0 = 4'h0;  // L 在seg0单独处理

wire [3:0] num_d3 = bcd[15:12];
wire [3:0] num_d2 = bcd[11:8];
wire [3:0] num_d1 = bcd[7:4];
wire [3:0] num_d0 = bcd[3:0];

wire [3:0] digit3 = is_fail ? fail_d3 : num_d3;
wire [3:0] digit2 = is_fail ? fail_d2 : num_d2;
wire [3:0] digit1 = is_fail ? fail_d1 : num_d1;
wire [3:0] digit0 = is_fail ? fail_d0 : num_d0;

seg7_decoder u_seg3 (
    .digit    (digit3),
    .show_dash(is_dash),
    .show_pipe(is_pipe),
    .blank    (is_blank),
    .seg      (seg3)
);

seg7_decoder u_seg2 (
    .digit    (digit2),
    .show_dash(is_dash),
    .show_pipe(is_pipe),
    .blank    (is_blank),
    .seg      (seg2)
);

seg7_decoder u_seg1 (
    .digit    (digit1),
    .show_dash(is_dash),
    .show_pipe(is_pipe),
    .blank    (is_blank),
    .seg      (seg1)
);

wire [7:0] seg0_normal;
seg7_decoder u_seg0 (
    .digit    (digit0),
    .show_dash(is_dash),
    .show_pipe(is_pipe),
    .blank    (is_blank),
    .seg      (seg0_normal)
);

// L字符: d,e,f段亮 -> 8'b1_1000111
assign seg0 = is_fail ? 8'b1_1000111 : seg0_normal;

endmodule


// Double-Dabble BCD转换
module bin2bcd (
    input  wire [12:0] bin,
    output reg  [15:0] bcd
);

integer i;

always @(*) begin
    bcd = 16'd0;
    for (i = 12; i >= 0; i = i - 1) begin
        if (bcd[3:0]   >= 5) bcd[3:0]   = bcd[3:0]   + 4'd3;
        if (bcd[7:4]   >= 5) bcd[7:4]   = bcd[7:4]   + 4'd3;
        if (bcd[11:8]  >= 5) bcd[11:8]  = bcd[11:8]  + 4'd3;
        if (bcd[15:12] >= 5) bcd[15:12] = bcd[15:12] + 4'd3;
        bcd = {bcd[14:0], bin[i]};
    end
end

endmodule
