# Full Stack

Build and run the whole HIF stack, from a clean machine to a working Verilog to HIF to Verilog round trip.

Every step is a command you type yourself. Read what each one does before running it.

## What you will build

| Repository | Provides | Depends on |
| ---------- | -------- | ---------- |
| `hif-core` | `libhif.so`, the shared library defining the HIF data model | Poco |
| `hif-frontend` | `verilog2hif`, `vhdl2hif` | `hif-core`, Flex, Bison |
| `hif-backend` | `hif2verilog`, `hif2vhdl` (and `hif2sc` if SystemC is installed) | `hif-core` |
| `hif-muffin` | `muffin`, fault injection | `hif-core`, network access |

`hif-core` must be built first, because the other three link against it:

```mermaid
flowchart LR
    core["1. hif-core<br/>libhif.so"] --> fe["2. hif-frontend"]
    core --> be["3. hif-backend"]
    core --> mu["4. hif-muffin"]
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
```

The arrows show build order. The three tools are independent of each other, so you can build only the ones you need.

Here is where the system packages are needed:

```mermaid
flowchart TB
    poco["libpoco-dev<br/>Poco"] --> core["hif-core"]
    fb["flex + bison"] --> fe["hif-frontend"]
    net["git + network"] --> mu["hif-muffin<br/>downloads json"]
    sc["SystemC<br/><i>optional</i>"] -.-> be["hif-backend<br/>enables hif2sc"]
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
    class poco,fb,net,sc neutral
    class core core
    class fe fe
    class mu mu
    class be be
```

## 1. Install the prerequisites

Linux is the only supported platform. On Ubuntu/Debian:

```sh
sudo apt update
sudo apt install build-essential cmake git libpoco-dev flex bison
```

What each package is for:

- `build-essential`: the C++ compiler and `make`.
- `cmake`: the build system used by every repository.
- `git`: to download the sources.
- `libpoco-dev`: the Poco libraries (Foundation, Util, XML) needed by `hif-core`.
- `flex`, `bison`: parser generators needed by `hif-frontend`.

Optional extras:

```sh
sudo apt install iverilog doxygen clang-tidy
```

`iverilog` simulates Verilog (used by some tests), `doxygen` builds the documentation, `clang-tidy` runs static analysis.

Check what you have:

```sh
g++ --version
cmake --version
git --version
bison --version
flex --version
```

Use CMake 3.20 or newer: `hif-muffin` and `hif-regression` require it, the other repositories only need 3.1.

## 2. Get the sources

The repositories find each other as sibling directories, so they must all be cloned into the same parent directory:

```sh
mkdir hif
cd hif
git clone --branch develop https://github.com/hif-project/hif-core.git
git clone --branch develop https://github.com/hif-project/hif-frontend.git
git clone --branch develop https://github.com/hif-project/hif-backend.git
git clone --branch develop https://github.com/hif-project/hif-muffin.git
```

`--branch develop` gets the latest development state. Some fixes, for example one that `hif-muffin` relies on, are not in any release tag yet.

You should now have four sibling directories. This layout matters: the build of each tool looks for `../hif-core` to find the library.

```mermaid
flowchart TB
    h["hif/"] --- c["hif-core/"]
    h --- f["hif-frontend/"]
    h --- b["hif-backend/"]
    h --- m["hif-muffin/"]
    f -. finds ../hif-core .-> c
    b -. finds ../hif-core .-> c
    m -. finds ../hif-core .-> c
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
    class h neutral
    class c core
    class f fe
    class b be
    class m mu
```

## 3. Build

All commands are run from the `hif/` directory. Build in this order.

### hif-core

```sh
cmake -S hif-core -B hif-core/build -DCMAKE_BUILD_TYPE=Release
cmake --build hif-core/build --parallel
```

- `cmake -S hif-core -B hif-core/build` configures the project: `-S` is the source directory and `-B` the build directory, which CMake creates.
- `-DCMAKE_BUILD_TYPE=Release` builds the optimized version.
- `cmake --build ... --parallel` compiles using all CPU cores.

When it finishes, `hif-core/build/` contains `libhif.so`. This step takes the longest.

If CMake stops with `Could not find a package configuration file provided by "Poco"`, `libpoco-dev` is missing.

### hif-frontend

