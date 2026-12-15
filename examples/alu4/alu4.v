// 4-bit ALU: the arithmetic/logic core of a CPU datapath.
//
//   op  operation       result
//   000 ADD             a + b
//   001 SUB             a - b
//   010 AND             a & b
//   011 OR              a | b
//   100 XOR             a ^ b
//   101 SHIFT LEFT      a << 1
//   110 SHIFT RIGHT     a >> 1
//   111 PASS B          b
//
// Flags:
//   zero  = 1 when the result is 0
//   carry = carry out of ADD, borrow out of SUB, 0 for every other op
module alu4(
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire [2:0] op,
    output wire [3:0] result,
    output wire       zero,
    output wire       carry
);

wire [4:0] sum  = {1'b0, a} + {1'b0, b};
wire [4:0] diff = {1'b0, a} - {1'b0, b};

wire [4:0] full = (op == 3'b000) ? sum :
                  (op == 3'b001) ? diff :
                  (op == 3'b010) ? {1'b0, a & b} :
                  (op == 3'b011) ? {1'b0, a | b} :
                  (op == 3'b100) ? {1'b0, a ^ b} :
                  (op == 3'b101) ? {1'b0, a[2:0], 1'b0} :
                  (op == 3'b110) ? {2'b00, a[3:1]} :
                                   {1'b0, b};

assign result = full[3:0];
assign carry  = full[4];
assign zero   = (full[3:0] == 4'b0000);

endmodule
