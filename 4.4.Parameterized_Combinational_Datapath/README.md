# 4.4 Parameterized Combinational Datapath

## Spec
Parameterized SystemVerilog combinational datapath units:

- **4.4.1 `leading_count`**: Linear priority-encoder Leading-Zero (`mode=0`) / Leading-One (`mode=1`) Counter.
- **4.4.2 `leading_count_tree`**: Parameterized `FANIN`-ary tree Leading-Zero / Leading-One Counter (supports arbitrary `WIDTH`, including non-multiples of `FANIN`).
- **4.4.3 `popcount_lut_csa`**: Parameterized `LUT_BITS` lookup + recursive 3:2 CSA reduction tree + Brent-Kung final adder.

## Sources & AI Note
See [Sources & AI Assistance](../README.md#sources--ai-assistance) in the main README.

## Architecture Diagram
![Recursive Leading-Count Tree W=16 FANIN=4](../docs/diagrams/lzc_tree_w16.svg)

## Run & Logs
```bash
make regress   # Logs: results/4.4.*.log
```

## Assumptions & Limitations
- Purely combinational (zero-cycle latency).
- Under Icarus Verilog, `popcount_lut_csa` requires `-pRECURSIVE_MOD_LIMIT=20` for `WIDTH=1024`.
