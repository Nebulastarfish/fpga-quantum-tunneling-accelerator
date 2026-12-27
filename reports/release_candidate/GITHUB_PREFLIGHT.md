# GitHub Publication Preflight — Quantum-Tunnelling Accelerator (Rev 4)

- **Target repository:** `https://github.com/Nebulastarfish/fpga-quantum-tunneling-accelerator`
- **Local directory:** `C:\Users\mniha\OneDrive\EXPERIMENTS\04_ARCHIVE\STUDY_SEM_5\study_sem_5\micro projects of sem 5\HVL\quantum_tunneling_project`
- **Recommendation:** **READY AFTER SPECIFIC FIXES**

## 1. Repository & Branch State
- **Local `.git` directory:** **Absent** (`Has .git: False`) — files were previously uploaded via `gh api` without a local Git clone.
- **`LICENSE` file:** **Absent** (`Has LICENSE: False`) — add an explicit license (e.g., MIT) before tagging a public release.
- **`.gitignore` file:** **Absent** (`Has .gitignore: False`) — add one excluding `xsim.dir/`, `*.wdb`, `*.jou`, `*.str`, `__pycache__/`, `*.pyc`, and `backup_r4/`.
- **Remote `gh repo view` check:** Returned `HTTP 401 Unauthorized` in this session (re-authenticate GitHub plugin / `gh auth login` before pushing).
- **Secrets / hardcoded paths scan (`rtl/*.sv`, `tb/*.sv`):** **Clean** — 0 matches for `C:\`, `G:\`, `password`, `token`, `api_key`, or `secret`.

## 2. Checksum Verification (Frozen Rev 4)
- **11 / 11 SHA-256 checksums MATCH** `reports/release_candidate/checksums.txt` (**0 mismatches**).
- No qualified RTL or testbench file has been modified since Revision 4 qualification.

## 3. Reproducibility Commands (Vivado 2025.2 XSim)
```powershell
xvlog --sv -i tb rtl/input_scaler.sv rtl/sqrt_fixed.sv rtl/exp_approx.sv rtl/tunneling_core.sv rtl/controller_fsm.sv rtl/quantum_tunnel_top.sv tb/quantum_tunnel_tb.sv
xelab quantum_tunnel_tb -s qt_fixed_r4_sim -debug typical
xsim qt_fixed_r4_sim -runall
```

## 4. Proposed Release Manifest
- **Include:** `rtl/`, `tb/`, `reference/`, `vectors/`, `docs/`, `README.md`, `LICENSE` (to add), `.gitignore` (to add), and selected evidence (`reports/baseline/{xvlog,xelab,xsim}.log`, `reports/fixed_r4/{xvlog,xelab,xsim}.log`, `reports/release_candidate/{RELEASE_QUALIFICATION.md,summary.json,checksums.txt,GITHUB_PREFLIGHT.md}`).
- **Exclude:** `xsim.dir/`, `*.wdb`, `*.jou`, `*.str`, `__pycache__/`, and `reports/release_candidate/backup_r4/`.

## 5. README Claims Review (Approved Wording)
- **Vivado 2025.2 XSim:** `100 / 100` regression tests passed (original tolerance `0.0250`), `0` SVA failures.
- **Full-accelerator numerical error:** `e_mean = 0.00169`, `e_max = 0.01776` (baseline: `e_mean = 0.57544`, `e_max = 0.99997`).
- **Independent `exp_approx.sv` sweep (exponential unit only):** `4,096` `UQ8.8` points in `xi ∈ [0, 16)`, `MAX_ERR = 0.006993` (at `xi = 0.99609`), `MEAN_ERR = 0.000121`.
- **Synthesis:** **Pending** — Artix-7 (`xc7a35tcsg324-1`) device pack is not installed in `G:\vivado1\2025.2\` (`ARTIX7 = 0`).
- **Physical FPGA validation:** **Pending** — no board programmed or tested.

## 6. Exact Next Steps Before Publishing
1. Add `LICENSE` (e.g., MIT) and `.gitignore`.
2. Update `README.md` with the verified simulation summary above (clearly labeling synthesis & hardware validation as pending).
3. Re-authenticate GitHub (`gh auth login` or plugin sign-in) and upload/push only the approved manifest files.
4. Optionally tag `v1.0.0-sim-verified` once approved.
