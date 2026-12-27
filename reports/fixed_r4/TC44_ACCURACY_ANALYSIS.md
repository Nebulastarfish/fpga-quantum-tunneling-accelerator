# Revision 4 — TC #44 Root Cause & 100/100 Verification Closure

- **Simulator:** AMD Vivado Simulator `xsim v2025.2` (64-bit, SW Build `6299465`, `G:\vivado1\2025.2\Vivado\bin\`)
- **Snapshot:** `qt_fixed_r4_sim`
- **Logs:** `reports/fixed_r4/xvlog.log`, `reports/fixed_r4/xelab.log`, `reports/fixed_r4/xsim.log`
- **Rev 3 RTL Backup:** `reports/fixed_r3/backup_rtl/`
- **Tolerance:** `0.0250` (2.50% full-scale, **unchanged**)

## Complete Revision Progression (Same 100 Testcases)

| Metric | Baseline (`qt_baseline_sim`) | Rev 1 (`qt_fixed_sim`) | Rev 2 (`qt_fixed_r2_sim`) | Rev 3 (`qt_fixed_r3_sim`) | **Rev 4 (`qt_fixed_r4_sim`)** |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **Total Testcases** | 100 | 100 | 100 | 100 | **100** |
| **Passed** | **6 (6%)** | **92 (92%)** | **92 (92%)** | **99 (99%)** | **100 (100%)** |
| **Failed** | 94 | 8 | 8 | 1 | **0** |
| **Mean Absolute Error (`e_mean`)** | `0.57544` | `0.00361` | `0.00258` | `0.00258` | **`0.00169`** |
| **Max Absolute Error (`e_max`)** | `0.99997` | `0.07660` | `0.02803` | `0.02803` | **`0.01776`** |
| **SVA Assertion Failures** | Reset FAIL @ `5 ns` | 4 (`invalid_energy`) | 0 | 0 | **0** |

## TC #44 Root Cause & Minimal Fix
- **Root Cause:** In `rtl/exp_approx.sv`, `exp(-xi_frac)` on `xi_frac ∈ [0, 255/256]` was evaluated using a 3rd-order Taylor polynomial (`1 - x + x^2/2 - x^3/6`). Near `x ≈ 0.915` (`T ≈ 0.40048`), the omitted **4th-order term** `+x^4/24` contributes `≈ +0.029`, matching the exact `0.02803` underestimate (`Ref = 0.40048` vs. `RTL = 0.37245`).
- **Fix Applied (`rtl/exp_approx.sv`):** Added the 4th-order term `+ x^4/24` using fixed-point reciprocal multiplication (`1/24 ≈ 2731 / 65536`) with rounding. **No change** was needed to the external `UQ8.8` / `UQ0.16` interface or the `0.0250` tolerance.
- **Measured Result:** `TC #44` now passes cleanly; overall `e_max` fell from `0.02803` → **`0.01776`**, and `e_mean` fell from `0.00258` → **`0.00169`** (**340.5× lower** than baseline `0.57544`).

## Verification Status & Limitations
- **Vivado 2025.2 XSim Simulation:** **100 / 100 passed, 0 SVA failures.**
- **Physical FPGA Hardware Validation:** **Pending** — no physical FPGA board was programmed or tested.
- **GitHub Publication:** Changes remain local and have **not** been committed or pushed.
