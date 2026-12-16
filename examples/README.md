# Examples

Each example lives in its own subdirectory, with its own `README.md` explaining what it shows and how to run it.

Start with `and2`. `alu4` and `rv32i` build on each other and are best read in order; `adder_reg` only needs `and2`.

| Example | Description | Status |
| ------- | ----------- | ------ |
| [and2](and2/README.md) | Two-input AND gate translated from Verilog to HIF and back | Ready |
| [alu4](alu4/README.md) | Fault injection with `muffin` on a 4-bit CPU ALU: fault list, instrumentation and a fault coverage campaign | Ready |
| [rv32i](rv32i/README.md) | Fault list and instrumentation of a RISC-V CPU, and where the flow stops (memory arrays) | Ready |
| [adder_reg](adder_reg/README.md) | A registered full adder written in VHDL, translated to VHDL and to Verilog, and where Verilog to VHDL stops (variables in the architecture) | Ready |
