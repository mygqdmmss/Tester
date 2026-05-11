module lfsr_rng (
    input  wire        clk,
    input  wire        rst_n,
    output wire [12:0] rand_val
);

reg [15:0] lfsr;

wire feedback = lfsr[15] ^ lfsr[14] ^ lfsr[12] ^ lfsr[3];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        lfsr <= 16'hACE1;
    else
        lfsr <= {lfsr[14:0], feedback};
end

// 映射到 500~5000 范围
wire [12:0] raw = lfsr[12:0];
wire [12:0] mod_val = (raw > 13'd4500) ? (raw - 13'd4501) : raw;
assign rand_val = mod_val + 13'd500;

endmodule
