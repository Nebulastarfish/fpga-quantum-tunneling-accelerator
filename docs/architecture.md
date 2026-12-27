# Quantum Tunneling Accelerator: Hardware Architecture Specification

**Project Title:** FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis in Nanoscale Semiconductor Devices  
**Student:** MASETTI NIHAR RAJ (Roll No: 24B81A7725)  
**Branch:** B.Tech – Electronics and VLSI Engineering (EVL)  
**Course:** VLSI Design Verification using HVL (Academic Year 2026–2027)  
**Institution:** CVR College of Engineering, Hyderabad  

---

## 1. Architectural Overview

The Quantum Tunneling Accelerator is a synthesizable, fixed-point digital computing engine designed to emulate the quantum-mechanical transmission of electrons through nanoscale potential barriers. In modern ultra-scaled semiconductor devices—such as gate dielectrics in FinFETs, gate-all-around nanosheets, resonant tunneling diodes (RTDs), and tunnel field-effect transistors (TFETs)—quantum mechanical tunneling dominates device leakage, sub-threshold swing, and carrier transport.

This hardware accelerator implements the 1D time-independent Schrödinger barrier penetration model using an efficient, pipelined fixed-point datapath operating at a target frequency of 100–178 MHz.

```
                      +-------------------------------------------------+
                      |              INPUT INTERFACE (16-bit)           |
                      |   v0_in (eV), e_in (eV), a_in (nm), mr_in (m*)  |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |      input_scaler.sv: Parameter Validation      |
                      |        Checks: E < V0, a > 0, mr > 0, bounds    |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |     tunneling_core.sv: Delta E & Product P      |
                      |       Delta_E = V0 - E, P = (mr * Delta_E)>>8   |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |     sqrt_fixed.sv: Digit-Recurrence Square Root |
                      |             S = sqrt(P) in UQ8.8 format         |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |     tunneling_core.sv: Tunneling Exponent       |
                      |        xi = ((S * a)>>8 * C0')>>8 (UQ8.8)       |
                      |             where C0' = 10.24622 (2623)         |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |     exp_approx.sv: Negative Exponential Unit    |
                      |    xi = xi_int + xi_frac -> exp(-xi) in UQ0.16  |
                      |        16-word ROM + 2nd-order Taylor series    |
                      +-------------------------------------------------+
                                               |
                                               v
                      +-------------------------------------------------+
                      |         SYNCHRONOUS OUTPUT REGISTERS            |
                      |  t_prob_out[15:0], exponent_out[15:0], status   |
                      +-------------------------------------------------+
```

---

## 2. Mathematical Model and Normalization

### 2.1 Time-Independent Schrödinger Equation
In a one-dimensional system, the steady-state electron wavefunction $\psi(x)$ obeys:
$$-\frac{\hbar^2}{2m^*} \frac{d^2\psi(x)}{dx^2} + V(x)\psi(x) = E\psi(x)$$

For a rectangular potential barrier of height $V_0$ and width $a$:
$$V(x) = \begin{cases} V_0, & 0 \le x \le a \\ 0, & \text{otherwise} \end{cases}$$

When an electron with kinetic energy $E < V_0$ impinges upon the barrier, the wavefunction decays exponentially within the barrier with decay constant $\kappa$:
$$\kappa = \frac{\sqrt{2m^*(V_0 - E)}}{\hbar}$$

### 2.2 Transmission Probability
Under the WKB / exponential decay approximation (valid when $\kappa a \gg 1$, typical for nanoscale gate barriers):
$$T \approx e^{-2\kappa a}$$

### 2.3 Physical Constant Normalization
To avoid representing small SI constants (such as $\hbar = 1.054 \times 10^{-34}\text{ J}\cdot\text{s}$ and $m_0 = 9.109 \times 10^{-31}\text{ kg}$) in hardware, parameters are normalized:
- Energy $V_0, E$ in electronvolts ($\text{eV}$)
- Barrier thickness $a$ in nanometers ($\text{nm}$)
- Effective mass ratio $m_r = m^* / m_0$ (dimensionless)

The decay constant becomes:
$$\kappa (\text{nm}^{-1}) = C_0 \sqrt{m_r (V_0 - E)}$$
where:
$$C_0 = \frac{\sqrt{2 m_0 q}}{\hbar} \times 10^{-9} = 5.123112\text{ nm}^{-1}\text{eV}^{-1/2}$$

