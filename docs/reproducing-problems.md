# Reproducing Problems

Trigger known issues on purpose with minimal inputs, so they can be studied, classified and reported to the repository that owns them.

Each problem here has a tiny input file, the exact commands, what you should see, and what is wrong. The goal is that anyone can reproduce it in a minute.

## Goal

By the end of a problem you will know:

- which stage of the toolchain fails,
- the smallest input that shows it,
- what the correct behavior would be.

## Prerequisites

- `verilog2hif`, `hif2verilog` and `muffin` on your `PATH` (see [full-stack.md](full-stack.md)). The VHDL problems also need `vhdl2hif` and `hif2vhdl`.
- Icarus Verilog (`iverilog`), used as an independent judge of the generated Verilog.

## How to report a problem

Before reporting, find out which stage fails. The toolchain is a chain, and the first stage that goes wrong is the one that owns the bug:

```mermaid
flowchart LR
    s["your .v file"] --> a{"original compiles<br/>with iverilog?"}
    a -- no --> x0["your input is invalid<br/>fix it first"]
    a -- yes --> b{"verilog2hif<br/>succeeds?"}
    b -- no --> x1["bug in hif-frontend"]
    b -- yes --> c{"hif2verilog output<br/>compiles with iverilog?"}
    c -- no --> x2["bug in hif-backend"]
    c -- yes --> d{"muffin succeeds?"}
    d -- no --> x3["bug in hif-muffin"]
    d -- yes --> ok["no bug in these stages"]
    classDef core fill:#7cb7ff,stroke:#1d4ed8,stroke-width:2px,color:#111
    classDef fe fill:#6ee7a0,stroke:#15803d,stroke-width:2px,color:#111
    classDef be fill:#fdba74,stroke:#c2410c,stroke-width:2px,color:#111
    classDef mu fill:#d8b4fe,stroke:#7e22ce,stroke-width:2px,color:#111
    classDef rg fill:#fde047,stroke:#a16207,stroke-width:2px,color:#111
    classDef hif fill:#f9a8d4,stroke:#be185d,stroke-width:2px,color:#111
    classDef file fill:#67e8f9,stroke:#0e7490,stroke-width:2px,color:#111
    classDef bad fill:#fca5a5,stroke:#b91c1c,stroke-width:2px,color:#111
    classDef neutral fill:#e5e7eb,stroke:#4b5563,stroke-width:2px,color:#111
    linkStyle default stroke:#8b949e,stroke-width:2px
    class s file
    class a,b,c,d rg
    class x0 neutral
    class x1,ok fe
    class x2 be
    class x3 mu
```

The chart is written for a Verilog input. A VHDL input or output follows the same logic with `vhdl2hif` and `hif2vhdl`, with one difference: the judge of a VHDL file is a VHDL compiler such as GHDL (`ghdl -a`), not `vhdl2hif`, which accepts some files the VHDL standard rejects.

To isolate a stage, remove the stages after it. For example, a backend problem should reproduce with only `verilog2hif` followed by `hif2verilog`, with `muffin` out of the chain. If it does, say so in the report: it tells the maintainers that `muffin` is not involved.

A good report contains:

1. The smallest input file that shows the problem.
2. The exact commands you ran.
3. What you expected and what you got.
4. The tool versions: the commit or tag of each repository you built (`git describe --tags --always` in each one).

