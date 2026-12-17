# Toolchain & Conventions

## Verified Environment

- **OS:** Ubuntu on WSL2 (Windows host)
- **Primary Simulator & Linter:** Verilator `5.020` (`make lint`, `make regress`)
  - Simulation flags: `--binary --timing --assert -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNOPTFLAT`
  - Note: `--assert` ensures SystemVerilog immediate `assert` statements are never silently ignored (in addition, all testbenches use explicit `if (...) $fatal(1, ...)` checks).
  - Lint flags: `--lint-only -Wall -Wno-DECLFILENAME -Wno-UNOPTFLAT`
- **Secondary Simulator:** Icarus Verilog `12` (`bash scripts/run_all.sh`)
  - Flags: `-g2012 -Wall` (plus `-pRECURSIVE_MOD_LIMIT=20` for `4.4.3.Pop_Count.sv`)
  - Runtime: about 7 minutes (the exhaustive `W=10` prefix-adder sweeps dominate); `make regress` takes about 2 minutes.
- **FPGA Synthesis & Timing (Windows host):** Intel Quartus Prime `18.1.0 Build 625 09/12/2018 SJ Lite Edition` (`C:\intelFPGA_lite\18.1\quartus\bin64\quartus_sh.exe`)
  - Target device: Cyclone V `5CSXFC6D6F31C6` (DE10-Standard)
  - Synthesis batch (`syn/quartus/work/`): `quartus_sh -t ..\run_map.tcl` (`VERILOG_INPUT_VERSION SYSTEMVERILOG_2005`)
  - Adder `Fmax` (`syn/quartus/work/`): `quartus_sh -t ..\run_fmax.tcl` (`execute_flow -compile` with `wrap_adder.sv` and `wrap.sdc`)
- **Diagrams:** Python 3 (standard library only), `docs/diagrams_src/` regenerates all SVGs and checks that no line touches a block or label.

## Lint Waivers & Intentional Differences from P1

1. **`-Wno-DECLFILENAME`:** Kept because files carry lab section prefixes (e.g. `4.1.1.Ripple_Carry_Adder.v` defines `module rca_addsub`).
2. **`-Wno-UNOPTFLAT`:** False-positive combinational loop warning on unpacked 2D `P`/`G` arrays in prefix adders (`bka_addsub`, `ksa_addsub`) and recursive `popcount_lut_csa`.
3. **`-Wno-TIMESCALEMOD` (sim only):** Used during simulation because RTL modules omit `` `timescale `` while testbenches define `` `timescale 1ns/1ps ``.
4. **Mixed `.v` / `.sv` & Active-High `rst`:** Sections `4.1`–`4.3` use Verilog-2001 (`.v`) / SystemVerilog (`.sv`) and active-high asynchronous `rst` (whereas `digital-p1-rtl-cpu9` standardizes on `.sv` and active-low `rst_n`).
