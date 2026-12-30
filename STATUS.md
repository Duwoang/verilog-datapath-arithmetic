# Project Verification Status

> Verified with **Verilator 5.020** (`--assert`) via `make lint && make regress`: **19 / 19 PASS**, **0 lint warnings**, **7 / 7 mutants caught** ([results/lint.log](results/lint.log), [results/summary.log](results/summary.log), [results/mutation_check.log](results/mutation_check.log)).
>
> Also re-run with **Icarus Verilog 13.0** (`bash scripts/run_all.sh`): **19 / 19 PASS**.
>
> - **CI:** GitHub Actions `ci` #1 on `main` (`293d36a`, lint and regression only) PASS: [Actions](https://github.com/Duwoang/verilog-datapath-arithmetic/actions/workflows/ci.yml).
> - **FPGA (Quartus 18.1, Cyclone V `5CSXFC6D6F31C6`):** **19 / 19 PASS**, `0` latches, `0` Critical Warnings; adder/pipeline/multiplier `Fmax`: [results/quartus_map_summary.md](results/quartus_map_summary.md).
> - **ASIC (Yosys 0.33 + OpenSTA 2.3.1, `sky130_fd_sc_hd` TT, pre-layout):** [results/asic_summary.md](results/asic_summary.md).
> - **Coverage (Verilator `--coverage-line --coverage-toggle`):** [results/coverage_summary.md](results/coverage_summary.md).

| ID | Module | Status | Evidence Log |
| :--- | :--- | :--- | :--- |
| 4.1.1 | `rca_addsub` | **PASS** | [results/4.1.1_Ripple_Carry_Adder.log](results/4.1.1_Ripple_Carry_Adder.log) |
| 4.1.2 | `cla_addsub` | **PASS** | [results/4.1.2_Carry_Look_Ahead_Adder.log](results/4.1.2_Carry_Look_Ahead_Adder.log) |
| 4.1.3 | `bka_addsub` | **PASS** | [results/4.1.3_Brent_Kung_Adder.log](results/4.1.3_Brent_Kung_Adder.log) |
| 4.1.4 | `ksa_addsub` | **PASS** | [results/4.1.4_Kogge_Stone_Adder.log](results/4.1.4_Kogge_Stone_Adder.log) |
| 4.1.5 | `csa_addsub` | **PASS** | [results/4.1.5_Carry_Save_Adder.log](results/4.1.5_Carry_Save_Adder.log) |
| 4.1.6 | `ksa_addsub_pipe` | **PASS** | [results/4.1.6_Kogge_Stone_Pipelined.log](results/4.1.6_Kogge_Stone_Pipelined.log) |
| 4.2.1 | `shift_add_multiplier` | **PASS** | [results/4.2.1_Sequential_Shift_Add.log](results/4.2.1_Sequential_Shift_Add.log) |
| 4.2.2 | `booth_radix2` | **PASS** | [results/4.2.2_Sequential_Booth_Radix2.log](results/4.2.2_Sequential_Booth_Radix2.log) |
| 4.2.3 | `booth_radix4` | **PASS** | [results/4.2.3_Sequential_Booth_Radix4.log](results/4.2.3_Sequential_Booth_Radix4.log) |
| 4.2.4 | `array_multiplier` | **PASS** | [results/4.2.4_Parallel_Array.log](results/4.2.4_Parallel_Array.log) |
| 4.2.5 | `radix4_dadda_multiplier` | **PASS** | [results/4.2.5_Parallel_Radix4_Dadda.log](results/4.2.5_Parallel_Radix4_Dadda.log) |
| 4.2.6 | `vedic_multiplier` | **PASS** | [results/4.2.6_Parallel_Vedic.log](results/4.2.6_Parallel_Vedic.log) |
| 4.3.1 | `restoring_divider` | **PASS** | [results/4.3.1_Restoring_Divider.log](results/4.3.1_Restoring_Divider.log) |
| 4.3.2 | `non_restoring_divider` | **PASS** | [results/4.3.2_Non_Restoring_Divider.log](results/4.3.2_Non_Restoring_Divider.log) |
| 4.3.3 | `srt_radix2_divider` | **PASS** | [results/4.3.3_SRT_Radix2_Divider.log](results/4.3.3_SRT_Radix2_Divider.log) |
| 4.3.4 | `srt_radix4_divider` | **PASS** | [results/4.3.4_SRT_Radix4_Divider.log](results/4.3.4_SRT_Radix4_Divider.log) |
| 4.4.1 | `leading_count` | **PASS** | [results/4.4.1_Leading_Count_Linear.log](results/4.4.1_Leading_Count_Linear.log) |
| 4.4.2 | `leading_count_tree` | **PASS** | [results/4.4.2_Leading_Count_Tree.log](results/4.4.2_Leading_Count_Tree.log) |
| 4.4.3 | `popcount_lut_csa` | **PASS** | [results/4.4.3_Pop_Count.log](results/4.4.3_Pop_Count.log) |
