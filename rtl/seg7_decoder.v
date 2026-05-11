module seg7_decoder (
    input  wire [3:0] digit,
    input  wire       show_dash,
    input  wire       show_pipe,
    input  wire       blank,
    output reg  [7:0] seg
);

// seg[7:0] = {dp, g, f, e, d, c, b, a}, active-low(共阳)

always @(*) begin
    if (blank)
        seg = 8'hFF;
    else if (show_dash)
        seg = 8'b1_0111111;  // 横杠: 只亮g段
    else if (show_pipe)
        seg = 8'b1_1111001;  // 竖线: b,c段
    else begin
        case (digit)
            4'h0: seg = 8'b1_1000000;
            4'h1: seg = 8'b1_1111001;
            4'h2: seg = 8'b1_0100100;
            4'h3: seg = 8'b1_0110000;
            4'h4: seg = 8'b1_0011001;
            4'h5: seg = 8'b1_0010010;
            4'h6: seg = 8'b1_0000010;
            4'h7: seg = 8'b1_1111000;
            4'h8: seg = 8'b1_0000000;
            4'h9: seg = 8'b1_0010000;
            4'hA: seg = 8'b1_0001000;
            4'hB: seg = 8'b1_0000011;
            4'hC: seg = 8'b1_1000110;
            4'hD: seg = 8'b1_0100001;
            4'hE: seg = 8'b1_0000110;
            4'hF: seg = 8'b1_0001110;
            default: seg = 8'hFF;
        endcase
    end
end

endmodule
