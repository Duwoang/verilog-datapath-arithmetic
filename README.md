# Verilog Datapath & Arithmetic Labs

Parameterized RTL designs and testbenches in Verilog-2001 and SystemVerilog for core arithmetic and combinational datapath blocks. Every module folder contains one RTL and one testbench file.

- Per-module verification status: [STATUS.md](STATUS.md)
- Debug & regression bug log: [notes/bugs.md](notes/bugs.md)
- Simulator versions & waivers: [TOOLCHAIN.md](TOOLCHAIN.md)
- Group docs: [4.1 Adders](4.1.Adder_Subtractor/README.md) · [4.2 Multipliers](4.2.Multiplier/README.md) · [4.3 Dividers](4.3.Divider/README.md) · [4.4 Combinational](4.4.Parameterized_Combinational_Datapath/README.md)

---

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
  - `borrow` is valid only for unsigned subtraction.
  - Dividers perform truncating division toward zero: remainder takes the sign of dividend `a`; `b == 0` asserts `div_by_zero = 1` with `quotient = remainder = 0`; `-2^(W-1) / -1` wraps in two's complement (e.g. `-128 / -1 -> 0x80` at `W=8`).
- **Parameter constraints:** `vedic_multiplier` requires `WIDTH` to be a power of 2 (`>= 2`); `booth_radix4` and `srt_radix4_divider` require even `WIDTH`; `srt_radix2_divider` and `srt_radix4_divider` use a 6-bit `lzc` (`WIDTH <= 63`).
- **Limitations:** Functional simulation only (no FPGA board timing/area sign-off).

---

## Sources & AI Assistance

- **Sources:** Self-study of standard computer-arithmetic architectures (textbooks and online resources).
- **AI assistance:** AI tools (Claude) were used to review and debug the RTL and testbenches, to draw the architecture diagrams, and to polish the documentation. Design ideas and Verilog/SystemVerilog code are the author's; AI suggestions were cross-checked against the author's own revisions and kept only after passing regression, lint and mutation checks.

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
./scripts/mutation_check.sh

# Icarus Verilog (writes logs separately to results/iverilog/)
chmod +x scripts/run_all.sh
./scripts/run_all.sh
```
