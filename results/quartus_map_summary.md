Quartus 18.1 Lite (`18.1.0 Build 625 09/12/2018 SJ Lite Edition`), device `5CSXFC6D6F31C6` (Cyclone V), run date `2026-12-17`, **post-synthesis estimate**.

> Updated for `v1.2` (`2026-12-17`): added `4.1.6 ksa_addsub_pipe` (`CUT=2` and `CUT=3`) and replaced `4.2.5 radix4_dadda_multiplier` with the generated 6-stage Dadda tree (`v1.2`), comparing directly against `v1.1` (`wrap_dadda_v11`).

## 1. Analysis & Synthesis Resource Estimate (`19` Modules)

> ALM counts are taken from `<proj>.map.rpt` (`Estimate of Logic utilization (ALMs needed)`), because Cyclone V `<proj>.map.summary` reports `Logic utilization (in ALMs) : N/A` prior to Fitter. All passing modules were checked for pin count consistency, `0` inferred latches, and `0` Critical Warnings. Raw `*.map.summary`, `*.fit.summary`, and `*.sta.summary` files for the map and `Fmax` runs are archived in [results/quartus/](quartus/).

| Module | WIDTH | Map | ALMs (est.) | Registers | DSP | Latches | Notes |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `rca_addsub` | 32 | **PASS** | 59 | 0 | 0 | 0 | `104` pins (`67` in, `37` out); `99` ALUTs |
| `cla_addsub` | 32 | **PASS** | 152 | 0 | 0 | 0 | `104` pins (`67` in, `37` out); `269` ALUTs |
| `bka_addsub` | 32 | **PASS** | 89 | 0 | 0 | 0 | `104` pins (`67` in, `37` out); `140` ALUTs |
| `ksa_addsub` | 32 | **PASS** | 119 | 0 | 0 | 0 | `104` pins (`67` in, `37` out); `213` ALUTs |
| `csa_addsub` | 32 | **PASS** | 117 | 0 | 0 | 0 | `140` pins (`102` in, `38` out); `207` ALUTs (v1.1 `cout = \|result[W+1:W]`) |
| `ksa_addsub_pipe` | 32 | **PASS** | 127 | 101 | 0 | 0 | `108` pins (`70` in, `38` out); `221` ALUTs (2-stage pipeline, default `CUT=2` in v1.2) |
| `shift_add_multiplier` | 32 | **PASS** | 169 | 258 | 0 | 0 | `134` pins (`69` in, `65` out); `0` DSP |
| `booth_radix2` | 32 | **PASS** | 143 | 199 | 0 | 0 | `134` pins (`69` in, `65` out); `0` DSP |
| `booth_radix4` | 32 | **PASS** | 211 | 172 | 0 | 0 | `134` pins (`69` in, `65` out); `0` DSP (`count` narrowed `32 -> 5` bits on `2026-12-20`, was `229` ALMs / `199` regs) |
| `array_multiplier` | 32 | **PASS** | 592 | 0 | 0 | 0 | `130` pins (`66` in, `64` out); pure LUT/adder array (`0` DSP) |
| `radix4_dadda_multiplier` | 32 | **PASS** | 1210 | 0 | 0 | 0 | `130` pins; `0` DSP; `1,804` ALUTs (v1.2 6-stage Dadda tree vs `1,550` ALMs in v1.1); `3` benign `Warning (10199)` |
| `vedic_multiplier` | 32 | **PASS** | 1116 | 0 | 0 | 0 | `130` pins; recursive `vedic_multiplier_core` elaborated cleanly; `0` DSP |
| `restoring_divider` | 32 | **PASS** | 129 | 196 | 0 | 0 | `135` pins (`69` in, `66` out) |
| `non_restoring_divider` | 32 | **PASS** | 130 | 197 | 0 | 0 | `135` pins (`69` in, `66` out) |
| `srt_radix2_divider` | 32 | **PASS** | 727 | 267 | 0 | 0 | `135` pins (`69` in, `66` out) |
| `srt_radix4_divider` | 32 | **PASS** | 839 | 240 | 0 | 0 | `135` pins (`69` in, `66` out) (`count` narrowed `32 -> 5` bits on `2026-12-20`, was `858` ALMs / `267` regs) |
| `leading_count` | 32 | **PASS** | 56 | 0 | 0 | 0 | `39` pins (`33` in, `6` out) |
| `leading_count_tree` | 32 | **PASS** | 25 | 0 | 0 | 0 | `39` pins (`33` in, `6` out); `41` ALUTs (vs `83` for the linear version). v1.0 failed with `Error (10170)` on `for (genvar g ...)`; v1.1 declares `genvar gi;` before the loop |
| `popcount_lut_csa` | 64 | **PASS** | 64 | 0 | 0 | 0 | `71` pins (`64` in, `7` out); `102` ALUTs |
| `popcount_lut_csa` (case 2) | 1024 | **PASS** | 1061 | 0 | 0 | 0 | `1,035` pins (`1024` in, `11` out — exceeds 499 user I/O on `5CSXFC6D6F31C6` if fitted; map only) |

