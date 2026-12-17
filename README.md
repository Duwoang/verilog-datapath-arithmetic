# Verilog Datapath & Arithmetic Labs

Parameterized RTL designs and testbenches in Verilog-2001 and SystemVerilog for core arithmetic and combinational datapath blocks. Every module folder contains one RTL and one testbench file.

Author: **DungHoang**, Electronics & Telecommunications student at HCMUT. I built this repository as self-study for digital IC front-end (RTL) design: implementing each classic arithmetic architecture myself, then checking it against an independent model and a real synthesis tool rather than stopping at "the waveform looks right".

## Highlights

- **18 blocks:** 5 adders (RCA, CLA, Brent-Kung, Kogge-Stone, 3-operand CSA), 6 multipliers (shift-add, Booth radix-2/4, array, radix-4 Dadda, Vedic), 4 dividers (restoring, non-restoring, SRT radix-2/4), leading-zero/one counters and a popcount.
- **Verification:** 18 / 18 testbenches pass on Verilator 5.020 and Icarus Verilog 12, with exhaustive sweeps at small widths; 5 / 5 injected-bug mutants are caught; Verilator `-Wall` lint is clean.
- **Synthesis:** 18 / 18 modules pass Quartus 18.1 Analysis & Synthesis on Cyclone V with 0 latches.
- **Adder timing on FPGA (`W=32`):** the best structural prefix adder reaches `153.73 MHz`; a plain `+` on the Cyclone V carry chain reaches `267.02 MHz` with `3.6x` fewer ALMs ([details](results/quartus_map_summary.md)).

- Per-module verification status: [STATUS.md](STATUS.md)
- Debug & regression bug log: [notes/bugs.md](notes/bugs.md)
- Simulator versions & waivers: [TOOLCHAIN.md](TOOLCHAIN.md)
- Group docs: [4.1 Adders](4.1.Adder_Subtractor/README.md) · [4.2 Multipliers](4.2.Multiplier/README.md) · [4.3 Dividers](4.3.Divider/README.md) · [4.4 Combinational](4.4.Parameterized_Combinational_Datapath/README.md)

---

## Verification Approach

- Each testbench compares the DUT against a reference model computed from plain integer / wide signed arithmetic (not by re-implementing the RTL algorithm), plus directed corner cases.
- Exhaustive sweeps at small widths (e.g. all `2^16 x 8` adder cases at `W=8`, and `W=10` for the prefix adders to cover non-power-of-2 trees); directed/random cases at the default `W=32`.
- Every testbench ends with `$fatal(1, ...)` on any mismatch; `make regress` requires exit code 0 and `ALL TESTS PASSED`.
- `scripts/mutation_check.sh` injects known bugs into the RTL and confirms the testbenches fail.

## Specifications & Assumptions

- **Reset convention:** Sequential modules (`4.2.1`–`4.2.3`, `4.3.1`–`4.3.4`) use **active-high asynchronous reset (`rst`)**.
- **Handshake (`start` / `done`):** Pulsing `start` high for 1 clock cycle latches inputs at the `posedge clk` where `start == 1` and begins computation. `done` remains `1` until the next `start` pulse; asserting `start` mid-operation restarts the unit immediately.
- **Latency (clock cycles from the `start` capture edge through the `posedge clk` where `done` becomes `1`, inclusive of the `start` edge):**

| Architecture | Formula | `W=8` | `W=32` | Notes |
| :--- | :--- | :---: | :---: | :--- |
| `shift_add_multiplier`, `restoring_divider`, `non_restoring_divider`, `srt_radix2_divider` | `WIDTH + 1` | 9 | 33 | 1 capture cycle + `WIDTH` compute cycles |
| `booth_radix2` | `WIDTH + 2` | 10 | 34 | Extra sign/zero bit in `Q_reg[WIDTH:0]` avoids misreading unsigned `MSB=1` (e.g. `128`) as negative |
| `booth_radix4`, `srt_radix4_divider` | `WIDTH / 2 + 2` | 6 | 18 | 1 capture cycle + `WIDTH/2 + 1` radix-4 cycles |

