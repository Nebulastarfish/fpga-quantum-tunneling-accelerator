# Release Qualification Report — Revision 4 (`qt_fixed_r4_sim`)

- **Simulator:** AMD Vivado Simulator `xsim v2025.2` (64-bit, SW Build `6299465`)
- **Backup:** `reports/release_candidate/backup_r4/`
- **Checksums:** `reports/release_candidate/checksums.txt` (SHA-256 of all 6 RTL + 5 TB files)
- **Machine-Readable Summary:** `reports/release_candidate/summary.json`

## 1. Regression Results (Original 100 Testcases, Tolerance `0.0250`)
- **Passed:** **100 / 100 (100%)**
- **Failed:** **0**
- **SVA Failures:** **0**
- **Mean Absolute Error (`e_mean`):** **`0.00169`** (baseline `0.57544` → **340.5× reduction**)
- **Max Absolute Error (`e_max`):** **`0.01776`** (baseline `0.99997` → **56.3× reduction**)

## 2. Independent Exhaustive Verification of `exp_approx.sv` (4th-Order Taylor)
Evaluated across all **4,096** representable `UQ8.8` values in `xi ∈ [0, 16)` against `math.exp(-xi)`:
- **Points evaluated:** `4,096`
- **Maximum absolute error:** **`0.006993`** (at `xi = 0.99609`) — **3.6× below** `0.0250` tolerance
- **Mean absolute error:** **`0.000121`**

## 3. Vivado 2025.2 Synthesis Status
- **RTL Syntax Read (`read_verilog -sv`):** **Passed** for all 6 RTL modules.
- **Target Part:** `xc7a35tcsg324-1` (from project `reports/synthesis_results.csv`).
- **Status:** **Blocked — device pack not installed.** Vivado returned:
  `WARNING: [Device 21-436] No parts matched 'xc7a35tcsg324-1'`.
- **Log:** `reports/release_candidate/synth.log`
- **Note:** No fabricated LUT/FF/DSP/BRAM numbers are claimed. Install the Artix-7 device support pack (or specify an installed FPGA part) to run fresh synthesis and timing reports.

## 4. Release Status
- **Simulation Verification:** **Qualified (`100/100` pass, `0` SVA fails).**
- **Physical FPGA Validation:** **Pending** (no board connected/programmed).
- **GitHub Publication:** **Not pushed** — awaiting your explicit approval.
