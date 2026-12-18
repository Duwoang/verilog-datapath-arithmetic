# Verilator Line + Toggle Coverage Summary

Measured with **Verilator 5.020** (`--coverage-line --coverage-toggle`, testbench excluded via `/*verilator coverage_off*/`) using [scripts/coverage.sh](../scripts/coverage.sh).

| Module | RTL File | Covered / Total | Coverage | Uncovered Points (`%000000`) |
| :--- | :--- | :---: | :---: | :--- |
| `booth_radix4` | `4.2.3.Sequential_Booth_Radix_4.v` | `48 / 51` | **94.00%** | `3` lines (`count`, `a_mag`, `b_mag`) |
| `srt_radix4_divider` | `4.3.4.SRT_Radix_4_Divider.v` | `112 / 117` | **95.00%** | `5` lines (`norm_shift`, `count`, `lzc`, `d_ext` family, `rem_corr`) |
| `leading_count_tree` | `4.4.2.Leading_Count_Tree.sv` | `33 / 33` | **100.00%** | `0` |
| `ksa_addsub` | `4.1.4.Kogge_Stone_Adder.sv` | `11 / 11` | **100.00%** | `0` |

> **Note:** Verilator 5.020 combines line/block execution and signal toggle points (there is no separate branch-coverage metric). High coverage alone does not prove functional correctness—it only highlights code or signal bits never exercised; it complements [mutation_check.sh](../scripts/mutation_check.sh) (`5/5` caught in v1.1).

## Uncovered Point Analysis (`%000000`)

### 1. `booth_radix4` (`3` uncovered lines — `48/51`, `94.00%`)

All uncovered points come from toggle bits that cannot change at `WIDTH=8`:

1. **`L35: reg [WIDTH-1:0] count;`** — **Design-unreachable.** `count` is `WIDTH` (`8`) bits wide, but the FSM stops at `LAST_CNT = WIDTH/2 = 4`, so `count[7:3]` never toggle. *(Secondary finding: `count` can be narrowed to `$clog2(WIDTH/2 + 2)` bits.)*
2. **`L42: wire signed [WIDTH+1:0] a_mag`** — **Constant sign/extension bits.** `a_mag` holds the non-negative magnitude of `a` (`0..128` for signed, `0..255` for unsigned at `W=8`), extended to `WIDTH+2` bits (`[9:0]`), so its upper sign/guard bits `a_mag[9:8]` are constantly `0`.
3. **`L43: wire [WIDTH+1:0] b_mag`** — **Constant sign/extension bits.** Same as `a_mag`: `b_mag` is a non-negative `WIDTH+2`-bit magnitude (`<= 255`), so `b_mag[9:8]` are constantly `0`. *(Similarly `M_reg[9:8]` stays `0`, though line 32 is marked covered because it shares the declaration line with `A_reg`.)*

### 2. `srt_radix4_divider` (`5` uncovered lines — `112/117`, `95.00%`)

All uncovered points come from toggle bits that are unreachable or constant at `WIDTH=8`:

1. **`L32: reg [5:0] norm_shift;`** — **Design-unreachable.** `norm_shift` is 6 bits wide to support `WIDTH <= 63`, but at `W=8` with `b != 0`, `lzc` ranges `0..7` (3 bits), and when `b == 0` (`lzc == 8`) the `div_by_zero` fast-path exits without latching `norm_shift`. Thus `norm_shift[5:3]` never toggle.
2. **`L33: reg [WIDTH-1:0] count;`** — **Design-unreachable.** `count` is `WIDTH` (`8`) bits wide, but only counts `0..WIDTH/2` (`0..4`), so `count[7:3]` never toggle. *(Can be narrowed to `$clog2(WIDTH/2 + 2)` bits.)*
3. **`L42: reg [5:0] lzc;`** — **Design-unreachable.** At `W=8`, `lzc` reaches at most `8` (for `b == 0`), so `lzc[5:4]` are always `0`.
4. **`L61: reg signed [WIDTH+3:0] d_ext, d2_ext, half_d, one_half_d;`** — **Constant sign/extension & LSB bits.** `d_norm` is normalized (`128..255` at `W=8`) and positive, so upper guard/sign bits (`d_ext[11:8]`, `d2_ext[11:9]`, `half_d[11:7]`, `one_half_d[11:9]`) are constantly `0`, and `d2_ext[0] = (d_ext <<< 1)[0]` is constantly `0`.
5. **`L101: reg signed [WIDTH+3:0] rem_corr;`** — **Constant sign/extension bits.** After final sign restoration (`0 <= rem_corr < d_norm <= 255`), `rem_corr[11:8]` are constantly `0`.

### 3. `leading_count_tree` (`33/33`, `100.00%`) & `ksa_addsub` (`11/11`, `100.00%`)

- **`leading_count_tree`:** Exhaustive sweeps cover both `W=16, FANIN=4` (power-of-2) and `W=10, FANIN=4` (odd trailing group), hitting every combinational branch and port toggle (`100.00%`).
- **`ksa_addsub`:** Exhaustive sweeps at `W=8` and `W=10` plus directed `W=32` tests hit `11/11` Verilator-instrumented points (`100.00%`).