- **Summary:** `19 / 19` modules PASS Analysis & Synthesis at the unified comparison width (`20 / 20` runs including `popcount_lut_csa` `W=1024`), `0` inferred latches, `0` Critical Warnings, `0` DSP blocks used across all multipliers (no `*` operator in the RTL, so this is a pure logic comparison).
- Every run reports `1` `Warning (18236)` (`NUM_PARALLEL_PROCESSORS` not set; a tool setting, not a design issue).
- The `3` `Warning (10199)` in `radix4_dadda_multiplier` come from the `r = 0` row, where `booth_sel = {b[1:0], 1'b0}` has a constant-0 LSB, so the case items `001`, `011`, `101` can never match there.

## 2. Adder `Fmax` & Post-Fit ALMs (`WIDTH=32`, Registered Wrapper `wrap_adder`)

Measured via full Quartus compile (`execute_flow -compile`) with `wrap_adder.sv` (input and output registers on all DUT ports, `104` registers, `105 / 499` pins) and `wrap.sdc` (`100 MHz` `clk` constraint). `Fmax` values are from `<proj>.sta.rpt` (**Slow 1100mV 85C Model Fmax Summary**) and ALM counts are from `<proj>.fit.summary` (**post-fit**).

| Adder | Fmax (Slow 85C) | Setup slack @ 100 MHz | ALMs (post-fit) | Max LUT depth | Carry-chain cells |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `rca_addsub` | `125.13 MHz` | `2.008 ns` | `60` | `14` | `0` |
| `cla_addsub` | `138.24 MHz` | `2.766 ns` | `162` | `7` | `0` |
| `bka_addsub` | `152.07 MHz` | `3.424 ns` | `88` | `5` | `0` |
| `ksa_addsub` | `153.73 MHz` | `3.495 ns` | `123` | `5` | `0` |
| `ksa_addsub_pipe` (`CUT=2`) | **`224.72 MHz`** | `5.550 ns` | `125` | `3` | `0` |
| `ksa_addsub_pipe` (`CUT=3`) | `184.4 MHz` | `4.577 ns` | `127` | `3` | `0` |
| `+` reference (`wrap_beh`, `ARCH=4`) | **`267.02 MHz`** | `6.255 ns` | **`34`** | `5.2`* | `33` |

Max LUT depth and the cell modes come from `Post-Synthesis Netlist Statistics` in `<proj>.map.rpt`: the structural adders (including `ksa_addsub_pipe`, `204` FFs) use only `normal`-mode cells, while `wrap_beh` places `33` cells in `shared` (arithmetic) mode, i.e. on the dedicated carry chain. *Quartus counts the carry chain differently from LUT levels, so `5.2` is not directly comparable. `ksa_addsub_pipe` (`CUT=2`) achieves `+46.2%` higher `Fmax` than unpipelined `ksa_addsub` (`224.72` vs `153.73 MHz`) and beats `CUT=3` (`184.4 MHz`, avg LUT depth `1.59` vs `1.92`).

> **FPGA vs. ASIC note:** the structural adders are built only from general 6-input LUTs (no carry chain). Their ranking RCA < CLA < BKA ≈ KSA follows LUT depth (`14 → 7 → 5 → 5`), as ASIC theory predicts, but the gaps are small because each LUT absorbs several gate levels and routing dominates. A plain `+` mapped to the Cyclone V carry chain is `1.7x` faster than unpipelined KSA with `3.6x` fewer ALMs: on this FPGA the fabric-matched adder wins. `Fmax` is register-to-register only. Details: [syn/quartus/README.md](../syn/quartus/README.md).

## 3. 32-bit Multiplier `Fmax` & Post-Fit ALMs (`radix4_dadda_multiplier`, `wrap_mult`)

Measured via full Quartus compile (`execute_flow -compile`) with [syn/quartus/wrap_mult.sv](../syn/quartus/wrap_mult.sv) (`130` registers, `131 / 499` pins, `0` DSP blocks):

| Version | Tree Structure | Fmax (Slow 85C) | Setup slack @ 100 MHz | ALMs (post-fit) | Max / Avg LUT depth | Carry-chain cells (`arith`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `v1.1` | 16-stage linear CSA | `65.47 MHz` | `-5.275 ns` | `1,597` | `18.60 / 15.55` | `131` (final CPA) |
| `v1.2` | 6-stage Dadda tree | **`88.56 MHz`** | `-1.292 ns` | **`1,234`** | **`13.20 / 11.34`** | `131` (final CPA) |

Replacing the 16-stage linear CSA cascade with the generated 6-stage Dadda tree raises Cyclone V `Fmax` by **`+35.3%`** (`65.47 -> 88.56 MHz`) while cutting post-fit ALMs by **`22.7%`** (`1,597 -> 1,234`).
