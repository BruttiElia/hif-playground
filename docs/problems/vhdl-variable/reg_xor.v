module reg_xor(
    input  wire clk,
    input  wire a,
    input  wire b,
    output reg  q
);

wire x = a ^ b;

always @(posedge clk)
    q <= x;

endmodule