The dimensionless tunneling exponent $\xi = 2\kappa a$ is:
$$\xi = C_0' \cdot a \cdot \sqrt{m_r (V_0 - E)}$$
where:
$$C_0' = 2 \times 5.123112 = 10.246224\text{ nm}^{-1}\text{eV}^{-1/2}$$

---

## 3. Fixed-Point Datapath Architecture

| Signal / Variable | Fixed-Point Format | Radix Representation | Range | Resolution | Hardware Width |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Barrier Height $V_0$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996\text{ eV}$ | $0.0039\text{ eV}$ | 16 bits unsigned |
| Kinetic Energy $E$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996\text{ eV}$ | $0.0039\text{ eV}$ | 16 bits unsigned |
| Barrier Width $a$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996\text{ nm}$ | $0.0039\text{ nm}$ | 16 bits unsigned |
| Mass Ratio $m_r$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996$ | $0.0039$ | 16 bits unsigned |
| Energy Gap $\Delta E$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996\text{ eV}$ | $0.0039\text{ eV}$ | 16 bits unsigned |
| Product $P = m_r \cdot \Delta E$ | `UQ8.8` | Scaled from 32-bit | $0.0 - 255.996$ | $0.0039$ | 16 bits unsigned |
| Square Root $S = \sqrt{P}$ | `UQ8.8` | Scaled digit recurrence | $0.0 - 16.0$ | $0.0039$ | 16 bits unsigned |
| Constant $C_0'$ | `UQ8.8` | Stored constant | $10.24622$ (`16'd2623`) | N/A | 16 bits constant |
| Exponent $\xi = 2\kappa a$ | `UQ8.8` | $8$ integer, $8$ fractional | $0.0 - 255.996$ | $0.0039$ | 16 bits unsigned |
| Transmission $T$ | `UQ0.16` | $0$ integer, $16$ fractional | $0.0 - 0.99998$ | $1.52 \times 10^{-5}$ | 16 bits unsigned |

---

## 4. Hardware Unit Implementations

### 4.1 Input Scaler (`input_scaler.sv`)
- Compares $E$ against $V_0$. If $E \ge V_0$, classical above-barrier transport occurs, which violates the quantum tunneling condition. Asserts `err_energy`.
- Verifies physical bounds ($a \ne 0$, $m_r \ne 0$). If violation detected, asserts `err_range`.
- If valid, registers the inputs synchronously and asserts `param_valid`.

### 4.2 Digit-Recurrence Square Root (`sqrt_fixed.sv`)
- Evaluates $\sqrt{P}$ using an exact non-restoring digit-recurrence algorithm.
- Scales radicand to 24 bits ($P \ll 8$) to preserve fractional precision.
- Executes across 4 clock cycles, requiring zero DSP blocks and minimum logic.

### 4.3 Exponential Approximation Unit (`exp_approx.sv`)
- Decomposes exponent: $\xi = \xi_{\text{int}} + \xi_{\text{frac}}$
- Computes: $T = \exp(-\xi_{\text{int}}) \times \exp(-\xi_{\text{frac}})$
- $\exp(-\xi_{\text{int}})$: Stored in a 16-word distributed ROM table in `UQ0.16` format. If $\xi_{\text{int}} \ge 16$, the output underflows to `16'h0000` and flags `err_underflow`.
- $\exp(-\xi_{\text{frac}})$: Approximated via 2nd-order Taylor series:
  $$\exp(-x) \approx 1 - x + \frac{x^2}{2}$$
- Final multiplication produces $T$ in `UQ0.16` with maximum error $< 0.5\%$.

### 4.4 Controller FSM (`controller_fsm.sv`)
- Implements a synchronous state machine:
  - `ST_IDLE`: Awaits `start` strobe
  - `ST_VALIDATE`: Verifies parameter regime
  - `ST_DIFF`: Subtracts and computes mass-energy product
  - `ST_SQRT_WAIT`: Sequences square-root core
  - `ST_XI_CALC`: Computes tunneling exponent
  - `ST_EXP_WAIT`: Sequences exponential core
  - `ST_DONE`: Asserts `done`, latches output registers, clears `busy`
  - `ST_ERROR`: Traps invalid parameters, asserts `err` and `done`
- Total calculation latency: 8 to 10 clock cycles.
