# Diagram Sources

Scripts used to generate `docs/diagrams/*.svg` (Python 3, standard library only):

- `svgkit.py` -> small SVG builder shared by both generators. Before writing a file it checks the layout and aborts if a line enters a block, a line crosses a label, two labels overlap, or a label straddles a block border.
- `gen_prefix.py` -> `bka_vs_ksa_w8.svg`; black-cell positions are computed with the same generate conditions as `4.1.3` / `4.1.4`.
- `gen_dadda_diagram.py` -> `dadda_tree_w8.svg`; runs the exact reduction algorithm from `scripts/gen_dadda.py` (`5 -> 4 -> 3 -> 2`, `27 FA + 3 HA`).
- `gen_diagrams.py` -> `booth_r2_datapath.svg`, `srt_r4_digit_selection.svg`, `lzc_tree_w16.svg`, `seq_waveforms.svg`. The waveform figure runs `make trace` and uses the measured `done` cycles.
- `trace_seq.sv` -> Verilator harness (`W=8`) that prints `start -> done` per cycle for all 7 sequential modules.

Run from the repository root:

```bash
cd docs/diagrams_src
python3 gen_prefix.py
python3 gen_diagrams.py   # needs Verilator for `make trace`
```
