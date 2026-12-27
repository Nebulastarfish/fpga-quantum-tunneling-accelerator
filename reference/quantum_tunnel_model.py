"""
Quantum Tunneling Reference Model
Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis in Nanoscale Semiconductor Devices
Author: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
Course: VLSI Design Verification using HVL, CVR College of Engineering
"""

import numpy as np
import matplotlib.pyplot as plt
import os
import math

# ==============================================================================
# PHYSICAL CONSTANTS (SI & NORMALIZED)
# ==============================================================================
HBAR = 1.054571817e-34       # J*s (Reduced Planck constant)
Q_ELEC = 1.602176634e-19     # C or J/eV
M0 = 9.1093837e-31           # kg (Electron rest mass)

# Derived constant: C0 = sqrt(2 * m0 * q) / hbar
# Units: nm^-1 * eV^-0.5
C0_SI = math.sqrt(2.0 * M0 * Q_ELEC) / HBAR # 5.12311e9 m^-1
C0_NM = C0_SI * 1e-9                        # 5.123112 nm^-1 * eV^-0.5
EXP_FACTOR = 2.0 * C0_NM                    # 10.246224 nm^-1 * eV^-0.5

# Fixed-Point Scaling Constants (UQ8.8 format: 8 integer bits, 8 fractional bits)
SCALE_UQ8_8 = 256.0
SCALE_UQ0_16 = 65536.0
C0_PRIME_FIXED = int(round(EXP_FACTOR * SCALE_UQ8_8)) # 2623 (0x0A3F)

def float_to_uq8_8(val):
    """Convert float to 16-bit unsigned fixed point UQ8.8 integer."""
    clipped = max(0.0, min(255.996, val))
    return int(round(clipped * SCALE_UQ8_8)) & 0xFFFF

def uq8_8_to_float(raw):
    """Convert 16-bit unsigned fixed point UQ8.8 integer to float."""
    return float(raw) / SCALE_UQ8_8

def float_to_uq0_16(val):
    """Convert float to 16-bit unsigned fixed point UQ0.16 integer."""
    clipped = max(0.0, min(0.99998, val))
    return int(round(clipped * SCALE_UQ0_16)) & 0xFFFF

def uq0_16_to_float(raw):
    """Convert 16-bit unsigned fixed point UQ0.16 integer to float."""
    return float(raw) / SCALE_UQ0_16

# ==============================================================================
# DOUBLE-PRECISION REFERENCE PHYSICS CALCULATIONS
# ==============================================================================
def calc_decay_constant(v0_ev, e_ev, mr=1.0):
    """Calculate wave decay constant kappa in nm^-1."""
    delta_e = max(0.0, v0_ev - e_ev)
    return C0_NM * math.sqrt(mr * delta_e)

def calc_dimensionless_exponent(v0_ev, e_ev, a_nm, mr=1.0):
    """Calculate dimensionless tunneling exponent xi = 2 * kappa * a."""
    kappa = calc_decay_constant(v0_ev, e_ev, mr)
    return 2.0 * kappa * a_nm

def calc_transmission_wkb(v0_ev, e_ev, a_nm, mr=1.0):
    """Calculate transmission probability T using the WKB/decay approximation T = exp(-2*kappa*a)."""
    if e_ev >= v0_ev:
        return 1.0 # Classical transmission / above barrier
    xi = calc_dimensionless_exponent(v0_ev, e_ev, a_nm, mr)
    return math.exp(-xi)

def calc_transmission_exact(v0_ev, e_ev, a_nm, mr=1.0):
    """
    Calculate exact transmission coefficient through a 1D rectangular barrier:
    T = 1 / [1 + (V0^2 / (4*E*(V0 - E))) * sinh^2(kappa * a)]
    """
    if e_ev <= 0.0 or v0_ev <= 0.0:
        return 0.0
    if e_ev >= v0_ev:
        # Above barrier: k2 is real, sinh becomes sin
        k1 = C0_NM * math.sqrt(mr * e_ev)
        k2 = C0_NM * math.sqrt(mr * (e_ev - v0_ev))
        sin_val = math.sin(k2 * a_nm)
        denom = 1.0 + (v0_ev**2 / (4.0 * e_ev * (e_ev - v0_ev))) * (sin_val**2)
        return 1.0 / denom
    
    kappa = calc_decay_constant(v0_ev, e_ev, mr)
    delta_e = v0_ev - e_ev
    ka = kappa * a_nm
    sinh_val = math.sinh(ka)
    prefactor = (v0_ev**2) / (4.0 * e_ev * delta_e)
    denom = 1.0 + prefactor * (sinh_val**2)
    return 1.0 / denom

