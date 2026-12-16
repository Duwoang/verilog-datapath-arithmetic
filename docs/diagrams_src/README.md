# Diagram Sources

Scripts and simulation harness used to generate `docs/diagrams/*.svg`:

- `gen_prefix.py` -> generates `docs/diagrams/bka_vs_ksa_w8.svg` from the exact BKA/KSA prefix-cell rules.
- `gen_diagrams.py` -> generates `docs/diagrams/booth_r2_datapath.svg`, `docs/diagrams/srt_r4_digit_selection.svg`, `docs/diagrams/lzc_tree_w16.svg`, and `docs/diagrams/seq_waveforms.svg`.
- `trace_seq.sv` -> Verilator harness (`W=8`) used to trace `start -> done` cycle counts across all 7 sequential modules for `seq_waveforms.svg`.

Run from the repository root:

```bash
# Regenerate all SVGs
python3 docs/diagrams_src/gen_prefix.py
python3 docs/diagrams_src/gen_diagrams.py

# Re-run the Verilator waveform cycle trace (or directly via verilator)
make trace
```
