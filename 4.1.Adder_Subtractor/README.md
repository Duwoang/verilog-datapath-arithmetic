# 4.1 Adder & Subtractor Architectures

## Spec
Parameterized `WIDTH`-bit adders/subtractors supporting all 4 signed/unsigned operand combinations (`a_signed`, `b_signed`, and `c_signed` in CSA) with extended `WIDTH+2`-bit (or `WIDTH+3`-bit for CSA) exact mathematical output and `cout`, `borrow`, `overflow` flags.

- **4.1.1 `rca_addsub`**: Structural `full_adder` ripple-carry chain.
- **4.1.2 `cla_addsub`**: Parameterized carry-lookahead logic.
- **4.1.3 `bka_addsub`**: Brent-Kung parallel prefix tree driving `result[WIDTH+1:0]`.
- **4.1.4 `ksa_addsub`**: Kogge-Stone parallel prefix tree driving `result[WIDTH+1:0]`.
- **4.1.5 `csa_addsub`**: 3-operand Carry-Save stage + correction + behavioral final CPA (`+`).

## Sources & AI Note
See [Sources & AI Assistance](../README.md#sources--ai-assistance) in the main README.

## Architecture Diagram
![8-bit Brent-Kung vs Kogge-Stone Prefix Graph](../docs/diagrams/bka_vs_ksa_w8.svg)

## Run & Logs
```bash
make regress   # Logs: results/4.1.*.log
```

## Assumptions & Limitations
- `bka_addsub` and `ksa_addsub` support arbitrary `WIDTH >= 2` (`$clog2(WIDTH)` stages).
- `csa_addsub` uses behavioral `+` for the final CPA stage.