Report it in the repository that owns the failing stage: [hif-frontend](https://github.com/hif-project/hif-frontend/issues), [hif-backend](https://github.com/hif-project/hif-backend/issues), [hif-muffin](https://github.com/hif-project/hif-muffin/issues).

Some limitations are already documented and are not bugs: see [known-limitations.md](https://github.com/hif-project/hif-muffin/blob/develop/docs/known-limitations.md) in `hif-muffin`.

## Known problems

| Problem | Affected tool | Input | Status |
| ------- | ------------- | ----- | ------ |
| [Memory arrays are written as broken Verilog](#backend-memory-arrays-are-written-as-broken-verilog) | `hif2verilog` | [mem4.v](problems/memory-array/mem4.v), [rv32i](../examples/rv32i/README.md) | Reproduced, not checked against the upstream issue tracker |
| [Verilog to VHDL declares variables in the architecture](#backend-verilog-to-vhdl-declares-variables-in-the-architecture) | `hif2vhdl` | [reg_xor.v](problems/vhdl-variable/reg_xor.v), [adder_reg](../examples/adder_reg/README.md) | Reproduced, tracked upstream as [hif-backend#94](https://github.com/hif-project/hif-backend/issues/94) |

## Frontend problems

TODO: no problems documented yet.

## Backend problems

### Backend: memory arrays are written as broken Verilog

**In one sentence:** a Verilog memory (`reg [7:0] mem [0:3];`) is read correctly by `verilog2hif`, but `hif2verilog` writes it back as a declaration that is not valid Verilog.

The input is [problems/memory-array/mem4.v](problems/memory-array/mem4.v): a 4-word, 8-bit memory with a write enable. The original compiles fine.

```verilog
reg [7:0] mem [0:3];
```

#### Reproduce

Work from the folder of the problem, and keep generated files in `work/`:

```sh
cd docs/problems/memory-array
mkdir -p work
```

1. The input is valid Verilog. This must print nothing and exit with 0:

   ```sh
   iverilog -o /dev/null mem4.v
   echo $?
   ```

2. Translate to HIF. This succeeds:

   ```sh
   verilog2hif -o work/mem4 mem4.v
   ```

3. Regenerate Verilog. The tool reports success. Run it from inside `work/` so its dump files stay there:

   ```sh
   cd work
   hif2verilog mem4.hif.xml -D generated
   cd ..
   ```

4. Look at the declaration of `mem` in the result:

   ```sh
   grep -n "reg .* mem" work/generated/mem4.v
   ```

5. Compile the regenerated Verilog:

   ```sh
   iverilog -o /dev/null work/generated/mem4.v
   ```

#### What you should see

```mermaid
flowchart LR
    a["mem4.v<br/>reg [7:0] mem [0:3]"] -- "verilog2hif<br/>OK" --> b(["HIF<br/>ARRAY of 4 words<br/>of 8 bits"])
    b -- "hif2verilog<br/>reports success" --> c["generated/mem4.v<br/>reg [3:0] mem = 08'bx...18'bx..."]
    c -- iverilog --> d["syntax error"]
    classDef core fill:#7cb7ff,stroke:#1d4ed8,stroke-width:2px,color:#111
    classDef fe fill:#6ee7a0,stroke:#15803d,stroke-width:2px,color:#111
    classDef be fill:#fdba74,stroke:#c2410c,stroke-width:2px,color:#111
    classDef mu fill:#d8b4fe,stroke:#7e22ce,stroke-width:2px,color:#111
    classDef rg fill:#fde047,stroke:#a16207,stroke-width:2px,color:#111
    classDef hif fill:#f9a8d4,stroke:#be185d,stroke-width:2px,color:#111
    classDef file fill:#67e8f9,stroke:#0e7490,stroke-width:2px,color:#111
    classDef bad fill:#fca5a5,stroke:#b91c1c,stroke-width:2px,color:#111
    classDef neutral fill:#e5e7eb,stroke:#4b5563,stroke-width:2px,color:#111
    linkStyle default stroke:#8b949e,stroke-width:2px
    class a file
    class b hif
    class c,d bad
```

Step 4 prints a line like this one (shortened here):

```text
reg [3:0] mem = 08'bxxxxxxxx18'bxxxxxxxx28'bxxxxxxxx38'bxxxxxxxx;
```

and step 5 fails:

```text
warning: Extra digits given for sized binary constant.
syntax error
error: Syntax error in variable list.
```

#### What is wrong

Compare the declaration with the original:

| | Original | Generated |
| --- | -------- | --------- |
| Element width | 8 bits | lost |
| Number of words | 4 | used as the bit width: `[3:0]` |
| Shape | array of 4 words | a single 4-bit vector |
| Initial value | none | four `8'bx` constants glued together with the word index in front of each (`0`, `1`, `2`, `3`) |

The correct output keeps the array shape, `reg [7:0] mem [0:3];`, and either has no initial value or one that is valid Verilog.

Two facts help to place the bug:

- The HIF produced by `verilog2hif` is right: it holds an `ARRAY` of 4 elements with an `AGGREGATE` initializer. The frontend is not at fault.
- `muffin` is not involved. It reproduces with only `verilog2hif` and `hif2verilog`.

So the failing stage is the Verilog code generator in `hif-backend`.

#### Why it matters

Any design with a memory or a register file is affected, which includes most CPUs. The [rv32i example](../examples/rv32i/README.md) shows the same problem on a real RISC-V core: its register file `x[0:31]` and its two memories `imem` and `dmem` are all written wrongly, so the instrumented core cannot be simulated.

#### Clean up

```sh
rm -rf work
```

### Backend: Verilog to VHDL declares variables in the architecture

**In one sentence:** when a clocked process reads a wire driven by an `assign`, `hif2vhdl` declares that wire as a plain `variable` in the architecture, which is not valid VHDL.

The input is [problems/vhdl-variable/reg_xor.v](problems/vhdl-variable/reg_xor.v): a flip-flop that stores `a ^ b` through an intermediate wire `x`.

```verilog
wire x = a ^ b;

always @(posedge clk)
    q <= x;
```

This needs `verilog2hif` and `hif2vhdl` on your `PATH`.

#### Reproduce

Work from the folder of the problem, and keep generated files in `work/`:

```sh
cd docs/problems/vhdl-variable
mkdir -p work
```

1. Translate to HIF. This succeeds:

   ```sh
   verilog2hif -o work/reg_xor reg_xor.v
   ```

2. Generate VHDL. The tool reports success:

   ```sh
   hif2vhdl work/reg_xor.hif.xml -D work/generated
   ```

3. Look at the declarations of the architecture:

   ```sh
   sed -n '/ARCHITECTURE/,/^BEGIN/p' work/generated/src/reg_xor.vhd
   ```

#### What you should see

```mermaid
flowchart LR
    a["reg_xor.v<br/>wire x = a ^ b"] -- "verilog2hif<br/>OK" --> b(["HIF<br/>VARIABLE x<br/>PROCEDURE hif_cone_x_0"])
    b -- "hif2vhdl<br/>reports success" --> c["generated/src/reg_xor.vhd<br/>variable x in the architecture"]
    c -- "any VHDL compiler" --> d["error"]
    classDef core fill:#7cb7ff,stroke:#1d4ed8,stroke-width:2px,color:#111
    classDef fe fill:#6ee7a0,stroke:#15803d,stroke-width:2px,color:#111
    classDef be fill:#fdba74,stroke:#c2410c,stroke-width:2px,color:#111
    classDef mu fill:#d8b4fe,stroke:#7e22ce,stroke-width:2px,color:#111
    classDef rg fill:#fde047,stroke:#a16207,stroke-width:2px,color:#111
    classDef hif fill:#f9a8d4,stroke:#be185d,stroke-width:2px,color:#111
    classDef file fill:#67e8f9,stroke:#0e7490,stroke-width:2px,color:#111
    classDef bad fill:#fca5a5,stroke:#b91c1c,stroke-width:2px,color:#111
    classDef neutral fill:#e5e7eb,stroke:#4b5563,stroke-width:2px,color:#111
    linkStyle default stroke:#8b949e,stroke-width:2px
    class a file
    class b hif
    class c,d bad
```

Step 3 prints:

```vhdl
ARCHITECTURE behav OF reg_xor IS

    variable x: std_logic := 'X';
    PROCEDURE hif_cone_x_0 IS
    BEGIN

        x := a xor b;

    END;

BEGIN
```

#### What is wrong

The VHDL standard allows a plain `variable` only inside a process or a subprogram. In the declarative part of an architecture only a `shared variable` is allowed, so the file is rejected by any VHDL compiler. A correct output would declare `x` as a `signal` driven by a concurrent assignment, or keep the variable inside the process that uses it.

Two facts help to place the bug:

- The HIF produced by `verilog2hif` is a valid way to describe the design: the wire becomes a `VARIABLE`, its `assign` becomes a procedure (a logic "cone", `hif_cone_x_0`), and the process calls the procedure right before reading `x`. `hif2verilog` turns the same HIF back into correct Verilog.
- The problem is in how `hif2vhdl` places those declarations. It also does not affect designs that come from VHDL: there, concurrent assignments stay in the `GLOBALACTION` and are written back as concurrent assignments.

So the failing stage is the VHDL code generator in `hif-backend`.

Do not use `vhdl2hif` to check the output. It is more tolerant than the standard and reads `work/generated/src/reg_xor.vhd` back without errors.

#### Why it matters

Verilog to VHDL is one of the translations the stack is meant to offer, and nearly every sequential design has an `assign` read by a clocked process. The [adder_reg example](../examples/adder_reg/README.md) shows the same problem when its design comes back from Verilog in step 4.

#### Clean up

```sh
rm -rf work
```

## Muffin problems

TODO: no problems documented yet.
