# 4.2 Multiplier Architectures

## Spec
Parameterized `WIDTH`-bit multipliers supporting unsigned, signed, and mixed signed/unsigned operands (`a_signed`, `b_signed`) producing exact `2*WIDTH`-bit products.

- **4.2.1 `shift_add_multiplier`**: Sequential shift-and-add (`WIDTH + 1` cycles).
- **4.2.2 `booth_radix2`**: Sequential Booth Radix-2 with extended `Q_reg[WIDTH:0]` (`WIDTH + 2` cycles).
- **4.2.3 `booth_radix4`**: Sequential Booth Radix-4 (`WIDTH / 2 + 2` cycles).
- **4.2.4 `array_multiplier`**: Combinational partial-product array (behavioral `+` accumulation).
- **4.2.5 `radix4_dadda_multiplier`**: Combinational Radix-4 Booth encoding + linear CSA reduction + behavioral CPA (`+`).
- **4.2.6 `vedic_multiplier`**: Combinational recursive Urdhva Tiryagbhyam (`vedic_multiplier_core`).

## Sources & AI Note
See [Sources & AI Assistance](../README.md#sources--ai-assistance) in the main README.

## Architecture & Timing Diagrams
![Sequential Booth Radix-2 Datapath](../docs/diagrams/booth_r2_datapath.svg)
![Sequential Multiplier & Divider Waveforms](../docs/diagrams/seq_waveforms.svg)

## Run & Logs
```bash
make regress   # Logs: results/4.2.*.log
```

## Assumptions & Limitations
- Active-high async `rst`; asserting `start` restarts mid-operation.
- `booth_radix4` requires even `WIDTH`; `vedic_multiplier` requires power-of-2 `WIDTH >= 2`.
- `array_multiplier` and `radix4_dadda_multiplier` use behavioral `+` in accumulation/final CPA.