- **Signed / Unsigned rules:**
  - `overflow` is valid only when both operands are signed (`a_signed & b_signed`, or all 3 signed in `csa_addsub`).
  - `cout` is the unsigned carry-out (sum does not fit in `WIDTH` bits). In `csa_addsub` it is defined for `A+B+C` only and covers sums up to `3*(2^WIDTH-1)`, i.e. `cout = |result[WIDTH+1:WIDTH]`.
  - `borrow` is valid only for unsigned subtraction.
  - Dividers perform truncating division toward zero: remainder takes the sign of dividend `a`; `b == 0` asserts `div_by_zero = 1` with `quotient = remainder = 0`; `-2^(W-1) / -1` wraps in two's complement (e.g. `-128 / -1 -> 0x80` at `W=8`).
- **Parameter constraints:** `vedic_multiplier` requires `WIDTH` to be a power of 2 (`>= 2`); `booth_radix4` and `srt_radix4_divider` require even `WIDTH`; `srt_radix2_divider` and `srt_radix4_divider` use a 6-bit `lzc` (`WIDTH <= 63`).
- **Limitations:** Functional simulation (Verilator/Icarus) + Quartus 18.1 Lite Analysis & Synthesis on Cyclone V (`5CSXFC6D6F31C6`). `Fmax` measured for the 4 adders and a behavioral `+` reference only (`W=32`, register-to-register, FPGA-specific). No board test, no timing sign-off.
- **Quartus synthesis & adder `Fmax`:** [results/quartus_map_summary.md](results/quartus_map_summary.md) (flow: [syn/quartus/README.md](syn/quartus/README.md))

---

## What I Learned

1. **A reference model that copies the RTL cannot find spec bugs.** The CSA `cout` only checked bit `W` of a 3-operand sum, which can reach `3*(2^W-1)`. The original testbench computed its expected value with the same formula and passed; rewriting the reference with plain integer arithmetic exposed 2.7 million failing inputs at `W=8`.
2. **"All tests pass" means little until a test is shown to fail.** Mutation checks revealed testbenches that never called `$fatal` and Verilator silently skipping `assert` without `--assert` ([bug log](notes/bugs.md)).
3. **The best architecture depends on the target.** On Cyclone V the structural adders rank by LUT depth (`14 → 7 → 5`) as theory predicts, but the carry chain behind a plain `+` beats all of them; prefix trees pay off in ASIC, not here.
4. **Tool support for SystemVerilog differs.** `for (genvar g ...)` passed Verilator and Icarus but failed Quartus 18.1, so portability has to be checked, not assumed.

## Sources & AI Assistance

- **Sources:** Self-study of standard computer-arithmetic architectures (textbooks and online resources).
- **AI assistance:** AI tools (Claude) were used to review and debug the RTL and testbenches, to write the diagram-generation scripts, and to polish the documentation. In v1.1 AI also proposed some fixes (independent testbench reference models, the `+` reference in the Quartus wrapper). The design choices and the original Verilog/SystemVerilog code are the author's; every AI-suggested change was reviewed by the author and kept only after passing regression, lint and mutation checks.

---

## Architecture Diagrams

- **8-bit Prefix Trees (Brent-Kung vs Kogge-Stone):** [bka_vs_ksa_w8.svg](docs/diagrams/bka_vs_ksa_w8.svg)
- **Booth Radix-2 Datapath:** [booth_r2_datapath.svg](docs/diagrams/booth_r2_datapath.svg)
- **SRT Radix-4 Digit Selection & Normalization:** [srt_r4_digit_selection.svg](docs/diagrams/srt_r4_digit_selection.svg)
- **Leading-Count Tree (`W=16, FANIN=4` & `W=10, FANIN=4` clamp case):** [lzc_tree_w16.svg](docs/diagrams/lzc_tree_w16.svg)
- **Sequential `start -> done` Waveforms (`W=8`, traced from Verilator):** [seq_waveforms.svg](docs/diagrams/seq_waveforms.svg)

---

## Quick Start

```bash
# Verilator (recommended)
make lint
make regress
bash scripts/mutation_check.sh

# Icarus Verilog (writes logs separately to results/iverilog/)
bash scripts/run_all.sh
```
