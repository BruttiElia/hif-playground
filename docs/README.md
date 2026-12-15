# Docs

This folder holds one guide per goal, instead of a single long manual. Each guide is self-contained: pick the one that matches what you want to do and follow it from start to finish.

The idea is to cover three kinds of use:

- **Building and running** the whole stack. For a single project (`hif-core`, `hif-frontend`, `hif-backend`, `hif-muffin`, `hif-regression`) there is no guide here: follow the README of its own repository.
- **Running specific files** through the tools, to see how a given input is handled.
- **Triggering problems on purpose**, with inputs that reproduce known limitations or bugs, so they can be studied and reported to the repository that owns them.

Where to start:

```mermaid
flowchart TD
    q{"What do you want to do?"}
    q --> a["Build and run<br/>the whole stack"] --> a1["full-stack.md"]
    q --> b["Work on a single project"] --> b1["README of that repository"]
    q --> c["Try my own files"] --> c1["running-specific-files.md"]
    q --> d["Reproduce a known problem"] --> d1["reproducing-problems.md"]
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
    class q rg
    class a,b,c,d neutral
    class a1,b1,c1,d1 file
```

## Guides

### Build and run

| Guide | Goal |
| ----- | ---- |
| [full-stack.md](full-stack.md) | Build and run the whole stack |

### Single projects

These are documented in their own repositories, so they are not duplicated here:

| Project | Documentation |
| ------- | ------------- |
| `hif-core` | [README](https://github.com/hif-project/hif-core#readme) |
| `hif-frontend` | [README](https://github.com/hif-project/hif-frontend#readme) |
| `hif-backend` | [README](https://github.com/hif-project/hif-backend#readme) |
| `hif-muffin` | [README](https://github.com/hif-project/hif-muffin#readme) |
| `hif-regression` | [README](https://github.com/hif-project/hif-regression#readme) |

### Run specific files

| Guide | Goal |
| ----- | ---- |
| [running-specific-files.md](running-specific-files.md) | Run chosen Verilog, VHDL or HIF files through the tools |

### Reproduce problems

| Guide | Goal |
| ----- | ---- |
| [reproducing-problems.md](reproducing-problems.md) | Trigger known issues on purpose and capture the results |
