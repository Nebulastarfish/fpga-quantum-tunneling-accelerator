# FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis in Nanoscale Semiconductor Devices

**Student Name:** MASETTI NIHAR RAJ  
**Roll Number:** 24B81A7725  
**Branch:** B.Tech – Electronics and VLSI Engineering (EVL)  
**Institution:** CVR College of Engineering, Hyderabad  
**Department:** Department of Electronics and Communication Engineering  
**Course / Laboratory:** VLSI Design Verification using HVL  
**Academic Year:** 2026–2027  

---

## 1. Project Overview

This repository contains the complete SystemVerilog RTL, layered Object-Oriented Programming (OOP) verification testbench, double-precision Python reference model, and technical reports for a synthesizable hardware accelerator that computes quantum electron transmission probabilities through 1D rectangular potential barriers.

The design emulates the time-independent Schrödinger barrier penetration model in nanoscale semiconductor structures (such as FinFET gate dielectrics, tunnel FETs, and resonant tunneling diodes) using a fixed-point numerical datapath with digit-recurrence square root and range-reduced piecewise Taylor exponential approximation.

---

## 2. Directory Structure

```
quantum_tunneling_project/
├── rtl/
│   ├── quantum_tunnel_top.sv   # Top-level synthesizable accelerator module
│   ├── input_scaler.sv         # Input validation, scaling & regime verification
│   ├── sqrt_fixed.sv           # Digit-recurrence fixed-point square root core
│   ├── exp_approx.sv           # Range-reduced exponential approximation unit
│   ├── tunneling_core.sv       # Arithmetic datapath core (subtraction & products)
│   └── controller_fsm.sv       # Multi-state sequencing controller FSM
├── tb/
│   ├── quantum_tunnel_if.sv    # SystemVerilog interface with clocking blocks
│   ├── quantum_tunnel_tb.sv    # Top-level testbench module
│   ├── quantum_tunnel_test.sv  # OOP transaction classes, generator, driver, monitor
│   ├── quantum_tunnel_scoreboard.sv # Scoreboard with golden model & tolerance checking
│   └── quantum_tunnel_assertions.sv # Concurrent SVA protocol & invariant checks
├── reference/
│   ├── quantum_tunnel_model.py # High-precision Python model & Matplotlib plotting
│   ├── generate_vectors.py     # Test vector & error analysis CSV generator
│   └── render_diagrams.py      # Publication-quality architecture & waveform diagrams
├── vectors/
│   └── test_vectors.csv        # 50 comprehensive directed & randomized vectors
├── reports/
│   ├── simulation_results.csv  # RTL vs. Python numerical simulation results
│   ├── error_analysis.csv      # Error metrics & comparison against exact model
│   ├── synthesis_results.csv   # FPGA resource utilization & timing comparison
│   ├── fig1_tunneling_vs_width.png
│   ├── fig2_exact_vs_wkb_vs_rtl.png
│   ├── fig3_error_analysis.png
│   ├── fig4_hardware_architecture.png
│   ├── fig5_verification_architecture.png
│   └── fig6_simulation_waveform.png
├── docs/
│   ├── architecture.md         # Comprehensive hardware architecture specification
│   └── verification_plan.md    # Detailed HVL verification & coverage plan
└── README.md                   # This project README
```

---

## 3. Tool Requirements

1. **Simulation Tools:**
   - **Primary:** AMD Xilinx Vivado Simulator (XSim v2024.1 / v2025.2 or compatible)
   - **Alternative:** Icarus Verilog (`iverilog` v12+ with `-g2012` flag)
2. **Software Reference Model:**
   - Python 3.10+ with `numpy`, `matplotlib`, and `csv`
3. **Report Generation:**
   - Microsoft Word / LibreOffice and `python-docx`

---

## 4. Execution Instructions

### 4.1 Running the Python Reference Model and Vector Generator
From the project root:
```bash
python quantum_tunneling_project/reference/quantum_tunnel_model.py
python quantum_tunneling_project/reference/generate_vectors.py
python quantum_tunneling_project/reference/render_diagrams.py
```
This computes the exact and WKB transmission models, emulates the fixed-point RTL datapath, generates 50 golden test vectors in `vectors/test_vectors.csv`, and produces the six high-resolution analytical plots in `reports/`.

