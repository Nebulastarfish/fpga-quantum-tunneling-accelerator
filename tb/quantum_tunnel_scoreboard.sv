// =============================================================================
// File: quantum_tunnel_scoreboard.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Self-Checking Scoreboard for Quantum Tunneling Accelerator.
//   Maintains independent reference calculations, performs numerical tolerance
//   comparisons (|T_RTL - T_ref| <= epsilon), tracks error flags, and tabulates
//   verification results across testcase categories.
// =============================================================================

`timescale 1ns/1ps

class quantum_tunnel_scoreboard;
    // Transaction structure definition
    typedef struct {
        string       tc_type;
        bit [15:0]   v0;
        bit [15:0]   e;
        bit [15:0]   a;
        bit [15:0]   mr;
        bit [15:0]   act_t_prob;
        bit [15:0]   act_xi;
        bit [3:0]    act_status;
        bit          act_err;
        real         exp_t_prob;
        real         exp_xi;
        bit          exp_err;
        int          tc_id;
    } tunnel_trans_t;

    mailbox #(tunnel_trans_t) mon2sb;
    int n_tests;
    int pass_cnt;
    int fail_cnt;

    // Classification counters
    int nominal_cnt;
    int thin_barrier_cnt;
    int thick_barrier_cnt;
    int invalid_energy_cnt;
    int boundary_cnt;

    // Error statistics
    real max_abs_error;
    real sum_abs_error;
    real tolerance_limit;

    function new(mailbox #(tunnel_trans_t) mon2sb, int n);
        this.mon2sb             = mon2sb;
        this.n_tests            = n;
        this.pass_cnt           = 0;
        this.fail_cnt           = 0;
        this.nominal_cnt        = 0;
        this.thin_barrier_cnt   = 0;
        this.thick_barrier_cnt  = 0;
        this.invalid_energy_cnt = 0;
        this.boundary_cnt       = 0;
        this.max_abs_error      = 0.0;
        this.sum_abs_error      = 0.0;
        this.tolerance_limit    = 0.025; // 2.5% full-scale numerical tolerance
    endfunction

    // Independent double-precision golden model calculation
    function void calculate_golden_ref(ref tunnel_trans_t tr);
        real v0_real, e_real, a_real, mr_real;
        real delta_e, kappa, xi, t_val;
        real c0_const;

        v0_real = real'(tr.v0) / 256.0;
        e_real  = real'(tr.e)  / 256.0;
        a_real  = real'(tr.a)  / 256.0;
        mr_real = real'(tr.mr) / 256.0;

        c0_const = 5.123112; // nm^-1 * eV^-0.5

        if (e_real >= v0_real || v0_real <= 0.0 || v0_real > 20.0 || a_real <= 0.0 || mr_real <= 0.0) begin
            tr.exp_err    = 1'b1;
            tr.exp_xi     = 0.0;
            tr.exp_t_prob = 0.0;
        end else begin
            tr.exp_err = 1'b0;
            delta_e    = v0_real - e_real;
            kappa      = c0_const * $sqrt(mr_real * delta_e);
            xi         = 2.0 * kappa * a_real;
            tr.exp_xi  = xi;
            
            // WKB transmission T = exp(-xi)
            if (xi >= 16.0)
                tr.exp_t_prob = 0.0;
            else
                tr.exp_t_prob = $exp(-xi);
        end
    endfunction

    task run();
        tunnel_trans_t tr;
        real act_t_real, abs_err, rel_err;
        int display_limit;
        display_limit = 12;

        repeat(n_tests) begin
            mon2sb.get(tr);
            calculate_golden_ref(tr);

            act_t_real = real'(tr.act_t_prob) / 65536.0;

            // Update classification tally
            if (tr.tc_type == "THIN_BARRIER")
                thin_barrier_cnt++;
            else if (tr.tc_type == "THICK_BARRIER")
                thick_barrier_cnt++;
            else if (tr.tc_type == "INVALID_ENERGY")
                invalid_energy_cnt++;
            else if (tr.tc_type == "BOUNDARY")
                boundary_cnt++;
            else
                nominal_cnt++;

            // Evaluate Verification Condition
            if (tr.exp_err) begin
                // Negative test: verify error flag asserted
                if (tr.act_err === 1'b1) begin
                    pass_cnt++;
                    if (tr.tc_id <= display_limit) begin
                        $display("[TC #%02d PASS] Type=%-14s | V0=%.2feV E=%.2feV | Action=ERROR_TRAPPED (err=%b, status=0x%h)",
                                 tr.tc_id, tr.tc_type, real'(tr.v0)/256.0, real'(tr.e)/256.0, tr.act_err, tr.act_status);
                    end
                end else begin
                    fail_cnt++;
                    $display("ERROR [TC #%02d]: Expected Error Flag not asserted for invalid input! (err=%b)",
                             tr.tc_id, tr.act_err);
                end
            end else begin
                // Numerical comparison
                abs_err = (act_t_real >= tr.exp_t_prob) ? (act_t_real - tr.exp_t_prob) : (tr.exp_t_prob - act_t_real);
                rel_err = (tr.exp_t_prob > 1e-4) ? (abs_err / tr.exp_t_prob) * 100.0 : 0.0;

                sum_abs_error += abs_err;
                if (abs_err > max_abs_error)
                    max_abs_error = abs_err;

                if (abs_err <= tolerance_limit && (tr.act_err === 1'b0)) begin
                    pass_cnt++;
                    if (tr.tc_id <= display_limit) begin
                        $display("[TC #%02d PASS] Type=%-14s | In: V0=%.2feV E=%.2feV a=%.2fnm mr=%.2f | Ref=%.5f RTL=%.5f | Err=%.5f",
                                 tr.tc_id, tr.tc_type, real'(tr.v0)/256.0, real'(tr.e)/256.0, real'(tr.a)/256.0, real'(tr.mr)/256.0,
                                 tr.exp_t_prob, act_t_real, abs_err);
                    end
                end else begin
                    fail_cnt++;
                    $display("ERROR [TC #%02d]: Numerical Error Exceeded Tolerance! Ref=%.5f RTL=%.5f AbsErr=%.5f (Tol=%.4f)",
                             tr.tc_id, tr.exp_t_prob, act_t_real, abs_err, tolerance_limit);
                end
            end
        end
    endtask

    function void report();
        real mean_abs_err;
        mean_abs_err = (n_tests > invalid_energy_cnt) ? (sum_abs_error / real'(n_tests - invalid_energy_cnt)) : 0.0;

        $display("");
        $display("==========================================================================================");
        $display("  QUANTUM TUNNELING ACCELERATOR - VERIFICATION & NUMERICAL ACCURACY SUMMARY");
        $display("==========================================================================================");
        $display("  Testcase Distribution Breakdown :");
        $display("    Nominal Tunneling Scenarios       : %0d", nominal_cnt);
        $display("    Thin Barrier High-Transmission    : %0d", thin_barrier_cnt);
        $display("    Thick Barrier Deep-Tunneling      : %0d", thick_barrier_cnt);
        $display("    Invalid Energy Negative Tests     : %0d", invalid_energy_cnt);
        $display("    Boundary & Extreme Physical Cases : %0d", boundary_cnt);
        $display("------------------------------------------------------------------------------------------");
        $display("  Numerical Error Evaluation (vs. Double-Precision Floating-Point Model) :");
        $display("    Permitted Tolerance (Epsilon)     : %.4f (2.50%% full-scale)", tolerance_limit);
        $display("    Maximum Absolute Error (e_max)    : %.5f", max_abs_error);
        $display("    Mean Absolute Error (e_mean)      : %.5f", mean_abs_err);
        $display("------------------------------------------------------------------------------------------");
        $display("  FINAL VERIFICATION SCOREBOARD RESULTS :");
        $display("    TOTAL TESTCASES EVALUATED         : %0d", n_tests);
        $display("    TESTCASES PASSED                  : %0d", pass_cnt);
        $display("    TESTCASES FAILED                  : %0d", fail_cnt);
        $display("==========================================================================================");
    endfunction

endclass
