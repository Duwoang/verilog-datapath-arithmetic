# 4.1 Adder & Subtractor Architectures

## Spec
Parameterized `WIDTH`-bit adders/subtractors supporting all 4 signed/unsigned operand combinations (`a_signed`, `b_signed`, and `c_signed` in CSA) with extended `WIDTH+2`-bit (or `WIDTH+3`-bit for CSA) exact mathematical output and `cout`, `borrow`, `overflow` flags.

- **4.1.1 `rca_addsub`**: Structural `full_adder` ripple-carry chain.
- **4.1.2 `cla_addsub`**: Flat (single-level) carry-lookahead: every `C[i]` is a full sum-of-products of `G`/`P` terms. Fast in logic depth but `O(WIDTH^2)` gates with fan-in up to `WIDTH+2`; not the hierarchical 4-bit-block CLA.
- **4.1.3 `bka_addsub`**: Brent-Kung parallel prefix tree driving `result[WIDTH+1:0]`.
- **4.1.4 `ksa_addsub`**: Kogge-Stone parallel prefix tree driving `result[WIDTH+1:0]`.
- **4.1.5 `csa_addsub`**: 3-operand Carry-Save stage + correction + behavioral final CPA (`+`). `cout = |result[WIDTH+1:WIDTH]` because a 3-operand sum can exceed `2^(WIDTH+1)`.
- **4.1.6 `ksa_addsub_pipe`**: 2-stage pipelined Kogge-Stone adder/subtractor (`CUT` prefix stages in stage 1, remainder + carry/sum/flags in stage 2; 1 op/cycle throughput, latency 2 clock edges). Uses `valid_in`/`valid_out` without `ready` because the fixed-latency pipeline never stalls and accepts a new operation every cycle (no backpressure needed); only `valid_out` resets on active-high `rst`.

## Sources & AI Note
See [Sources & AI Assistance](../README.md#sources--ai-assistance) in the main README.

## Architecture Diagram
![8-bit Brent-Kung vs Kogge-Stone Prefix Graph](../docs/diagrams/bka_vs_ksa_w8.svg)

## Run & Logs
```bash
make regress   # Logs: results/4.1.*.log
```

## Assumptions & Limitations
- `bka_addsub` and `ksa_addsub` support arbitrary `WIDTH >= 2` (`$clog2(WIDTH)` stages); verified exhaustively at `W=8` and at the non-power-of-2 width `W=10`.
- `csa_addsub` uses behavioral `+` for the final CPA stage, summing `save_sum`, `save_carry` and the `0..3` subtraction correction in one expression; a synthesizer may build this as more than one adder. Folding the correction into the free `save_carry[0]` slot / CPA carry-in is a possible optimization, not implemented.
