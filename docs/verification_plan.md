# Verification Plan: Quantum Tunneling Hardware Accelerator

**Project Title:** FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis in Nanoscale Semiconductor Devices  
**Student:** MASETTI NIHAR RAJ (Roll No: 24B81A7725)  
**Branch:** B.Tech – Electronics and VLSI Engineering (EVL)  
**Course:** VLSI Design Verification using HVL (Academic Year 2026–2027)  
**Institution:** CVR College of Engineering, Hyderabad  

---

## 1. Verification Strategy and Objectives

The primary objective of the verification suite is to establish complete functional correctness, protocol compliance, numerical accuracy, and error resilience of the synthesizable Quantum Tunneling Accelerator core (`quantum_tunnel_top`). 

Because this accelerator executes a numerical approximation of a continuous quantum-mechanical phenomenon, verification entails two distinct dimensions:
1. **Digital Protocol and FSM Verification:** Ensuring deterministic reset, handshake protocol adherence (`start`, `busy`, `done`), result latch stability, and error trapping for out-of-regime parameters.
2. **Numerical Accuracy Verification:** Comparing RTL fixed-point output values ($T_{\text{RTL}}$) against an independent, double-precision IEEE 754 floating-point mathematical model ($T_{\text{ref}}$) across the physical parameter domain.

---

## 2. Testbench Architecture (IEEE Std 1800-2017)

The verification environment utilizes an Object-Oriented Programming (OOP) layered architecture conforming to modern SystemVerilog HVL methodology:

- **Interface (`quantum_tunnel_if.sv`):** Bundles control, parameter, and output buses with dedicated synchronous clocking blocks (`drv_cb`, `mon_cb`) and modports (`DRV`, `MON`, `DUT`).
- **Transaction Classes (`quantum_tunnel_test.sv`):** Base `TunnelPacket` class encapsulates randomized parameters ($V_0, E, a, m_r$) with physical distribution constraints.
- **Polymorphism and Class Inheritance:**
  - `ThinBarrierPacket extends TunnelPacket`: Constrains $a \in [0.2, 0.6]\text{ nm}$ to test high-transmission tunneling regimes.
  - `ThickBarrierPacket extends TunnelPacket`: Constrains $a \in [1.8, 3.0]\text{ nm}$ to test deep-barrier attenuation and numerical underflow.
  - `InvalidEnergyPacket extends TunnelPacket`: Forces $E \ge V_0$ to verify classical above-barrier error detection.
  - `BoundaryPacket extends TunnelPacket`: Tests numerical limits ($V_0 = 8.0\text{ eV}$, $a = 0.2\text{ nm}$, $\Delta E = 0.05\text{ eV}$).
- **Generator (`quantum_generator`):** Employs weighted randomization (`dist` operator) to generate balanced test streams (45% Nominal, 25% Thin, 15% Thick, 10% Invalid, 5% Boundary).
- **Driver (`quantum_driver`):** Receives transactions from the generator via a SystemVerilog `mailbox`, drives the virtual interface, asserts `start`, and monitors the `busy` signal.
- **Monitor (`quantum_monitor`):** Observes completion events (`done` assertion), samples inputs and outputs synchronously, and forwards monitored transactions to the scoreboard.
- **Scoreboard (`quantum_tunnel_scoreboard.sv`):** Computes an independent reference value using double-precision arithmetic, performs numerical tolerance checks ($|T_{\text{RTL}} - T_{\text{ref}}| \le 0.025$), verifies error flag assertion on invalid inputs, and tracks test statistics.

---

## 3. Test Scenarios and Coverage Matrix

| Scenario ID | Test Category | Target Feature / Condition | Input Constraints | Expected Outcome |
| :--- | :--- | :--- | :--- | :--- |
| **TC-01** | Reset Verification | Synchronous active-high reset | Assert `rst` during active computation | All outputs clear to 0; `busy` and `done` deassert |
| **TC-02** | Nominal Tunneling | Typical Si/SiO2 barrier penetration | $V_0 \in [2.0, 5.0]\text{ eV}, a \in [0.8, 1.6]\text{ nm}$ | Valid `done`; $|T_{\text{RTL}} - T_{\text{ref}}| \le 0.025$ |
| **TC-03** | Thin Barrier | High tunneling transmission | $a \le 0.6\text{ nm}, \Delta E \in [0.1, 1.0]\text{ eV}$ | High transmission ($T > 0.1$); valid status |
| **TC-04** | Thick Barrier | Deep tunneling attenuation | $a \ge 1.8\text{ nm}, \Delta E \ge 1.5\text{ eV}$ | Exponential decay; underflow flag if $T < 2^{-16}$ |
| **TC-05** | Effective Mass | Narrow vs. wide bandgap semiconductors | $m_r \in \{0.067, 0.26, 0.50, 1.00\}$ | Correct scaling with effective mass ratio |
| **TC-06** | Energy Boundary | Classical above-barrier transport ($E \ge V_0$) | $E \ge V_0$ | Controller flags `err=1`, status bit 0 set |
| **TC-07** | Parameter Range | Zero barrier width or zero mass | $a = 0$ or $m_r = 0$ | Controller flags `err=1`, status bit 2 set |
| **TC-08** | Handshake Protocol | Start while busy | Multiple consecutive `start` pulses | Controller ignores spurious start while `busy` is high |
| **TC-09** | Result Stability | Output stability during `done` | Observe $T$ bus upon completion | Outputs remain strictly stable until next `start` |

---

## 4. Concurrent SystemVerilog Assertions (SVA) Matrix

1. **`assert_reset_state`:** Verifies that asserting `rst` synchronously clears `busy`, `done`, and `t_prob_out`.
2. **`assert_start_handshake`:** Verifies that asserting `start` while idle causes `busy` to assert on the subsequent cycle.
3. **`assert_done_mutex`:** Verifies that `done` and `busy` are mutually exclusive on operation completion.
4. **`assert_invalid_energy`:** Verifies that setting $E \ge V_0$ triggers `err=1` and `status_out[0]=1` within 12 clock cycles.
5. **`assert_prob_range`:** Verifies that valid output probability $T$ never exceeds $1.0$ (`16'hFFFF`).
6. **`assert_stability`:** Verifies that outputs remain stable for the entire duration of the completion phase.

---

## 5. Functional Coverage Model

The verification environment incorporates a dedicated `covergroup` sampling at completion:
- **`cp_energy_gap`:** Bins for small gap ($0.1 - 0.5\text{ eV}$), nominal gap ($0.5 - 2.0\text{ eV}$), and large gap ($2.0 - 5.0\text{ eV}$).
- **`cp_barrier_width`:** Bins for ultra-thin ($0.2 - 0.6\text{ nm}$), nominal ($0.6 - 1.5\text{ nm}$), and thick ($1.5 - 3.0\text{ nm}$).
- **`cp_effective_mass`:** Specific bins for GaAs ($0.067$), InAs ($0.12$), Si ($0.26$), oxide ($0.50$), and free electron ($1.00$).
- **`cp_transmission_range`:** Bins covering underflow ($< 10^{-4}$), low ($10^{-4} - 0.05$), moderate ($0.05 - 0.2$), and high ($0.2 - 1.0$).
- **`cp_error_status`:** Bins covering nominal completion (`4'h8`), underflow (`4'h2`), energy invalid (`4'h1`), and range error (`4'h4`).
- **Cross Coverage:** Cross between energy gap and barrier width (`cp_energy_gap x cp_barrier_width`) ensuring all regions of the tunneling parameter space are exercised.
