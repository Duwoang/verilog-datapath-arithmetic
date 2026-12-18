# ASIC Synthesis & Static Timing (`sky130_fd_sc_hd`)

Pre-layout standard-cell synthesis (Yosys `0.33`) and static timing analysis (OpenSTA `2.3.1`) targeting SkyWater 130 nm HD (`sky130_fd_sc_hd`), **TT / 25 °C / 1.8 V**, with **no wire parasitics** (zero-wireload / ideal clock).

## Standard-Cell Library (Not Committed)

- **Library:** `sky130_fd_sc_hd__tt_025C_1v80.lib`
- **Source URL:** <https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib>
- **Download Date:** `2026-12-17`
- **SHA-256:** `ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9`
- **License:** Apache-2.0 (SkyWater Open Source PDK)

Download outside the repository (e.g., `~/pdk/`):

```bash
mkdir -p ~/pdk && cd ~/pdk
curl -L -o sky130_fd_sc_hd__tt_025C_1v80.lib \
  https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
sha256sum sky130_fd_sc_hd__tt_025C_1v80.lib
head -1 sky130_fd_sc_hd__tt_025C_1v80.lib   # library ("sky130_fd_sc_hd__tt_025C_1v80") {
```

## Flow Scripts

- `run_yosys.sh` — Synthesizes `wrap_adder` (`WIDTH=32`) for `rca`, `cla`, `bka`, `ksa`, `plus` (`+`), `ksa_pipe_c2` (`CUT=2`), and `ksa_pipe_c3` (`CUT=3`), checks for unmapped `$_` cells, runs `check -assert`, and reports area and flop counts (`104` flops for combinational adders, `204` flops for `ksa_addsub_pipe` because bit-0 propagate `p_q[0]` merges with `p0_q[0]`).
- `sta_adder.tcl` — Runs OpenSTA (`PERIOD=3` ns clock on `clk`, `0` input/output delay on non-clock ports) and reports worst setup path, worst slack, and TNS.

### Why Two Delay Targets (`5000` ps vs. `1000` ps)

- At `DTGT=5000` (5 ns, default Yosys `abc -D 5000 -liberty ...` using `&nf` without a sizing pass), ABC minimizes area (`ksa` = `3,475.83 µm²`, `+` = `3,301.92 µm²`) and discards speed-critical structure (`+` maps to a ripple chain at `14.120 ns`). Moreover, in Yosys `0.33`, default `&nf -D 1000` without `-constr` or `-script` produces the same area-minimal netlist because `buffer; upsize; dnsize` do not run.
- For `DTGT <= 2000` (run at `DTGT=1000` into `results/asic/d1000/`), `run_yosys.sh` passes an explicit delay-driven ABC script (`strash; dch -f; map -D 1000; buffer; upsize -D 1000; dnsize -D 1000; stime -p`) so each architecture is sized for minimum delay.

## Known Tool Notes & Warnings

1. **`Warning: Found unsupported expression ... in pin attribute of cell 'sky130_fd_sc_hd__sdfbbn_1' ...`:** Benign Liberty parse warnings from scan/enabled flip-flops (`sdf*`, `edf*`, `sedf*`) when Yosys reads `sky130_fd_sc_hd__tt_025C_1v80.lib`; none of these cells are used in the mapped netlist (`dfxtp` only).
2. **`read_liberty -lib` requirement:** Omitting `read_liberty -lib` before `synth` causes `check -assert` to report `37` false `"used but has no driver"` errors on `result` outputs because Yosys lacks Sky130 pin directions.

## Running

```bash
# Area-first pass (D=5000 ps -> results/asic/)
bash syn/asic/run_yosys.sh ~/pdk/sky130_fd_sc_hd__tt_025C_1v80.lib 5000 results/asic

# Delay-driven pass (D=1000 ps -> results/asic/d1000/)
bash syn/asic/run_yosys.sh ~/pdk/sky130_fd_sc_hd__tt_025C_1v80.lib 1000 results/asic/d1000

# OpenSTA at PERIOD=3 ns
for n in rca cla bka ksa plus ksa_pipe_c2 ksa_pipe_c3; do
  LIB=~/pdk/sky130_fd_sc_hd__tt_025C_1v80.lib NET=results/asic/d1000/net_$n.v PERIOD=3 \
    sta -exit syn/asic/sta_adder.tcl | tee results/asic/d1000/sta_$n.log
done
```