# ==============================================================================
# BIT-ACCURATE FIXED-POINT RTL EMULATION MODEL
# ==============================================================================
def isqrt_integer(val):
    """Bit-accurate non-restoring integer square root for hardware emulation."""
    if val <= 0:
        return 0
    res = 0
    bit = 1 << 30 # Second-to-top bit of 32-bit word
    while bit > val:
        bit >>= 2
    while bit != 0:
        if val >= res + bit:
            val -= res + bit
            res = (res >> 1) + bit
        else:
            res >>= 1
        bit >>= 2
    return res

def fixed_point_sqrt_uq8_8(p_fixed):
    """
    Given p_fixed in UQ8.8, compute sqrt(p) in UQ8.8:
    sqrt(p_fixed / 256) * 256 = sqrt(p_fixed * 256)
    """
    if p_fixed <= 0:
        return 0
    val_scaled = p_fixed << 8 # scaled to 24 bits
    return isqrt_integer(val_scaled) & 0xFFFF

# Precomputed Integer Exponential Look-Up Table (e^(-n) in UQ0.16 for n=0..15)
EXP_INT_LUT = [
    float_to_uq0_16(math.exp(-n)) for n in range(16)
]

def exp_frac_taylor(frac_uq0_8):
    """
    Approximation of e^(-x) for x in [0, 1) represented as 8-bit fraction (frac / 256).
    Using second-order polynomial: e^(-x) ~= 1 - x + 0.5 * x^2
    In UQ0.16 format.
    """
    # x in UQ0.16
    x = frac_uq0_8 << 8 # scale to UQ0.16
    # x^2 / 2: (x * x) >> 17
    x_sq_over_2 = (x * x) >> 17
    # 1.0 in UQ0.16 is 65535 or 65536
    res = 65536 - x + x_sq_over_2
    return max(0, min(65535, res))

def fixed_point_exp_neg(xi_fixed):
    """
    Given xi_fixed in UQ8.8, compute T = exp(-xi) in UQ0.16.
    xi = xi_int + xi_frac
    exp(-xi) = exp(-xi_int) * exp(-xi_frac)
    """
    xi_int = (xi_fixed >> 8) & 0xFF
    xi_frac = xi_fixed & 0xFF
    
    if xi_int >= 16:
        return 0 # Underflow to 0 in 16-bit fractional format
    
    val_int_lut = EXP_INT_LUT[xi_int] # UQ0.16
    val_frac = exp_frac_taylor(xi_frac) # UQ0.16
    
    # Product of two UQ0.16 values: (val_int * val_frac) >> 16
    prod = (val_int_lut * val_frac) >> 16
    return max(0, min(65535, prod))

def rtl_quantum_tunnel_model(v0_raw, e_raw, a_raw, mr_raw):
    """
    Full bit-accurate RTL hardware model.
    Inputs: 16-bit UQ8.8 integers.
    Outputs: (t_prob_raw [UQ0.16], xi_raw [UQ8.8], status_flags)
    status_flags:
      bit 0: err_energy_invalid (E >= V0)
      bit 1: err_underflow (T < 2^-16)
      bit 2: err_overflow (T clamped)
      bit 3: param_valid
    """
    status = 0
    if e_raw >= v0_raw or v0_raw == 0:
        # Invalid energy regime
        status |= 0x01 # err_energy_invalid
        return 0, 0, status
    
    # 1. Delta E
    delta_e = v0_raw - e_raw # 16-bit UQ8.8
    
    # 2. Product mr * delta_e: (mr * delta_e) >> 8
    p_mult = (mr_raw * delta_e) >> 8 # 16-bit UQ8.8
    
    # 3. Square root: sqrt(p_mult)
    sqrt_res = fixed_point_sqrt_uq8_8(p_mult) # 16-bit UQ8.8
    
    # 4. Product with barrier width a: (sqrt_res * a_raw) >> 8
    width_prod = (sqrt_res * a_raw) >> 8 # 16-bit UQ8.8
    
    # 5. Product with C0_PRIME_FIXED (2623):
    # xi_raw = (width_prod * C0_PRIME_FIXED) >> 8
    xi_raw = (width_prod * C0_PRIME_FIXED) >> 8 # 16-bit UQ8.8
    
    # 6. Exponential evaluation:
    t_prob_raw = fixed_point_exp_neg(xi_raw)
    
    if t_prob_raw == 0 and xi_raw > 0:
        status |= 0x02 # err_underflow
    status |= 0x08 # param_valid
    
    return t_prob_raw, xi_raw, status

