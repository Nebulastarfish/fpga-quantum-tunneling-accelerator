# Publication Preparation Report — Quantum-Tunnelling Accelerator (Rev 4)

- **Intended Repository:** `https://github.com/Nebulastarfish/fpga-quantum-tunneling-accelerator`
- **Local `.git` Present:** **No** (not initialized in this step, per instructions)
- **Qualified `.sv` Files Modified:** **None**

## 1. Files Created / Updated
- **Created `.gitignore`** — Excludes `xsim.dir/`, `*.wdb`, `*.jou`, `*.str`, `*.pb`, `.Xil/`, `__pycache__/`, `*.pyc`, and local backup snapshots (`backup_r4/`, `original_backup/`, `backup_rtl/`).
- **Created `LICENSE`** — Standard MIT License (`Copyright (c) 2026 MASETTI NIHAR RAJ`), matching sole authorship documented in `README.md` and every RTL/TB file header.
- **Updated `README.md`** — Appended Section 5 with verified Vivado 2025.2 XSim results (`100/100` pass, `0` SVA failures, `e_mean = 0.00169`, `e_max = 0.01776`), separate `exp_approx.sv` 4,096-point sweep (`MAX_ERR = 0.006993`), reproducible commands, and honest pending status for Artix-7 synthesis and hardware validation.

## 2. Recommended Initial Release Manifest
- **Include:** `rtl/`, `tb/`, `reference/`, `vectors/`, `docs/`, `README.md`, `LICENSE`, `.gitignore`, and selected evidence (`reports/baseline/{xvlog,xelab,xsim}.log`, `reports/fixed_r4/{xvlog,xelab,xsim}.log`, `reports/release_candidate/{RELEASE_QUALIFICATION.md,summary.json,checksums.txt,GITHUB_PREFLIGHT.md,PUBLICATION_PREPARATION.md}`).
- **Exclude:** All files matched by `.gitignore`.

## 3. Remaining Steps to Publish
1. Restore GitHub CLI / plugin authentication (`gh auth login`).
2. Initialize or connect local Git to `https://github.com/Nebulastarfish/fpga-quantum-tunneling-accelerator` (or upload updated files via `gh api`).
3. Commit and push only the approved manifest files.
4. Optionally create release tag `v1.0.0-sim-verified`.
