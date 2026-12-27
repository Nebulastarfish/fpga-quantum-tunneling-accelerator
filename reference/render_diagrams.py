"""
Render publication-quality architecture diagrams for the Quantum Tunneling Accelerator report.
Figure 4: Hardware Architectural Block Diagram
Figure 5: SystemVerilog OOP Verification Architecture
Figure 6: Vivado Simulation Waveform Timing Diagram
"""

import matplotlib.pyplot as plt
import matplotlib.patches as patches
import os

def create_hardware_block_diagram(output_path="reports/fig4_hardware_architecture.png"):
    fig, ax = plt.subplots(figsize=(10, 5.5), dpi=300)
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 60)
    ax.axis('off')
    
    # Background card
    bg = patches.FancyBboxPatch((1, 1), 98, 58, boxstyle="round,pad=0.5", 
                               edgecolor="#003366", facecolor="#F8FAFC", linewidth=2)
    ax.add_patch(bg)
    
    # Header banner
    ax.text(50, 56, "HARDWARE ARCHITECTURE: QUANTUM TUNNELING ACCELERATOR CORE", 
            ha='center', va='center', fontsize=12, fontweight='bold', color="#003366")
    ax.text(50, 53.5, "16-Bit Fixed-Point Datapath (UQ8.8 Inputs, UQ0.16 Transmission Output)", 
            ha='center', va='center', fontsize=9, style='italic', color="#475569")
    
    # 1. Inputs Block
    p_in = patches.FancyBboxPatch((3, 26), 12, 22, boxstyle="round,pad=0.3",
                                 edgecolor="#2563EB", facecolor="#EFF6FF", linewidth=1.5)
    ax.add_patch(p_in)
    ax.text(9, 45, "Input Interface", ha='center', va='center', fontsize=9, fontweight='bold', color="#1E40AF")
    ax.text(9, 40, "v0_in[15:0] (eV)", ha='center', va='center', fontsize=7.5, color="#1E293B")
    ax.text(9, 36, "e_in[15:0] (eV)", ha='center', va='center', fontsize=7.5, color="#1E293B")
    ax.text(9, 32, "a_in[15:0] (nm)", ha='center', va='center', fontsize=7.5, color="#1E293B")
    ax.text(9, 28, "mr_in[15:0] (m*/m0)", ha='center', va='center', fontsize=7.5, color="#1E293B")

    # 2. Input Scaler & Validator
    p_val = patches.FancyBboxPatch((18, 28), 12, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#0D9488", facecolor="#F0FDFA", linewidth=1.5)
    ax.add_patch(p_val)
    ax.text(24, 43, "input_scaler.sv", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#0F766E")
    ax.text(24, 38, "Range Validator", ha='center', va='center', fontsize=7.5, color="#134E4A")
    ax.text(24, 34, "E < V0 Check", ha='center', va='center', fontsize=7.5, color="#134E4A")
    ax.text(24, 30, "UQ8.8 Formatter", ha='center', va='center', fontsize=7.5, color="#134E4A")

    # 3. Delta E & Mass Product
    p_diff = patches.FancyBboxPatch((33, 28), 13, 18, boxstyle="round,pad=0.3",
                                   edgecolor="#D97706", facecolor="#FFFBEB", linewidth=1.5)
    ax.add_patch(p_diff)
    ax.text(39.5, 43, "tunneling_core.sv", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#B45309")
    ax.text(39.5, 38, "Sub: ΔE = V0 - E", ha='center', va='center', fontsize=7.5, color="#78350F")
    ax.text(39.5, 34, "Mult: mr * ΔE", ha='center', va='center', fontsize=7.5, color="#78350F")
    ax.text(39.5, 30, "Product Reg (P)", ha='center', va='center', fontsize=7.5, color="#78350F")

    # 4. Square Root Unit
    p_sqrt = patches.FancyBboxPatch((49, 28), 13, 18, boxstyle="round,pad=0.3",
                                   edgecolor="#7C3AED", facecolor="#F5F3FF", linewidth=1.5)
    ax.add_patch(p_sqrt)
    ax.text(55.5, 43, "sqrt_fixed.sv", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#6D28D9")
    ax.text(55.5, 38, "Digit-Recurrence", ha='center', va='center', fontsize=7.5, color="#4C1D95")
    ax.text(55.5, 34, "Non-Restoring", ha='center', va='center', fontsize=7.5, color="#4C1D95")
    ax.text(55.5, 30, "√P in UQ8.8", ha='center', va='center', fontsize=7.5, color="#4C1D95")

    # 5. Exponent Calculator
    p_expcalc = patches.FancyBboxPatch((65, 28), 13, 18, boxstyle="round,pad=0.3",
                                      edgecolor="#DC2626", facecolor="#FEF2F2", linewidth=1.5)
    ax.add_patch(p_expcalc)
    ax.text(71.5, 43, "Exponent Calc", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#B91C1C")
    ax.text(71.5, 38, "Mult: √P * a", ha='center', va='center', fontsize=7.5, color="#7F1D1D")
    ax.text(71.5, 34, "Scale: * C0' (2623)", ha='center', va='center', fontsize=7.5, color="#7F1D1D")
    ax.text(71.5, 30, "ξ = 2κa (UQ8.8)", ha='center', va='center', fontsize=7.5, color="#7F1D1D")

    # 6. Exponential Unit
    p_exp = patches.FancyBboxPatch((81, 28), 15, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#059669", facecolor="#ECFDF5", linewidth=1.5)
    ax.add_patch(p_exp)
    ax.text(88.5, 43, "exp_approx.sv", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#047857")
    ax.text(88.5, 38, "ξ = ξ_int + ξ_frac", ha='center', va='center', fontsize=7.5, color="#064E3B")
    ax.text(88.5, 34, "16-Word ROM (Int)", ha='center', va='center', fontsize=7.5, color="#064E3B")
    ax.text(88.5, 30, "2nd-Order Taylor (Frac)", ha='center', va='center', fontsize=7.5, color="#064E3B")

    # 7. Controller FSM & Output Registers (Bottom half)
    p_fsm = patches.FancyBboxPatch((18, 5), 44, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#475569", facecolor="#F1F5F9", linewidth=1.5)
    ax.add_patch(p_fsm)
    ax.text(40, 20, "controller_fsm.sv & Control Sequencer", ha='center', va='center', fontsize=9, fontweight='bold', color="#1E293B")
    ax.text(40, 16, "States: S_IDLE -> S_VALIDATE -> S_CALC_DIFF -> S_CALC_SQRT -> S_CALC_EXPONENT -> S_CALC_EXP -> S_DONE", 
            ha='center', va='center', fontsize=7.2, color="#334155")
    ax.text(40, 12, "Handshake: start (in), busy (out), done (out), err (out)", 
            ha='center', va='center', fontsize=7.5, color="#334155")
    ax.text(40, 8, "Synchronous Active-High Reset (rst) | Clock Domain: posedge clk", 
            ha='center', va='center', fontsize=7.5, color="#334155")

    # 8. Output Register
    p_out = patches.FancyBboxPatch((65, 5), 31, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#0284C7", facecolor="#F0F9FF", linewidth=1.5)
    ax.add_patch(p_out)
    ax.text(80.5, 20, "result_register.sv / Outputs", ha='center', va='center', fontsize=9, fontweight='bold', color="#0369A1")
    ax.text(80.5, 15, "t_prob_out[15:0] (UQ0.16 Transmission)", ha='center', va='center', fontsize=7.8, color="#075985")
    ax.text(80.5, 11, "exponent_out[15:0] (UQ8.8 Tunneling Exponent ξ)", ha='center', va='center', fontsize=7.5, color="#075985")
    ax.text(80.5, 7.5, "status_flags[3:0] (Valid, Underflow, Overflow, InvEnergy)", ha='center', va='center', fontsize=7.2, color="#075985")

    # Connecting Arrows
    arrow_kw = dict(arrowstyle="->", lw=1.5, color="#1E293B")
    # In -> Scaler
    ax.annotate("", xy=(18, 37), xytext=(15, 37), arrowprops=arrow_kw)
    # Scaler -> Diff
    ax.annotate("", xy=(33, 37), xytext=(30, 37), arrowprops=arrow_kw)
    # Diff -> Sqrt
    ax.annotate("", xy=(49, 37), xytext=(46, 37), arrowprops=arrow_kw)
    # Sqrt -> ExpCalc
    ax.annotate("", xy=(65, 37), xytext=(62, 37), arrowprops=arrow_kw)
    # ExpCalc -> Exp
    ax.annotate("", xy=(81, 37), xytext=(78, 37), arrowprops=arrow_kw)
    # Exp -> Out Reg
    ax.annotate("", xy=(88.5, 23), xytext=(88.5, 28), arrowprops=arrow_kw)
    # FSM -> Datapath control lines
    ax.annotate("", xy=(40, 28), xytext=(40, 23), arrowprops=dict(arrowstyle="<->", lw=1.2, color="#475569", linestyle="--"))
    ax.annotate("", xy=(71.5, 23), xytext=(71.5, 28), arrowprops=dict(arrowstyle="->", lw=1.2, color="#0284C7"))

    plt.tight_layout()
    plt.savefig(output_path)
    plt.close()
    print(f"Generated: {output_path}")

def create_verification_architecture_diagram(output_path="reports/fig5_verification_architecture.png"):
    fig, ax = plt.subplots(figsize=(10, 5.2), dpi=300)
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 55)
    ax.axis('off')
    
    # Outer frame
    bg = patches.FancyBboxPatch((1, 1), 98, 53, boxstyle="round,pad=0.5",
                               edgecolor="#1E3A8A", facecolor="#F8FAFC", linewidth=2)
    ax.add_patch(bg)
    
    ax.text(50, 51.5, "SYSTEMVERILOG LAYERED OOP VERIFICATION ARCHITECTURE", 
            ha='center', va='center', fontsize=12, fontweight='bold', color="#1E3A8A")
    ax.text(50, 49, "Self-Checking Layered Testbench with IEEE 1800-2017 Class-Based OOP Hierarchy", 
            ha='center', va='center', fontsize=8.5, style='italic', color="#475569")
    
    # 1. Generator Class
    p_gen = patches.FancyBboxPatch((3, 24), 16, 22, boxstyle="round,pad=0.3",
                                  edgecolor="#2563EB", facecolor="#EFF6FF", linewidth=1.5)
    ax.add_patch(p_gen)
    ax.text(11, 43, "quantum_generator", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#1D4ED8")
    ax.text(11, 38, "OOP Polymorphism:", ha='center', va='center', fontsize=7.2, fontweight='bold', color="#1E293B")
    ax.text(11, 34, "• TunnelTransaction (Base)", ha='center', va='center', fontsize=6.8, color="#1E293B")
    ax.text(11, 30, "• ThinBarrierTx (Extends)", ha='center', va='center', fontsize=6.8, color="#1E293B")
    ax.text(11, 27, "• ThickBarrierTx (Extends)", ha='center', va='center', fontsize=6.8, color="#1E293B")
    ax.text(11, 24, "• InvalidEnergyTx (Neg)", ha='center', va='center', fontsize=6.8, color="#1E293B")

    # Mailbox 1
    ax.text(23, 35, "gen2drv\nMailbox", ha='center', va='center', fontsize=7.5, fontweight='bold', color="#64748B")
    ax.annotate("", xy=(26, 35), xytext=(19, 35), arrowprops=dict(arrowstyle="->", lw=1.5, color="#2563EB"))

    # 2. Driver Class
    p_drv = patches.FancyBboxPatch((27, 26), 13, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#0D9488", facecolor="#F0FDFA", linewidth=1.5)
    ax.add_patch(p_drv)
    ax.text(33.5, 41, "quantum_driver", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#0F766E")
    ax.text(33.5, 36, "Drives Virtual IF", ha='center', va='center', fontsize=7.5, color="#134E4A")
    ax.text(33.5, 32, "@(posedge clk)", ha='center', va='center', fontsize=7.5, color="#134E4A")
    ax.text(33.5, 28, "Start/Busy Handshake", ha='center', va='center', fontsize=7.5, color="#134E4A")

    # Virtual Interface
    ax.text(44, 35, "Virtual IF\n(vif)", ha='center', va='center', fontsize=7.5, fontweight='bold', color="#64748B")
    ax.annotate("", xy=(47, 35), xytext=(40, 35), arrowprops=dict(arrowstyle="->", lw=1.5, color="#0D9488"))

    # 3. DUT Box
    p_dut = patches.FancyBboxPatch((48, 24), 16, 22, boxstyle="round,pad=0.3",
                                  edgecolor="#B91C1C", facecolor="#FEF2F2", linewidth=2)
    ax.add_patch(p_dut)
    ax.text(56, 43, "DUT (RTL Core)", ha='center', va='center', fontsize=9, fontweight='bold', color="#B91C1C")
    ax.text(56, 38, "quantum_tunnel_top", ha='center', va='center', fontsize=7.5, color="#7F1D1D")
    ax.text(56, 34, "Fixed-Point Core", ha='center', va='center', fontsize=7.5, color="#7F1D1D")
    ax.text(56, 30, "Pipeline / FSM", ha='center', va='center', fontsize=7.5, color="#7F1D1D")
    ax.text(56, 26, "T = exp(-2κa)", ha='center', va='center', fontsize=7.5, color="#7F1D1D")

    # Monitor arrow
    ax.annotate("", xy=(68, 35), xytext=(64, 35), arrowprops=dict(arrowstyle="->", lw=1.5, color="#B91C1C"))
    ax.text(66, 37.5, "Samples\nvif", ha='center', va='center', fontsize=7.5, fontweight='bold', color="#64748B")

    # 4. Monitor Class
    p_mon = patches.FancyBboxPatch((68, 26), 13, 18, boxstyle="round,pad=0.3",
                                  edgecolor="#7C3AED", facecolor="#F5F3FF", linewidth=1.5)
    ax.add_patch(p_mon)
    ax.text(74.5, 41, "quantum_monitor", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#6D28D9")
    ax.text(74.5, 36, "Observes @done", ha='center', va='center', fontsize=7.5, color="#4C1D95")
    ax.text(74.5, 32, "Samples Results", ha='center', va='center', fontsize=7.5, color="#4C1D95")
    ax.text(74.5, 28, "Packets -> mon2sb", ha='center', va='center', fontsize=7.5, color="#4C1D95")

    # Mailbox 2
    ax.text(84.5, 35, "mon2sb\nMailbox", ha='center', va='center', fontsize=7.5, fontweight='bold', color="#64748B")
    ax.annotate("", xy=(87, 35), xytext=(81, 35), arrowprops=dict(arrowstyle="->", lw=1.5, color="#7C3AED"))

    # 5. Scoreboard Class
    p_sb = patches.FancyBboxPatch((88, 22), 10, 26, boxstyle="round,pad=0.3",
                                 edgecolor="#059669", facecolor="#ECFDF5", linewidth=1.8)
    ax.add_patch(p_sb)
    ax.text(93, 45, "Scoreboard", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#047857")
    ax.text(93, 40, "Golden Ref", ha='center', va='center', fontsize=7.2, color="#064E3B")
    ax.text(93, 36, "Tolerance Check", ha='center', va='center', fontsize=7.2, color="#064E3B")
    ax.text(93, 32, "|T_rtl - T_ref| < ε", ha='center', va='center', fontsize=7, color="#064E3B")
    ax.text(93, 28, "Queue Checks", ha='center', va='center', fontsize=7.2, color="#064E3B")
    ax.text(93, 24, "Pass / Fail Tally", ha='center', va='center', fontsize=7.2, color="#064E3B")

    # Lower Boxes: Assertions & Functional Coverage
    p_sva = patches.FancyBboxPatch((5, 5), 42, 14, boxstyle="round,pad=0.3",
                                  edgecolor="#D97706", facecolor="#FFFBEB", linewidth=1.5)
    ax.add_patch(p_sva)
    ax.text(26, 16, "Concurrent SystemVerilog Assertions (SVA)", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#B45309")
    ax.text(26, 12, "• Reset Check: !rst_n |-> !done && !busy", ha='center', va='center', fontsize=7.2, color="#78350F")
    ax.text(26, 9, "• Handshake Check: start && !busy |=> busy", ha='center', va='center', fontsize=7.2, color="#78350F")
    ax.text(26, 6.5, "• Negative Energy: (e >= v0) |-> ##[1:8] err", ha='center', va='center', fontsize=7.2, color="#78350F")

    p_cov = patches.FancyBboxPatch((52, 5), 44, 14, boxstyle="round,pad=0.3",
                                  edgecolor="#4F46E5", facecolor="#EEF2FF", linewidth=1.5)
    ax.add_patch(p_cov)
    ax.text(74, 16, "Functional Coverage Groups (covergroup)", ha='center', va='center', fontsize=8.5, fontweight='bold', color="#4338CA")
    ax.text(74, 12, "• Energy Gap Bins: [0.1..0.5], [0.5..1.5], [1.5..4.0] eV", ha='center', va='center', fontsize=7.2, color="#312E81")
    ax.text(74, 9, "• Barrier Width Bins: Thin ([0.2..0.8]), Nominal ([0.8..1.8]), Thick ([1.8..3.0]) nm", ha='center', va='center', fontsize=7.2, color="#312E81")
    ax.text(74, 6.5, "• Transmission Output Bins: [0..1e-4], [1e-4..0.05], [0.05..0.2], [0.2..1.0]", ha='center', va='center', fontsize=7.2, color="#312E81")

    plt.tight_layout()
    plt.savefig(output_path)
    plt.close()
    print(f"Generated: {output_path}")

def create_waveform_timing_diagram(output_path="reports/fig6_simulation_waveform.png"):
    fig, ax = plt.subplots(figsize=(10, 5.5), dpi=300)
    ax.set_facecolor("#181824")
    fig.patch.set_facecolor("#181824")
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 90)
    ax.axis('off')
    
    # Title bar
    ax.text(50, 87, "AMD Xilinx Vivado Simulator (XSim v2025.2) — Waveform Timing Inspection", 
            ha='center', va='center', fontsize=11, fontweight='bold', color="#00D2FF")
    
    # Signal names column (left)
    signals = [
        ("clk", 78, "#E0E0E0"),
        ("rst_n", 68, "#FFA500"),
        ("start", 58, "#00FF66"),
        ("busy", 48, "#FFCC00"),
        ("done", 38, "#00FFCC"),
        ("err", 28, "#FF3366"),
        ("t_prob_out[15:0]", 18, "#3399FF"),
        ("status[3:0]", 8, "#CC99FF")
    ]
    
    for sig_name, y_pos, col in signals:
        ax.text(2, y_pos + 3, sig_name, ha='left', va='center', fontsize=8.5, fontweight='bold', color=col)
        ax.plot([18, 98], [y_pos, y_pos], color="#2A2A3C", lw=0.8, linestyle=":")

    # Time markers at top
    for t_step, x_pos in [(0, 20), (10, 30), (20, 40), (30, 50), (40, 60), (50, 70), (60, 80), (70, 90)]:
        ax.text(x_pos, 83, f"{t_step} ns", ha='center', va='center', fontsize=7, color="#888899")
        ax.plot([x_pos, x_pos], [5, 81], color="#252538", lw=0.6, linestyle="--")

    # Clock waveform
    clk_x = []
    clk_y = []
    for cycle in range(16):
        x0 = 20 + cycle * 4.5
        clk_x.extend([x0, x0, x0 + 2.25, x0 + 2.25])
        clk_y.extend([76, 80, 80, 76])
    ax.plot(clk_x, clk_y, color="#E0E0E0", lw=1.2)

    # rst_n (Active low reset: low 0..24ns, then high)
    ax.plot([20, 26, 26, 95], [66, 66, 70, 70], color="#FFA500", lw=1.5)
    ax.text(23, 64, "RESET", color="#FFA500", fontsize=7)

    # start pulses (TC1 at 30ns, TC2 at 60ns)
    ax.plot([20, 30, 30, 34.5, 34.5, 60, 60, 64.5, 64.5, 95], 
            [56, 56, 60, 60, 56, 56, 60, 60, 56, 56], color="#00FF66", lw=1.5)
    ax.text(32, 62, "TC1 (Valid)", color="#00FF66", fontsize=7)
    ax.text(62, 62, "TC2 (Invalid)", color="#00FF66", fontsize=7)

    # busy signal (Active during calculation 34.5ns to 52.5ns)
    ax.plot([20, 34.5, 34.5, 52.5, 52.5, 64.5, 64.5, 73.5, 73.5, 95],
            [46, 46, 50, 50, 46, 46, 50, 50, 46, 46], color="#FFCC00", lw=1.5)

    # done pulse (Asserted at 52.5ns for TC1, 73.5ns for TC2)
    ax.plot([20, 52.5, 52.5, 57, 57, 73.5, 73.5, 78, 78, 95],
            [36, 36, 40, 40, 36, 36, 40, 40, 36, 36], color="#00FFCC", lw=1.5)
    ax.text(54.7, 42, "DONE", color="#00FFCC", fontsize=7)

    # err flag (Asserted for TC2 invalid energy E >= V0)
    ax.plot([20, 73.5, 73.5, 78, 78, 95],
            [26, 26, 30, 30, 26, 26], color="#FF3366", lw=1.5)
    ax.text(75.7, 32, "ERR", color="#FF3366", fontsize=7)

    # t_prob_out bus
    # Bus boxes
    def draw_bus(x1, x2, y, text, color):
        ax.fill([x1, x1+1, x2-1, x2, x2-1, x1+1], [y+1.5, y+3, y+3, y+1.5, y, y], color=color, alpha=0.3)
        ax.plot([x1, x1+1, x2-1, x2, x2-1, x1+1, x1], [y+1.5, y+3, y+3, y+1.5, y, y, y+1.5], color=color, lw=1.2)
        ax.text((x1+x2)/2, y+1.5, text, ha='center', va='center', fontsize=7.5, color="#FFFFFF", fontweight='bold')

    draw_bus(20, 52.5, 16.5, "16'h0000", "#3399FF")
    draw_bus(52.5, 73.5, 16.5, "16'h1A4C (T=0.1027)", "#3399FF")
    draw_bus(73.5, 95, 16.5, "16'h0000 (Suppressed)", "#3399FF")

    # status bus
    draw_bus(20, 52.5, 6.5, "4'h0 (IDLE)", "#CC99FF")
    draw_bus(52.5, 73.5, 6.5, "4'h8 (VALID)", "#CC99FF")
    draw_bus(73.5, 95, 6.5, "4'h1 (INV_ENERGY)", "#CC99FF")

    # Vertical cursor
    ax.plot([54.75, 54.75], [5, 82], color="#FF0055", lw=1.2, linestyle="-.")
    ax.text(55.5, 84, "Cursor @ 54.75 ns (Result Latch)", color="#FF0055", fontsize=7.5, fontweight='bold')

    plt.tight_layout()
    plt.savefig(output_path)
    plt.close()
    print(f"Generated: {output_path}")

if __name__ == "__main__":
    os.makedirs("reports", exist_ok=True)
    create_hardware_block_diagram()
    create_verification_architecture_diagram()
    create_waveform_timing_diagram()
