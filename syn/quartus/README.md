# Quartus Prime Synthesis & Timing (`Cyclone V 5CSXFC6D6F31C6`)

Batch Tcl synthesis flow for all 18 arithmetic/datapath modules plus registered timing (`Fmax`) characterization for the 4 adders (and a behavioral `+` reference) at `WIDTH=32`.

## Tooling & Target Device

- **Tool:** Intel Quartus Prime `18.1.0 Build 625 09/12/2018 SJ Lite Edition` (`quartus_sh.exe`)
- **Family / Device:** Cyclone V `5CSXFC6D6F31C6` (DE10-Standard)
- **Verilog Input Mode:** `SYSTEMVERILOG_2005` applied uniformly to `.v` and `.sv` (`VERILOG_FILE` for `.v`, `SYSTEMVERILOG_FILE` for `.sv`)

## Files

- `run_map.tcl` — Step 1: runs Analysis & Synthesis (`execute_module -tool map`) for all 18 modules (`WIDTH=32`, plus `popcount_lut_csa` at `WIDTH=64` and `WIDTH=1024`). Supports optional `DSP_LOGIC_ONLY=1` env var (`DSP_BLOCK_BALANCING "LOGIC ELEMENTS"`).
- `wrap_adder.sv` — Step 2: registered I/O timing wrapper so the critical path lies strictly between registers. `ARCH` `0..3` selects `rca_addsub`, `cla_addsub`, `bka_addsub`, `ksa_addsub`; `ARCH = 4` is a behavioral `+` reference with identical outputs (checked against `rca_addsub` exhaustively at `W=8` in simulation).
- `wrap.sdc` — 100 MHz (`10.000 ns`) clock constraint on `clk` with `derive_clock_uncertainty`.
- `run_fmax.tcl` — Step 2: runs full compilation (`execute_flow -compile`) on `wrap_adder` for the 4 adders and the `+` reference at `WIDTH=32`.
- `work/` — Git-ignored build directory (`.qpf`, `.qsf`, `db/`, `*.rpt`, `*.summary`).

## How to Run (Windows PowerShell)

Run from `syn/quartus/work/` (create it if missing) in native Windows PowerShell (not WSL, to avoid `/mnt/d` vs `D:\` path issues):

```powershell
New-Item -ItemType Directory -Force -Path syn/quartus/work | Out-Null
Set-Location syn/quartus/work

# Step 1: Analysis & Synthesis (18 modules + popcount W=1024)
C:\intelFPGA_lite\18.1\quartus\bin64\quartus_sh.exe -t ..\run_map.tcl

# Step 2: Full compile + STA Fmax for the 4 adders + `+` reference (W=32)
C:\intelFPGA_lite\18.1\quartus\bin64\quartus_sh.exe -t ..\run_fmax.tcl
```

Results are summarized in [../../results/quartus_map_summary.md](../../results/quartus_map_summary.md).

## Interpreting Adder `Fmax` on Cyclone V (FPGA vs. ASIC)

Measured on v1.1 (`W=32`, Slow 1100mV 85C):

| Adder | Fmax | ALMs (post-fit) | Max LUT depth | Carry-chain cells |
| :--- | :---: | :---: | :---: | :---: |
| `rca_addsub` | `125.13 MHz` | `60` | `14` | `0` |
| `cla_addsub` | `138.24 MHz` | `162` | `7` | `0` |
| `bka_addsub` | `152.07 MHz` | `88` | `5` | `0` |
| `ksa_addsub` | `153.73 MHz` | `123` | `5` | `0` |
| `+` reference (`wrap_beh`) | `267.02 MHz` | `34` | `5.2` | `33` |

1. **None of the four structural adders uses the Cyclone V carry chain.** Their post-synthesis netlists contain only `normal`-mode cells. Quartus maps the hand-written XOR / majority / prefix equations to general 6-input LUTs; it infers the dedicated carry chain only from an arithmetic operator such as `+` (`wrap_beh`: `33` cells in `shared` arithmetic mode).
2. **The ranking follows LUT depth, as ASIC theory predicts** (RCA `14` levels → CLA `7` → BKA/KSA `5`), but the `Fmax` gaps are much smaller than the `O(N)` vs `O(log N)` gate-level difference: a 6-input LUT absorbs several gate levels and programmable routing is a large part of every path.
3. **Area:** KSA needs about 2x the ALMs of RCA for `+28.6 MHz`, and only `+1.66 MHz` over BKA; among the structural adders Brent-Kung is the better trade-off here.
4. **The carry chain wins on this FPGA:** `+` reaches `267.02 MHz` with `34` ALMs, `1.7x` faster than KSA with `3.6x` fewer ALMs. Prefix structures matter for ASIC (or very wide adders); on an FPGA the practical choice is the inferred carry chain.

Limitations: `Fmax` is register-to-register only (I/O ports are unconstrained in `wrap.sdc`); one device, one seed, no board measurement.

## `leading_count_tree` and Quartus 18.1

`v1.0` failed Analysis & Synthesis with `Error (10170)` at line 32 (`for (genvar g = 0; ...)`): Quartus 18.1 with `SYSTEMVERILOG_2005` does not accept a `genvar` declared inside the `for (...)` header (Verilator and Icarus do). `v1.1` declares `genvar gi;` before the loop; it now synthesizes to `25` ALMs (`41` ALUTs, vs `83` ALUTs for the linear `leading_count`). Verilator/Icarus regression and the `4.4.2` mutant still pass.
