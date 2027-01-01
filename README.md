# Verilog Arithmetic Datapath Blocks

[![ci](https://github.com/Duwoang/verilog-datapath-arithmetic/actions/workflows/ci.yml/badge.svg)](https://github.com/Duwoang/verilog-datapath-arithmetic/actions/workflows/ci.yml)

Parameterized Verilog / SystemVerilog RTL for 19 classic arithmetic blocks (adders, multipliers, dividers, leading-count / popcount), each with a self-checking testbench. The focus is on showing that every block is correct, and on comparing architectures with real tools: Quartus on a Cyclone V FPGA and a pre-layout Yosys + OpenSTA flow on the open `sky130` standard-cell library.

Author: **DungHoang**, Electronics & Telecommunications student at HCMUT. Self-study project for digital IC front-end (RTL) design; not a course assignment. Companion projects: [digital-p1-rtl-cpu9](https://github.com/Duwoang/digital-p1-rtl-cpu9) (9-bit CPU), [digital-p2-uart-fifo-ip](https://github.com/Duwoang/digital-p2-uart-fifo-ip) (UART IP, verification), [digital-p3-apb3-timer-pwm](https://github.com/Duwoang/digital-p3-apb3-timer-pwm) (bus peripheral, timing constraints and STA), [digital-p4-async-fifo-cdc](https://github.com/Duwoang/digital-p4-async-fifo-cdc) (async FIFO, CDC).

## At a Glance

| | |
| :--- | :--- |
| **Blocks** | 6 adders (RCA, CLA, Brent-Kung, Kogge-Stone, 3-operand CSA, 2-stage pipelined Kogge-Stone), 6 multipliers (shift-add, Booth radix-2/4, array, radix-4 Booth + Dadda tree, Vedic), 4 dividers (restoring, non-restoring, SRT radix-2/4), leading-zero/one count (linear and tree), popcount |
| **Verification** | 19 / 19 testbenches pass on Verilator 5.020 and Icarus Verilog 13; exhaustive sweeps at `W=8` (and `W=10` for the prefix adders); 7 / 7 injected-bug mutants caught; Verilator `-Wall` lint clean |
| **FPGA** (Quartus 18.1, Cyclone V) | 19 / 19 synthesize with 0 latches; `Fmax` measured for the adders, the pipelined adder and the Dadda multiplier |
| **ASIC** (Yosys + OpenSTA, `sky130` HD, pre-layout) | area and setup timing for the adders, the pipelined adder and the multiplier, before vs after the Dadda rewrite |

Status per block: [STATUS.md](STATUS.md) · bug log: [notes/bugs.md](notes/bugs.md) · tool versions: [TOOLCHAIN.md](TOOLCHAIN.md)

## Key Results (`WIDTH = 32`)

| Comparison | FPGA (Cyclone V, `Fmax`) | ASIC (`sky130` pre-layout, critical path) |
| :--- | :--- | :--- |
| Ripple-carry vs Kogge-Stone | 125.1 vs 153.7 MHz | 7.45 vs 3.50 ns |
| Plain `+` (tool-built adder) | 267.0 MHz: uses the FPGA carry chain, fastest | 3.46 ns: about the same as Kogge-Stone |
| Kogge-Stone, 2-stage pipeline | 224.7 MHz (+46%) | 2.35 ns, meets a 3 ns clock |
| Multiplier: linear CSA chain → Dadda tree | 65.5 → 88.6 MHz, 23% fewer ALMs | 7.93 → 5.34 ns |

ASIC times are register-to-register and include the wrapper flip-flops' clock-to-Q and setup time. Full tables and conditions: [FPGA](results/quartus_map_summary.md) · [ASIC](results/asic_summary.md) · [coverage](results/coverage_summary.md).

![Brent-Kung and Kogge-Stone prefix trees, W = 8](docs/diagrams/bka_vs_ksa_w8.svg)

![Dadda reduction tree, W = 8](docs/diagrams/dadda_tree_w8.svg)

## Verification Approach

- Each testbench compares the DUT with a reference computed by plain integer arithmetic, never by re-implementing the RTL algorithm, plus directed corner cases (max/min values, zero, divide by zero).
- Exhaustive sweeps at small widths (for example all `2^16 × 8` adder cases at `W=8`); directed and random cases at `W=32`.
- Any mismatch ends the run with `$fatal(1, ...)`; `make regress` counts a block as PASS only with exit code 0 and `ALL TESTS PASSED`.
- `scripts/mutation_check.sh` injects known bugs (at least one per group) and checks that the testbench fails.
- Verilator line + toggle coverage for 4 representative blocks, with every uncovered point explained.

## Specifications & Assumptions

- **Reset:** sequential blocks (`4.1.6`, `4.2.1`–`4.2.3`, `4.3.1`–`4.3.4`) use an active-high asynchronous reset `rst`; in `4.1.6` only `valid_out` is reset.
- **Handshake (`start` / `done`):** a 1-cycle `start` pulse latches the inputs; `done` stays `1` until the next `start`; `start` during an operation restarts it.
- **Pipelined adder (`4.1.6`):** one operation per cycle, latency 2 cycles, `valid_in` / `valid_out`, no backpressure (a fixed-latency pipeline never stalls).
- **Latency of the `start` / `done` blocks** (cycles from the clock edge that samples `start` to the edge that samples `done = 1`):

| Blocks | Formula | `W=8` | `W=32` |
| :--- | :--- | :---: | :---: |
| `shift_add_multiplier`, `restoring_divider`, `non_restoring_divider`, `srt_radix2_divider` | `WIDTH + 1` | 9 | 33 |
| `booth_radix2` (extra bit so unsigned `MSB=1` inputs are not read as negative) | `WIDTH + 2` | 10 | 34 |
| `booth_radix4`, `srt_radix4_divider` | `WIDTH / 2 + 2` | 6 | 18 |

- **Signed / unsigned flags:** `overflow` is valid only when both operands are signed; `cout` is the unsigned carry-out (for the 3-operand CSA, `cout = |result[WIDTH+1:WIDTH]` because the sum can reach `3·(2^WIDTH − 1)`); `borrow` is valid only for unsigned subtraction.
- **Dividers:** truncate toward zero, remainder has the sign of the dividend, `b == 0` sets `div_by_zero` and returns 0, `-2^(W-1) / -1` wraps in two's complement.
- **Parameter limits:** `vedic_multiplier` needs `WIDTH` a power of 2; `booth_radix4` and `srt_radix4_divider` need an even `WIDTH`; `radix4_dadda_multiplier` supports `WIDTH` 8 and 32 only (its tree is generated by `scripts/gen_dadda.py`); the SRT dividers support `WIDTH <= 63`.

## Limitations

- Simulation, FPGA synthesis and pre-layout ASIC synthesis + STA only: no place-and-route, no board test, no sign-off.
- ASIC numbers use one corner (`sky130` HD, TT 25 °C 1.8 V) with no wire parasitics, so they are optimistic.
- `Fmax` / ASIC timing were measured only for the adders, the pipelined adder and the Dadda multiplier; coverage only for 4 blocks.
- The Dadda multiplier still forms negative Booth partial products with full-width negation and full sign extension; the cheaper one's-complement + correction-bit scheme is not implemented.
- `srt_radix4_divider` selects each digit with full-width comparisons and keeps a non-redundant remainder; the fast form (a small table on a few leading bits plus a carry-save remainder) is not implemented, so no speed advantage over the other dividers is claimed.

## What I Learned

1. **A reference model that copies the RTL cannot find spec bugs.** The CSA `cout` checked only bit `W`, but a 3-operand sum needs `W+2` bits. The old testbench used the same formula and passed; an integer reference found 2.7 million failing inputs at `W=8`.
2. **A passing test means little until it is shown to fail.** Mutation checks found testbenches that never called `$fatal`, and Verilator skipping `assert` without `--assert`.
3. **The best adder depends on the target.** On the FPGA a plain `+` wins because it uses the dedicated carry chain; on `sky130` the structural ripple-carry adder is about 2× slower than Kogge-Stone, and Yosys itself turns `+` into a prefix tree.
4. **Names must match structure.** v1.1 called a 16-level linear carry-save chain "Dadda". Replacing it with a real 6-stage Dadda tree in v1.2 raised FPGA `Fmax` by 35% and cut ASIC delay by 33% ([bug log](notes/bugs.md)).
5. **Check tool behavior, not just results.** `for (genvar g ...)` passed Verilator and Icarus but failed Quartus 18.1; an area-oriented Yosys run quietly turned the adders into ripple chains, which only the STA critical-path report revealed.

## Sources & AI Assistance

- **Sources:** standard computer-arithmetic textbooks and online references.
- **AI assistance:** AI tools (Claude) were used to review and debug the RTL and testbenches, to write the diagram scripts and to polish the documentation. In v1.1 AI proposed some fixes (independent testbench references, the `+` reference in the Quartus wrapper). In v1.2 AI reviewed the multiplier structure and proposed the ASIC / coverage scripts, the `gen_dadda.py` generator and the pipelined-adder plan. The design choices and the original RTL are the author's; every AI-suggested change was reviewed and kept only after regression, lint and mutation checks.

## More Diagrams

- [Booth radix-2 datapath](docs/diagrams/booth_r2_datapath.svg)
- [SRT radix-4 digit selection](docs/diagrams/srt_r4_digit_selection.svg)
- [Leading-count tree](docs/diagrams/lzc_tree_w16.svg)
- [Sequential `start` → `done` waveforms](docs/diagrams/seq_waveforms.svg)

Group notes: [4.1 Adders](4.1.Adder_Subtractor/README.md) · [4.2 Multipliers](4.2.Multiplier/README.md) · [4.3 Dividers](4.3.Divider/README.md) · [4.4 Combinational](4.4.Parameterized_Combinational_Datapath/README.md)

## Quick Start

```bash
make lint                          # Verilator -Wall lint
make regress                       # all 19 testbenches (Verilator), logs in results/
bash scripts/mutation_check.sh     # injected-bug check
bash scripts/run_all.sh            # same testbenches on Icarus, logs in results/iverilog/
```

FPGA and ASIC flows: [syn/quartus/README.md](syn/quartus/README.md) · [syn/asic/README.md](syn/asic/README.md)
