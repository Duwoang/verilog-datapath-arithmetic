# ASIC Synthesis & Static Timing Summary (`sky130_fd_sc_hd`)

> **Scope & Limitations:** All numbers below are **pre-layout, sky130 HD TT (`25 °C`, `1.80 V`), with no wire parasitics** (zero-wireload model, ideal clock). Behavioral `+` is synthesized by Yosys `techmap` (not a commercial DesignWare-style adder). This is not timing sign-off.
>
> **How to read "Crit. Path Delay":** it is `PERIOD - slack`, i.e. the whole register-to-register path, so it includes the wrapper flip-flop's clock-to-Q (about `1.0-1.8 ns` here, larger when the flop drives more gates) and its setup time (about `0.1 ns`). The adder logic alone is shorter; compare architectures by the same wrapper, not as absolute adder delays.

- **Tools:** Yosys `0.33` + OpenSTA `2.3.1`
- **Library:** `sky130_fd_sc_hd__tt_025C_1v80.lib` (see [syn/asic/README.md](../syn/asic/README.md) for URL & SHA-256)
- **Wrapper:** [syn/quartus/wrap_adder.sv](../syn/quartus/wrap_adder.sv) (`104` wrapper flops: `67` inputs + `37` outputs; `ksa_addsub_pipe` adds `100` internal pipeline flops = `204` total flops because `p_q[0]` merges with `p0_q[0]`). Every OpenSTA critical path starts and ends at a `sky130_fd_sc_hd__dfxtp_1` flip-flop.

---

## 1. 32-bit Adders — Area-First (`D=5000 ps`, default `abc -D 5000`)

**This table is not an architecture comparison.** At `D=5000 ps`, Yosys `abc` optimizes for area and drops speed-oriented structure (the `ksa_addsub` critical path in `sta_ksa.log` is a chain of `maj3` cells, i.e. a ripple; `+` also becomes a ripple chain at `14.120 ns`; `ksa` shrinks to `3,475.83 µm²`). Note that in Yosys `0.33`, default `&nf -D 1000` without `-constr`/`-script` produces the exact same area-minimal netlist because `buffer; upsize; dnsize` do not run.

| Adder (`W=32`) | Area (`µm²`) | Cells | Flops | Slack @ `3 ns` | Crit. Path Delay | Target (`3 ns`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `rca_addsub` | `3,504.61` | 212 | 104 | `-10.572 ns` | `13.572 ns` | NOT MET |
| `cla_addsub` | `6,991.71` | 787 | 104 | `-2.228 ns` | `5.228 ns` | NOT MET |
| `bka_addsub` | `3,594.70` | 333 | 104 | `-3.221 ns` | `6.221 ns` | NOT MET |
| `ksa_addsub` | `3,475.83` | 297 | 104 | `-2.935 ns` | `5.935 ns` | NOT MET |
| `+` (`wrap_beh`) | `3,301.92` | 243 | 104 | `-11.120 ns` | `14.120 ns` | NOT MET |
| `ksa_addsub_pipe` (`CUT=2`) | `6,053.31` | 532 | 204 | `+0.491 ns` | `2.509 ns` | **MET** |
| `ksa_addsub_pipe` (`CUT=3`) | `6,293.54` | 594 | 204 | `+0.433 ns` | `2.567 ns` | **MET** |

---

## 2. 32-bit Adders — Delay-Driven (`D=1000 ps`, `map -D 1000; buffer; upsize; dnsize`)

Using an explicit delay-driven ABC script shows the speed ceiling of each architecture (`results/asic/d1000/`):

| Adder (`W=32`) | Area (`µm²`) | Cells | Flops | Slack @ `3 ns` | Crit. Path Delay | Target (`3 ns`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `rca_addsub` | `4,619.43` | 577 | 104 | `-4.453 ns` | `7.453 ns` | NOT MET |
| `cla_addsub` | `10,144.73` | 1,585 | 104 | `-0.597 ns` | `3.597 ns` | NOT MET |
| `bka_addsub` | `4,591.90` | 538 | 104 | `-0.987 ns` | `3.987 ns` | NOT MET |
| `ksa_addsub` | `5,689.21` | 814 | 104 | `-0.503 ns` | `3.503 ns` | NOT MET |
| `+` (`wrap_beh`) | `4,189.02` | 480 | 104 | `-0.461 ns` | `3.461 ns` | NOT MET |
| `ksa_addsub_pipe` (`CUT=2`) | `6,302.29` | 630 | 204 | `+0.655 ns` | `2.345 ns` | **MET** |
| `ksa_addsub_pipe` (`CUT=3`) | `6,462.45` | 635 | 204 | `+0.460 ns` | `2.540 ns` | **MET** |

### Key ASIC vs. FPGA Observations

1. **Structural `rca` vs. parallel-prefix:** On Cyclone V FPGA, `rca_addsub` (`125.13 MHz`) sits close to `ksa_addsub` (`153.73 MHz`), and `+` (`267.02 MHz`) wins by `1.74x` due to dedicated ALM carry chains. On ASIC (`sky130` pre-layout), structural `rca_addsub` (`7.453 ns`) is **`2.13x` slower** than `ksa_addsub` (`3.503 ns`). Meanwhile, Yosys `techmap` maps `+` to a logarithmic lookahead (`$lcu`) prefix tree rather than a ripple chain, so `+` (`3.461 ns`, `4,189 µm²`) ties `ksa_addsub` (`3.503 ns`, `5,689 µm²`) without wire parasitics.
2. **Pipelined KSA (`CUT=2` vs. `CUT=3`):** `CUT=2` is both faster (`2.345 ns`, `+0.655 ns` slack at `3 ns`) and slightly smaller (`6,302 µm²`) than `CUT=3` (`2.540 ns`, `6,462 µm²`). At `CUT=3`, Stage 1 carries 3 prefix levels (`6` gate levels, `2.540 ns`) while Stage 2 is underutilized; `CUT=2` balances the 2 prefix levels in Stage 1 against the remaining 3 prefix levels + carry/sum/flags in Stage 2.

---

## 3. 32-bit Multiplier (`radix4_dadda_multiplier`, `v1.1` vs. `v1.2`)

Measured inside [syn/quartus/wrap_mult.sv](../syn/quartus/wrap_mult.sv) (`130` wrapper flops: `66` inputs + `64` outputs) with OpenSTA at `PERIOD=10 ns`:

| Version | Tree Structure | ABC Target | Area (`µm²`) | Cells | Slack @ `10 ns` | Crit. Path Delay |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `v1.1` | 16-stage linear CSA | `D=5000` | `32,877.78` | 3,979 | `-11.138 ns` | `21.138 ns` |
| `v1.2` | 6-stage Dadda tree | `D=5000` | `31,416.38` | 4,205 | `-6.834 ns` | `16.834 ns` |
| `v1.1` | 16-stage linear CSA | `D=1000` | `52,514.12` | 9,267 | `+2.070 ns` | `7.930 ns` |
| `v1.2` | 6-stage Dadda tree | `D=1000` | `50,443.38` | 9,315 | `+4.664 ns` | **`5.336 ns`** |

Replacing the 16-stage linear CSA cascade with a true 6-stage Dadda tree cuts pre-layout critical-path delay by **`32.7%`** (`7.930 ns -> 5.336 ns`) and reduces area by **`3.9%`** (`52,514 -> 50,443 µm²`).
