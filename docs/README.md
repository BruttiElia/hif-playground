# Docs

This folder holds one guide per goal, instead of a single long manual. Each guide is self-contained: pick the one that matches what you want to do and follow it from start to finish.

The idea is to cover three kinds of use:

- **Building and running** the whole stack. For a single project (`hif-core`, `hif-frontend`, `hif-backend`, `hif-muffin`, `hif-regression`) there is no guide here: follow the README of its own repository.
- **Running specific files** through the tools, to see how a given input is handled.
- **Triggering problems on purpose**, with inputs that reproduce known limitations or bugs, so they can be studied and reported to the repository that owns them.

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
