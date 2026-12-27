# Remote Reconciliation Audit — `Nebulastarfish/fpga-quantum-tunneling-accelerator`

- **Authenticated account:** `Nebulastarfish` (scopes: `gist`, `read:org`, `repo`, `workflow`)
- **Remote repository:** `https://github.com/Nebulastarfish/fpga-quantum-tunneling-accelerator` (`PUBLIC`)
- **Default branch:** `main`
- **Last remote push:** `2026-12-27T11:21:00Z` (baseline 28-file upload)
- **Local `.git` present:** `False`
- **Local SHA-256 Checksums:** **11 / 11 MATCH, 0 MISMATCH** (`rtl/*.sv` and `tb/*.sv`)

## Reconciliation Summary
- **Remote baseline (28 files, `2026-12-27T11:21:00Z`):** Contains original unmodified RTL (`rtl/`), TB (`tb/`), `reference/`, `vectors/`, `reports/`, `docs/`, and initial `README.md`.
- **Modified locally (Revision 4 — ready to update on remote):**
  - `rtl/sqrt_fixed.sv` (exact 12-iteration restoring sqrt with rounding)
  - `rtl/exp_approx.sv` (underflow clear + 4th-order Taylor series + rounding/saturation)
  - `rtl/tunneling_core.sv` (round-to-nearest + `w_sat_comb` saturation)
  - `rtl/input_scaler.sv` (`v0_in <= 16'h1400` in `param_valid`)
  - `rtl/quantum_tunnel_top.sv` (combinational `err` gating on outputs/status)
  - `tb/quantum_tunnel_assertions.sv` (synchronous next-cycle reset check `|=>`)
  - `tb/quantum_tunnel_scoreboard.sv` (added `v0_real > 20.0` contract check)
  - `README.md` (appended Section 5 Revision 4 verification summary)
- **New files locally (ready to add to remote):**
  - `.gitignore`
  - `LICENSE` (MIT, `Copyright (c) 2026 MASETTI NIHAR RAJ`)
  - `reports/baseline/{xvlog,xelab,xsim}.log`
  - `reports/fixed_r4/{xvlog,xelab,xsim}.log`, `reports/fixed_r4/TC44_ACCURACY_ANALYSIS.md`
  - `reports/release_candidate/{RELEASE_QUALIFICATION.md,summary.json,checksums.txt,GITHUB_PREFLIGHT.md,PUBLICATION_PREPARATION.md,FIRST_PUBLICATION_REVIEW.md,REMOTE_RECONCILIATION.md}`
- **Excluded (local-only):** `xsim.dir/`, `*.wdb`, `*.jou`, `*.str`, `__pycache__/`, `backup_r4/`, `original_backup/`, `backup_rtl/`.

## Safe Update Strategy
- Preserve all remote baseline commit history (do **not** force-push).
- Update the 8 modified files and add the new release files via `gh api` (or a clean fast-forward commit) on `main`, and optionally create release tag `v1.0.0-sim-verified`.
