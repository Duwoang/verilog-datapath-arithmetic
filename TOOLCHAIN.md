# Toolchain & Conventions

## Verified Environment

- **OS:** Ubuntu on WSL2 (Windows host)
- **Primary Simulator & Linter:** Verilator `5.020` (`make lint`, `make regress`)
  - Simulation flags: `--binary --timing --assert -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNOPTFLAT`
  - Note: `--assert` ensures SystemVerilog immediate `assert` statements are never silently ignored (in addition, all testbenches use explicit `if (...) $fatal(1, ...)` checks).
  - Lint flags: `--lint-only -Wall -Wno-DECLFILENAME -Wno-UNOPTFLAT`
- **Secondary Simulator:** Icarus Verilog `12` (`./scripts/run_all.sh`)
  - Flags: `-g2012 -Wall` (plus `-pRECURSIVE_MOD_LIMIT=20` for `4.4.3.Pop_Count.sv`)

## Lint Waivers & Intentional Differences from P1

1. **`-Wno-DECLFILENAME`:** Kept because files carry lab section prefixes (e.g. `4.1.1.Ripple_Carry_Adder.v` defines `module rca_addsub`).
2. **`-Wno-UNOPTFLAT`:** False-positive combinational loop warning on unpacked 2D `P`/`G` arrays in prefix adders (`bka_addsub`, `ksa_addsub`) and recursive `popcount_lut_csa`.
3. **`-Wno-TIMESCALEMOD` (sim only):** Used during simulation because RTL modules omit `` `timescale `` while testbenches define `` `timescale 1ns/1ps ``.
4. **Mixed `.v` / `.sv` & Active-High `rst`:** Sections `4.1`–`4.3` use Verilog-2001 (`.v`) / SystemVerilog (`.sv`) and active-high asynchronous `rst` (whereas `digital-p1-rtl-cpu9` standardizes on `.sv` and active-low `rst_n`).
