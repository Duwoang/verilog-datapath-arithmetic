# 4.3 Divider Architectures

## Spec
Parameterized `WIDTH`-bit sequential dividers supporting unsigned, signed, and mixed signed/unsigned truncating division toward zero (`quotient`, `remainder`, `div_by_zero`, `done`).

- **4.3.1 `restoring_divider`**: Sequential Restoring division (`WIDTH + 1` cycles).
- **4.3.2 `non_restoring_divider`**: Sequential Non-Restoring division (`WIDTH + 1` cycles).
- **4.3.3 `srt_radix2_divider`**: Normalized SRT Radix-2 with digit set `{-1, 0, +1}` (`WIDTH + 1` cycles).
- **4.3.4 `srt_radix4_divider`**: Normalized SRT Radix-4 with digit set `{-2, -1, 0, +1, +2}` (`WIDTH / 2 + 2` cycles).

## Sources & AI Note
See [Sources & AI Assistance](../README.md#sources--ai-assistance) in the main README.

## Architecture & Timing Diagrams
![SRT Radix-4 Normalization & Digit Selection](../docs/diagrams/srt_r4_digit_selection.svg)
![Sequential Multiplier & Divider Waveforms](../docs/diagrams/seq_waveforms.svg)

## Run & Logs
```bash
make regress   # Logs: results/4.3.*.log
```

## Assumptions & Limitations
- Division by zero (`b == 0`) asserts `div_by_zero = 1` and `done = 1` with `quotient = remainder = 0`.
- Signed overflow `-2^(W-1) / -1` wraps in two's complement (`0x80` at `W=8`).
- `srt_radix4_divider` requires even `WIDTH`; 6-bit `lzc` limits SRT dividers to `WIDTH <= 63`.