# ==============================================================================
# PLOTTING AND VISUALIZATION UTILITIES
# ==============================================================================
def generate_report_plots(output_dir="reports"):
    os.makedirs(output_dir, exist_ok=True)
    plt.style.use('seaborn-v0_8-whitegrid' if 'seaborn-v0_8-whitegrid' in plt.style.available else 'default')
    plt.rcParams['font.sans-serif'] = 'Arial'
    plt.rcParams['font.family'] = 'sans-serif'
    plt.rcParams['font.size'] = 10
    
    # --------------------------------------------------------------------------
    # FIGURE 1: Transmission Probability vs. Barrier Width
    # --------------------------------------------------------------------------
    fig, ax = plt.subplots(figsize=(7, 4.2), dpi=300)
    a_vals = np.linspace(0.2, 3.0, 300)
    v0 = 4.0
    energies = [1.0, 2.0, 3.0]
    colors = ['#1f77b4', '#d62728', '#2ca02c']
    
    for e_val, c in zip(energies, colors):
        t_wkb = [calc_transmission_wkb(v0, e_val, a, mr=1.0) for a in a_vals]
        ax.semilogy(a_vals, t_wkb, label=f'$E = {e_val:.1f}$ eV ($V_0 = 4.0$ eV)', color=c, lw=2.2)
        
        # Sample points computed via fixed-point RTL model
        a_samples = np.linspace(0.3, 2.7, 12)
        rtl_samples = []
        for a_s in a_samples:
            t_raw, _, _ = rtl_quantum_tunnel_model(
                float_to_uq8_8(v0), float_to_uq8_8(e_val), float_to_uq8_8(a_s), float_to_uq8_8(1.0)
            )
            rtl_samples.append(uq0_16_to_float(t_raw))
        ax.semilogy(a_samples, rtl_samples, 'o', color=c, markersize=5, alpha=0.85, 
                    label=f'RTL Model ($E = {e_val:.1f}$ eV)' if e_val == 3.0 else "")

    ax.set_title('Quantum Transmission Probability vs. Barrier Width ($V_0 = 4.0$ eV, $m^* = 1.0 m_0$)', 
                 fontsize=11, fontweight='bold', pad=10)
    ax.set_xlabel('Barrier Width $a$ (nm)', fontsize=10, fontweight='bold')
    ax.set_ylabel('Transmission Probability $T$ (Log Scale)', fontsize=10, fontweight='bold')
    ax.set_ylim([1e-6, 1.0])
    ax.grid(True, which='both', linestyle='--', linewidth=0.5, alpha=0.7)
    ax.legend(frameon=True, facecolor='white', framealpha=0.9, fontsize=9)
    plt.tight_layout()
    fig1_path = os.path.join(output_dir, 'fig1_tunneling_vs_width.png')
    plt.savefig(fig1_path)
    plt.close()
    print(f"Generated: {fig1_path}")

    # --------------------------------------------------------------------------
    # FIGURE 2: Exact vs. WKB vs. RTL Fixed-Point Model
    # --------------------------------------------------------------------------
    fig, ax = plt.subplots(figsize=(7, 4.2), dpi=300)
    v0 = 3.5
    a_width = 1.0
    mr = 0.5 # oxide-like mass
    e_vals = np.linspace(0.2, 3.4, 250)
    
    t_exact = [calc_transmission_exact(v0, e, a_width, mr) for e in e_vals]
    t_wkb = [calc_transmission_wkb(v0, e, a_width, mr) for e in e_vals]
    
    rtl_t = []
    for e in e_vals:
        t_raw, _, _ = rtl_quantum_tunnel_model(
            float_to_uq8_8(v0), float_to_uq8_8(e), float_to_uq8_8(a_width), float_to_uq8_8(mr)
        )
        rtl_t.append(uq0_16_to_float(t_raw))
        
    ax.plot(e_vals, t_exact, label='Exact Rectangular Barrier Model', color='#003366', lw=2.2)
    ax.plot(e_vals, t_wkb, '--', label='WKB / Exponential Decay ($e^{-2\\kappa a}$)', color='#cc3300', lw=2.0)
    ax.plot(e_vals, rtl_t, ':', label='Hardware Fixed-Point RTL Model', color='#2ca02c', lw=2.4)
    
    ax.set_title('Transmission vs. Energy: Exact vs. WKB vs. FPGA Fixed-Point RTL ($V_0 = 3.5$ eV, $a = 1.0$ nm)',
                 fontsize=11, fontweight='bold', pad=10)
    ax.set_xlabel('Electron Kinetic Energy $E$ (eV)', fontsize=10, fontweight='bold')
    ax.set_ylabel('Transmission Probability $T$', fontsize=10, fontweight='bold')
    ax.set_ylim([0.0, 0.4])
    ax.grid(True, linestyle='--', linewidth=0.5, alpha=0.7)
    ax.legend(frameon=True, facecolor='white', framealpha=0.9, fontsize=9)
    plt.tight_layout()
    fig2_path = os.path.join(output_dir, 'fig2_exact_vs_wkb_vs_rtl.png')
    plt.savefig(fig2_path)
    plt.close()
    print(f"Generated: {fig2_path}")

    # --------------------------------------------------------------------------
    # FIGURE 3: Numerical Error Analysis (RTL Fixed-Point vs. Double-Precision WKB)
    # --------------------------------------------------------------------------
    fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(7, 5.2), dpi=300, sharex=True)
    v0 = 3.0
    a_width = 0.8
    mr = 1.0
    e_range = np.linspace(0.2, 2.9, 150)
    
    abs_errors = []
    rel_errors = []
    
    for e in e_range:
        t_ref = calc_transmission_wkb(v0, e, a_width, mr)
        t_raw, _, _ = rtl_quantum_tunnel_model(
            float_to_uq8_8(v0), float_to_uq8_8(e), float_to_uq8_8(a_width), float_to_uq8_8(mr)
        )
        t_rtl = uq0_16_to_float(t_raw)
        abs_err = abs(t_rtl - t_ref)
        abs_errors.append(abs_err)
        rel_err = (abs_err / t_ref) * 100.0 if t_ref > 1e-5 else 0.0
        rel_errors.append(rel_err)

    ax1.plot(e_range, abs_errors, color='#800020', lw=2.0)
    ax1.set_ylabel('Absolute Error $e_{abs}$', fontsize=9, fontweight='bold')
    ax1.set_title('Numerical Accuracy Evaluation: RTL Accelerator vs. Double-Precision Reference', 
                  fontsize=10, fontweight='bold')
    ax1.grid(True, linestyle='--', linewidth=0.5, alpha=0.7)
    
    ax2.plot(e_range, rel_errors, color='#006699', lw=2.0)
    ax2.set_xlabel('Electron Energy $E$ (eV) for $V_0 = 3.0$ eV, $a = 0.8$ nm', fontsize=9, fontweight='bold')
    ax2.set_ylabel('Relative Error (%)', fontsize=9, fontweight='bold')
    ax2.set_ylim([0.0, 5.0])
    ax2.grid(True, linestyle='--', linewidth=0.5, alpha=0.7)
    
    plt.tight_layout()
    fig3_path = os.path.join(output_dir, 'fig3_error_analysis.png')
    plt.savefig(fig3_path)
    plt.close()
    print(f"Generated: {fig3_path}")

if __name__ == "__main__":
    generate_report_plots("reports")
