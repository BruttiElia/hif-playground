# HIF Playground

Guides and hands-on examples for the HIF toolchain: build the full stack from source, run Verilog and VHDL designs through each tool, and reproduce the known problems.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Getting the Sources](#getting-the-sources)
4. [Building the Full Stack](#building-the-full-stack)
5. [Running and Verifying](#running-and-verifying)
6. [Examples](#examples)
7. [Troubleshooting](#troubleshooting)
8. [Repository Structure](#repository-structure)

## Overview

HIF (HDL-Independent Format) is an intermediate representation for hardware descriptions. The toolchain is split across several repositories under <https://github.com/hif-project>:

| Repository | Role | Main outputs |
| ---------- | ---- | ------------ |
| [hif-core](https://github.com/hif-project/hif-core) | Shared C++17 AST/IR library defining the HIF data model | `libhif.so` |
| [hif-frontend](https://github.com/hif-project/hif-frontend) | Flex/Bison parsers: Verilog/VHDL to HIF | `verilog2hif`, `vhdl2hif` |
| [hif-backend](https://github.com/hif-project/hif-backend) | Code generators: HIF to Verilog/VHDL (and SystemC, if available) | `hif2verilog`, `hif2vhdl`, `hif2sc` |
| [hif-muffin](https://github.com/hif-project/hif-muffin) | Automatic stuck-at fault injection on HIF designs | `muffin` |
| [hif-regression](https://github.com/hif-project/hif-regression) | Cross-repository integration and regression testing | scripts only, nothing to link against |

### How the repositories depend on each other

`hif-core` is the base of the stack: `hif-frontend`, `hif-backend` and `hif-muffin` all link against it, so it must be built first. `hif-regression` only drives the others.

```mermaid
flowchart BT
    core["<b>hif-core</b><br/>libhif.so<br/>HIF data model"]
    fe["<b>hif-frontend</b><br/>verilog2hif<br/>vhdl2hif"]
    be["<b>hif-backend</b><br/>hif2verilog<br/>hif2vhdl"]
    mu["<b>hif-muffin</b><br/>muffin"]
    rg["<b>hif-regression</b><br/>scripts"]
    fe -- links --> core
    be -- links --> core
    mu -- links --> core
    rg -. builds and tests .-> fe
    rg -. builds and tests .-> be
    rg -. builds and tests .-> mu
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
    class core core
    class fe fe
    class be be
    class mu mu
    class rg rg
```

### How a design flows through the tools

Every tool reads or writes HIF, so HIF is the common format between them.

```mermaid
flowchart LR
    src["Verilog / VHDL<br/>source"]
    fe["hif-frontend<br/>verilog2hif / vhdl2hif"]
    hif1(["HIF"])
    mu["hif-muffin<br/>muffin<br/><i>optional</i>"]
    hif2(["HIF"])
    be["hif-backend<br/>hif2verilog / hif2vhdl"]
    out["Verilog / VHDL<br/>output"]
    src --> fe --> hif1 --> be --> out
    hif1 -.-> mu -.-> hif2 -.-> be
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
    class src,out file
    class fe fe
    class be be
    class mu mu
    class hif1,hif2 hif
```

## Prerequisites

Linux is the only supported and tested platform.

| Requirement | Needed by | Notes |
| ----------- | --------- | ----- |
| C++17 compiler (GCC or Clang) | all | |
| CMake >= 3.20 | all | `hif-muffin` and `hif-regression` need 3.20; the other repositories need 3.1 |
| git | all | `hif-muffin` also needs network access: CMake downloads the `json` library while configuring |
| Poco (Foundation, Util, XML) | `hif-core` | |
| Flex, Bison | `hif-frontend` | |
| Icarus Verilog (`iverilog`) | tests and examples | optional, for the simulated tests |
| SystemC | `hif-backend` | optional, enables `hif2sc`; silently skipped if not found |
| Doxygen | all | optional, for documentation |
| clang-tidy | all | optional, for static analysis |
| Python 3 with PyYAML | `hif-regression` | |

On Ubuntu/Debian:

```sh
# Required packages only
sudo apt install build-essential cmake git libpoco-dev flex bison

# Everything, including tests, documentation and static analysis
sudo apt install build-essential cmake git libpoco-dev flex bison \
    iverilog doxygen clang-tidy python3 python3-yaml
```

## Getting the Sources

The repositories find each other as siblings, so clone them all into the same parent directory:

```sh
mkdir hif && cd hif
for repo in hif-core hif-frontend hif-backend hif-muffin; do
    git clone --branch develop https://github.com/hif-project/$repo.git
done
```

Use `develop`, not a release tag, when you need the latest fixes. For example, `hif-muffin` relies on a change that is not in the `v1.1.0` tag.

To also get the regression suite:

```sh
git clone https://github.com/hif-project/hif-regression.git
```

## Building the Full Stack

This is the short version. For a step-by-step walkthrough with explanations and common errors, read [docs/full-stack.md](docs/full-stack.md).

### Manual build

Build `hif-core` first, since the other repositories link against it. They find `../hif-core` automatically, so no `make install` is needed:

```sh
for repo in hif-core hif-frontend hif-backend hif-muffin; do
    cmake -S $repo -B $repo/build -DCMAKE_BUILD_TYPE=Release
    cmake --build $repo/build --parallel
done
```

If `hif-core` is not a sibling directory and is not installed system-wide, point CMake at it:

```sh
cmake -S hif-frontend -B hif-frontend/build -DHIF_DIR=/path/to/hif-core
```

Build options shared by all repositories:

- `STRICT_WARNINGS` (default: ON): enable strict compiler warnings.
- `WARNINGS_AS_ERRORS` (default: OFF): treat all warnings as errors.

### Automated build with hif-regression

`hif-regression` can clone and build the whole toolchain into `.workspace/`, in dependency order:

```sh
cd hif-regression
python3 scripts/build_toolchain.py --manifest develop --build-type Release --parallel 2
```

Use `--manifest stable` to build the released baseline instead of `develop`. More options are in the `hif-regression` docs (`docs/running.md`).

## Running and Verifying

### Make the tools available

Put the build directories on your `PATH`:

```sh
export PATH=$PWD/hif-frontend/build:$PWD/hif-backend/build:$PWD/hif-muffin/build:$PATH
```

If a tool complains about `libhif.so`, add the `hif-core` build to the loader path:

```sh
export LD_LIBRARY_PATH=$PWD/hif-core/build:$LD_LIBRARY_PATH
```

### Check that the tools run

```sh
verilog2hif --version
vhdl2hif --version
hif2verilog --version
hif2vhdl --version
muffin --version
```

All HIF tools report `version 1.0.0`. This is the internal tool version and is not tied to the repository release tags.

### Run each repository's tests

```sh
for repo in hif-core hif-frontend hif-backend hif-muffin; do
    ctest --test-dir $repo/build --output-on-failure
done
```

Tests that depend on a sibling build or on `iverilog` are skipped, not failed, if the dependency is not found. Check the CMake configure output for "not found" lines if you expect one to have run.

### Smoke test: Verilog to HIF and back

The [and2 example](examples/and2/README.md) takes a two-input AND gate through the first two tools and explains every step in detail. For the same check starting from VHDL, see the [adder_reg example](examples/adder_reg/README.md).

```mermaid
flowchart LR
    a["and2.v"] -- verilog2hif --> b(["and2.hif.xml"]) -- hif2verilog --> c["generated/and2.v"]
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
    class a,c file
    class b hif
```

### Cross-repository regression

`hif-regression` checks that the repositories still work together:

```sh
cd hif-regression
python3 scripts/run_regression.py --manifest-label develop
```

## Examples

See [examples/](examples/README.md) for the full list.

| Example | Description | Status |
| ------- | ----------- | ------ |
| [and2](examples/and2/README.md) | Two-input AND gate translated from Verilog to HIF and back | Ready |
| [alu4](examples/alu4/README.md) | Fault injection with `muffin` on a 4-bit CPU ALU: fault list, instrumentation and a fault coverage campaign | Ready |
| [rv32i](examples/rv32i/README.md) | Fault list and instrumentation of a RISC-V CPU, and where the flow stops (memory arrays) | Ready |
| [adder_reg](examples/adder_reg/README.md) | A registered full adder written in VHDL, translated to VHDL and to Verilog, and where Verilog to VHDL stops (variables in the architecture) | Ready |

## Troubleshooting

TODO: Common build errors and their fixes.

## Repository Structure

```text
hif-playground/
├── docs/        extended guides
├── examples/    one subdirectory per example
├── scripts/     helper scripts shared by the examples
├── .gitignore
└── README.md
```