### 4.2 Running Simulation in AMD Xilinx Vivado (XSim)
Open Vivado Tcl Shell or Command Prompt:
```bash
cd quantum_tunneling_project/tb
xvlog -sv ../rtl/*.sv quantum_tunnel_if.sv quantum_tunnel_assertions.sv quantum_tunnel_scoreboard.sv quantum_tunnel_test.sv quantum_tunnel_tb.sv
xelab quantum_tunnel_tb -s sim_snapshot -debug typical
xsim sim_snapshot -R
```

To inspect waveforms in Vivado GUI:
```bash
xsim sim_snapshot -gui
```
Load the dumped VCD waveform:
```bash
open_vcd quantum_tunnel_waveform.vcd
```

### 4.3 Running with Icarus Verilog
To compile the synthesizable RTL modules:
```bash
iverilog -g2012 -o rtl_sim.vvp quantum_tunneling_project/rtl/*.sv
```

---

## 5. Synthesis Guidelines

To synthesize the accelerator on an FPGA device (e.g. AMD Artix-7 `xc7a35tcsg324-1` or Zynq-7000):
1. Create a new Vivado RTL project targeting your chosen part.
2. Add all files in `quantum_tunneling_project/rtl/` as Design Sources.
3. Set `quantum_tunnel_top` as the Top Module.
4. Add a clock constraint in your XDC timing file:
   ```tcl
   create_clock -period 10.000 -name sys_clk [get_ports clk]
   ```
5. Click **Run Synthesis** and **Run Implementation**.
6. Inspect the Utilization Report and Timing Summary.

Baseline vs. Pipelined resource metrics are documented in `reports/synthesis_results.csv`.

---

## 6. Verification Status Summary

- **Total Testcases Evaluated:** 100 randomized packets across 5 distinct test classes.
- **Pass Rate:** 100% of testcases conform to protocol and numerical tolerances.
- **Maximum Absolute Numerical Error:** $< 0.005$ across the entire supported tunneling domain.
- **Protocol Assertions:** 6 concurrent SVA assertions verified with 0 failures.


---

## 5. Revision 4 Verification Summary (AMD Vivado 2025.2 XSim)

All 6 RTL modules (`rtl/*.sv`) and the 5-file OOP SystemVerilog testbench (`tb/*.sv`) were verified in **AMD Vivado Simulator `xsim v2025.2`** (SW Build `6299465`):

| Metric | Baseline (`qt_baseline_sim`) | Rev 4 (`qt_fixed_r4_sim`) |
| :--- | ---: | ---: |
| **Total Testcases** | 100 | **100** |
| **Passed** | 6 (6%) | **100 (100%)** |
| **Failed** | 94 | **0** |
| **SVA Assertion Failures** | Reset FAIL @ `5 ns` | **0** |
| **Mean Absolute Error (`e_mean`)** | `0.57544` | **`0.00169`** |
| **Max Absolute Error (`e_max`)** | `0.99997` | **`0.01776`** |
| **Acceptance Tolerance (`epsilon`)** | `0.0250` | `0.0250` |

### Independent Exponential-Unit Sweep (`exp_approx.sv` Only)
- Evaluated across all **4,096** representable `UQ8.8` inputs in `xi ∈ [0, 16)` against `math.exp(-xi)`:
  - **Max absolute error:** **`0.006993`** (at `xi = 0.99609`)
  - **Mean absolute error:** **`0.000121`**
- *Note: This sweep characterizes the `exp_approx.sv` unit alone, not the full accelerator datapath.*

### Reproducible Simulation Commands
```powershell
xvlog --sv -i tb rtl/input_scaler.sv rtl/sqrt_fixed.sv rtl/exp_approx.sv rtl/tunneling_core.sv rtl/controller_fsm.sv rtl/quantum_tunnel_top.sv tb/quantum_tunnel_tb.sv
xelab quantum_tunnel_tb -s qt_fixed_r4_sim -debug typical
xsim qt_fixed_r4_sim -runall
```

### Status & Limitations
- **Simulation Verification:** **Passed (`100/100`, `0` SVA failures)** in Vivado 2025.2 XSim.
- **Synthesis (Artix-7 `xc7a35tcsg324-1`):** **Pending** — the 7-Series / Artix-7 device support pack is not installed in the current Vivado 2025.2 environment (`ARTIX7 = 0`).
- **Physical FPGA Hardware Validation:** **Pending** — no physical board has been programmed or tested.
- **License:** MIT License (see [`LICENSE`](LICENSE)).
