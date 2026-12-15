# HIF Playground

A collection of examples showing how to build the full HIF stack from source.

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

`hif-core` is the base of the stack: `hif-frontend`, `hif-backend` and `hif-muffin` all link against it. A typical flow through the tools is:

```text
Verilog/VHDL -> hif-frontend -> HIF -> hif-muffin (optional) -> HIF -> hif-backend -> Verilog/VHDL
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
hif2verilog --version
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

Save this as `and2.v`:

```verilog
module and2(
    input wire a,
    input wire b,
    output wire y
);

assign y = a & b;

endmodule
```

Then translate it to HIF and regenerate Verilog from it:

```sh
verilog2hif and2.v -o and2.hif.xml
mkdir -p generated
hif2verilog and2.hif.xml -D generated
```

The regenerated `generated/and2.v` should contain the same `and2` module, with the same ports and an `always @( a, b )` block assigning `y <= a & b`.

### Cross-repository regression

`hif-regression` checks that the repositories still work together:

```sh
cd hif-regression
python3 scripts/run_regression.py --manifest-label develop
```

## Examples

TODO: List of the available examples, each with a short description and a link.

| Example | Description | Status |
| ------- | ----------- | ------ |
| _TBD_   | _TBD_       | _TBD_  |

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