```sh
cmake -S hif-frontend -B hif-frontend/build -DCMAKE_BUILD_TYPE=Release
cmake --build hif-frontend/build --parallel
```

CMake finds `hif-core` by itself because it is the sibling `../hif-core`. No `make install` is needed. If you cloned it elsewhere, tell CMake where it is:

```sh
cmake -S hif-frontend -B hif-frontend/build -DHIF_DIR=/path/to/hif-core
```

Result: `hif-frontend/build/verilog2hif` and `hif-frontend/build/vhdl2hif`.

If CMake reports that Flex or Bison is not found, install `flex` and `bison`.

### hif-backend

```sh
cmake -S hif-backend -B hif-backend/build -DCMAKE_BUILD_TYPE=Release
cmake --build hif-backend/build --parallel
```

Result: `hif-backend/build/hif2verilog` and `hif-backend/build/hif2vhdl`. The third generator, `hif2sc`, is built only if SystemC is installed. If it is not, it is skipped silently and the others build normally.

### hif-muffin

```sh
cmake -S hif-muffin -B hif-muffin/build -DCMAKE_BUILD_TYPE=Release
cmake --build hif-muffin/build --parallel
```

This one downloads the `json` library while configuring, so it needs network access and `git`.

Result: `hif-muffin/build/muffin`.

You can build only the repositories you need. For the first example, `hif-core`, `hif-frontend` and `hif-backend` are enough.

## 4. Make the tools available

Put the build directories on your `PATH`, still from the `hif/` directory:

```sh
export PATH=$PWD/hif-frontend/build:$PWD/hif-backend/build:$PWD/hif-muffin/build:$PATH
```

`$PWD` expands to the current directory, so the paths are absolute. This only lasts for the current terminal: run it again in every new one, or add the line, with full paths, to your `~/.bashrc`.

This is what the shell does when you type a tool name:

```mermaid
flowchart LR
    t["verilog2hif"] --> p{"in a directory<br/>listed in PATH?"}
    p -- yes --> l{"libhif.so found?<br/>(LD_LIBRARY_PATH)"}
    p -- no --> e1["command not found"]
    l -- yes --> r["tool runs"]
    l -- no --> e2["error about libhif.so"]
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
    class t file
    class p,l rg
    class e1,e2 bad
    class r fe
```

If a tool later fails with an error about `libhif.so`, the loader cannot find the library built by `hif-core`:

```sh
export LD_LIBRARY_PATH=$PWD/hif-core/build:$LD_LIBRARY_PATH
```

## 5. Check that it works

### The tools start

```sh
verilog2hif --version
vhdl2hif --version
hif2verilog --version
hif2vhdl --version
muffin --version
```

Each prints a banner and `version 1.0.0`. That is the internal tool version and is not tied to the repository release tags, so `1.0.0` is expected.

### The test suites pass

```sh
ctest --test-dir hif-core/build --output-on-failure
ctest --test-dir hif-frontend/build --output-on-failure
ctest --test-dir hif-backend/build --output-on-failure
ctest --test-dir hif-muffin/build --output-on-failure
```

A test that needs a sibling build or `iverilog` and does not find it is skipped, not failed. If you expect a test to run and it did not, look for "not found" lines in the CMake configure output.

### A real round trip

Run the first example, [and2](../examples/and2/README.md). It translates a small Verilog module to HIF and regenerates Verilog from it, using `verilog2hif` and `hif2verilog` by hand. To check the VHDL tools, `vhdl2hif` and `hif2vhdl`, run [adder_reg](../examples/adder_reg/README.md) too.

## 6. Next steps

- [examples/](../examples/README.md): more examples.
- [running-specific-files.md](running-specific-files.md): run your own Verilog or VHDL files through the tools.
- Each repository has its own README with all its options: [hif-core](https://github.com/hif-project/hif-core#readme), [hif-frontend](https://github.com/hif-project/hif-frontend#readme), [hif-backend](https://github.com/hif-project/hif-backend#readme), [hif-muffin](https://github.com/hif-project/hif-muffin#readme).

## Updating later

To pick up new changes, pull in each repository and rebuild in the same order:

```sh
git -C hif-core pull
cmake --build hif-core/build --parallel
```

Do the same for the other repositories. If `hif-core` changed, rebuild the others too, because they link against it.
