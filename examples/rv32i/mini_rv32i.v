module mini_rv32i (
  input  wire        clk, // clock 
  input  wire        rst, // reset

  // --- MMIO ---
  input  wire [31:0] io_in_a, // 32-bit operand provided by the testbench
  input  wire [31:0] io_in_b, // 32-bit operand provided by the testbench
  input  wire [1:0]  io_op,        // 0=ADD, 1=SUB
  output reg  [31:0] io_out_res, // 32-bit output register to the testbench
  output reg         io_out_valid, // goes high (1) when the result is ready

  // Debug/term
  output reg  [31:0] x3_out, // value of register x3 (for debug), exports a 32-bit register to the outside
  output reg         done // signals the testbench that the program has finished by setting this to 1
);
  // ------------------ CPU state ------------------
  reg [31:0] x[0:31]; // array of 32 32-bit registers
  reg [31:0] pc; // program counter

  // Instruction ROM (1 KiB)
  reg [31:0] imem [0:255]; // array of 256 32-bit words
  initial begin
    $readmemh("firmware/prog.hex", imem); // before simulation starts, load the ROM contents from the hex file
  end
  wire [31:0] instr  = imem[pc[9:2]]; // fetch the instruction

  // Decode
  wire [6:0]  opcode = instr[6:0]; // instruction type: LOAD, STORE, OP-IMM, OP, BRANCH, LUI, SYSTEM
  wire [2:0]  funct3 = instr[14:12]; // instruction subtype, e.g. ADD/SUB for OP
  wire [6:0]  funct7 = instr[31:25]; // further instruction subtype, e.g. ADD/SUB for OP
  wire [4:0]  rs1    = instr[19:15]; // source 1
  wire [4:0]  rs2    = instr[24:20]; // source 2
  wire [4:0]  rd     = instr[11:7]; // destination

  wire [31:0] imm_i = {{20{instr[31]}}, instr[31:20]}; // sign-extended immediate, ready to use: sign bit replicated 20 times
  wire [31:0] imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]}; // sign-extended immediate, ready to use: sign bit replicated 20 times
  wire [31:0] imm_u = {instr[31:12], 12'b0}; // upper 20 bits go into positions [31:12], followed by 12 zeros
  wire [31:0] imm_b = {{19{instr[31]}}, instr[31], instr[7], // 13-bit offset, bits reordered as per the spec
                       instr[30:25], instr[11:8], 1'b0};

  // DMEM (1 KiB) @ 0x0000_0000..0x0000_03FF
  reg [31:0] dmem [0:255]; // array of 256 32-bit words

  // ----------- MMIO full addresses -----------
  localparam [31:0] MMIO_BASE = 32'h8000_0000; // MMIO peripheral base
  localparam [31:0] MMIO_A    = MMIO_BASE + 32'h0; // offset 0
  localparam [31:0] MMIO_B    = MMIO_BASE + 32'h4; // offset 4
  localparam [31:0] MMIO_OP   = MMIO_BASE + 32'h8; // offset 8
  localparam [31:0] MMIO_RES  = MMIO_BASE + 32'hC; // offset 12

  // MMIO reads (match on full address)
  function [31:0] mmio_read; // returns the 32-bit read data
    input [31:0] addr; // decode by address
    begin
      case (addr)
        MMIO_A:  mmio_read = io_in_a; // read data from input A
        MMIO_B:  mmio_read = io_in_b; // read data from input B
        MMIO_OP: mmio_read = {30'b0, io_op}; // read data from input OP (extended to 32 bits)
        default: mmio_read = 32'h0; // invalid address, return 0
      endcase
    end
  endfunction

  // MMIO writes (match on full address)
  task mmio_write; // if the CPU STOREs to address MMIO_RES, save the data to the output and raise the valid flag.
    input [31:0] addr;
    input [31:0] wdata; 
    begin
      if (addr == MMIO_RES) begin
        io_out_res   <= wdata; // write the output data
        io_out_valid <= 1'b1; // result ready
      end // do nothing for any other address
    end
  endtask

  // ----------- Useful combinational computations -----------
  wire [31:0] addr_i = x[rs1] + imm_i; // address for LW
  wire [31:0] addr_s = x[rs1] + imm_s; // address for SW

  integer i; // index for register reset
  always @(posedge clk) begin // clock cycle
    if (rst) begin // synchronous reset
      pc           <= 0; // reset PC
      done         <= 0; // reset done
      x3_out       <= 0; // reset x3_out
      io_out_res   <= 0; // reset output
      io_out_valid <= 0; // reset output-valid
      for (i=0;i<32;i=i+1) x[i] <= 0; // reset registers
    end else if (!done) begin
      // optional: clear output-valid if you want a 1-cycle pulse
      // io_out_valid <= 1'b0;

      case (opcode) // execute the instruction
        7'h37: begin // LUI
          if (rd!=0) x[rd] <= imm_u; // load imm_u into rd if rd!=x0
          pc <= pc + 4; // advance PC
        end

        7'h13: begin // OP-IMM (ADDI)
          if (funct3 == 3'b000) begin // ADDI
            if (rd!=0) x[rd] <= x[rs1] + imm_i; // execute ADDI if rd!=x0
          end
          pc <= pc + 4; // advance PC
        end

        7'h33: begin // OP (ADD/SUB)
          if (funct3 == 3'b000 && funct7 == 7'b0000000) begin // ADD
            if (rd!=0) x[rd] <= x[rs1] + x[rs2]; // execute ADD if rd!=x0
          end else
          if (funct3 == 3'b000 && funct7 == 7'b0100000) begin // SUB
            if (rd!=0) x[rd] <= x[rs1] - x[rs2]; // execute SUB if rd!=x0
          end
          pc <= pc + 4; // advance PC
        end

        7'h03: begin // LOAD (LW)
          if (funct3 == 3'b010) begin 
            if (addr_i[31:28] == 4'h8) begin
              if (rd!=0) x[rd] <= mmio_read(addr_i);
            end else begin
              if (rd!=0) x[rd] <= dmem[addr_i[9:2]];
            end
          end
          pc <= pc + 4;
        end

        7'h23: begin // STORE (SW)
          if (funct3 == 3'b010) begin
            if (addr_s[31:28] == 4'h8) begin
              mmio_write(addr_s, x[rs2]);
            end else begin
              dmem[addr_s[9:2]] <= x[rs2];
            end
          end
          pc <= pc + 4;
        end
        
        7'h63: begin // BRANCH (BEQ)
          if (funct3 == 3'b000) begin
            pc <= (x[rs1] == x[rs2]) ? (pc + imm_b) : (pc + 4);
          end else begin
            pc <= pc + 4; // other branches not implemented
          end
        end

        7'h73: begin // SYSTEM (EBREAK imm=1)
          if (instr[31:20] == 12'h001) begin
            done   <= 1;
            x3_out <= x[3];
          end
          pc <= pc + 4;
        end
        default: begin
          pc <= pc + 4; // NOP
        end
      endcase

      x[0] <= 32'b0; // x0 is always zero
    end
  end
endmodule
