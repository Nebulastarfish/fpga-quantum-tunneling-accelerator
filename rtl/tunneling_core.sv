// =============================================================================
// File: tunneling_core.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Quantum Tunneling Datapath Arithmetic Core.
//   Orchestrates arithmetic operations:
//   1. Delta_E = V0 - E
//   2. P = (mr * Delta_E) >> 8
//   3. Fixed-point square root: sqrt_fixed (returns S = sqrt(P))
//   4. Exponent product: (S * a) >> 8
//   5. Dimensionless factor: xi = ((S * a) * C0_PRIME) >> 8
//      where C0_PRIME = 16'd2623 (10.24622 in UQ8.8)
//   6. Exponential unit: exp_approx (returns T = exp(-xi))
// =============================================================================

`timescale 1ns/1ps

module tunneling_core (
    input  logic        clk,
    input  logic        rst,
    
    // Control strobes
    input  logic        calc_diff_en,
    input  logic        start_sqrt,
    input  logic        calc_xi_en,
    input  logic        start_exp,
    
    // Scaled inputs (UQ8.8)
    input  logic [15:0] v0_val,
    input  logic [15:0] e_val,
    input  logic [15:0] a_val,
    input  logic [15:0] mr_val,
    
    // Status & Handshake outputs
    output logic        sqrt_busy,
    output logic        sqrt_done,
    output logic        exp_busy,
    output logic        exp_done,
    output logic        err_underflow,
    
    // Arithmetic results
    output logic [15:0] delta_e_out,   // UQ8.8
    output logic [15:0] p_prod_out,    // UQ8.8
    output logic [15:0] sqrt_res_out,  // UQ8.8
    output logic [15:0] xi_out,        // UQ8.8
    output logic [15:0] t_prob_out     // UQ0.16
);

    // Derived physical constant: 2 * C0 = 10.24622 nm^-1 * eV^-0.5
    // In UQ8.8 format: round(10.246224 * 256) = 2623 = 16'h0A3F
    localparam logic [15:0] C0_PRIME_FIXED = 16'd2623;

    logic [15:0] delta_e_reg;
    logic [31:0] p_mult_reg;
    logic [15:0] p_scaled_reg;
    logic [15:0] sqrt_val;
    logic [31:0] width_mult_reg;
    logic [15:0] width_scaled_reg;
    logic [31:0] xi_mult_reg;
    logic [15:0] xi_reg;

    assign delta_e_out  = delta_e_reg;
    assign p_prod_out   = p_scaled_reg;
    assign sqrt_res_out = sqrt_val;
    assign xi_out       = xi_reg;

    // Step 1 & 2: Delta E and Mass-Energy product (round-to-nearest UQ8.8)
    always_ff @(posedge clk) begin
        if (rst) begin
            delta_e_reg  <= 16'h0000;
            p_mult_reg   <= 32'd0;
            p_scaled_reg <= 16'h0000;
        end else if (calc_diff_en) begin
            logic [31:0] p_mult_comb;
            logic [31:0] p_round_comb;
            p_mult_comb  = mr_val * (v0_val - e_val);
            p_round_comb = (p_mult_comb + 32'd128) >> 8;
            delta_e_reg  <= v0_val - e_val;
            p_mult_reg   <= p_mult_comb;
            p_scaled_reg <= (p_round_comb > 32'h0000_FFFF) ? 16'hFFFF : p_round_comb[15:0];
        end
    end

    // Step 3: Instantiate Fixed-Point Square Root
    sqrt_fixed u_sqrt (
        .clk      (clk),
        .rst      (rst),
        .start    (start_sqrt),
        .p_in     (p_scaled_reg),
        .busy     (sqrt_busy),
        .done     (sqrt_done),
        .sqrt_out (sqrt_val)
    );

    // Step 4 & 5: Compute Tunneling Exponent xi = 2 * kappa * a (round-to-nearest UQ8.8)
    always_ff @(posedge clk) begin
        if (rst) begin
            width_mult_reg   <= 32'd0;
            width_scaled_reg <= 16'h0000;
            xi_mult_reg      <= 32'd0;
            xi_reg           <= 16'h0000;
        end else if (calc_xi_en) begin
            logic [31:0] w_mult_comb;
            logic [31:0] w_round_comb;
            logic [15:0] w_sat_comb;
            logic [31:0] xi_mult_comb;
            logic [31:0] xi_round_comb;
            w_mult_comb   = sqrt_val * a_val;
            w_round_comb  = (w_mult_comb + 32'd128) >> 8;
            w_sat_comb    = (w_round_comb > 32'h0000_FFFF) ? 16'hFFFF : w_round_comb[15:0];
            xi_mult_comb  = w_sat_comb * C0_PRIME_FIXED;
            xi_round_comb = (xi_mult_comb + 32'd128) >> 8;
            width_mult_reg   <= w_mult_comb;
            width_scaled_reg <= w_sat_comb;
            xi_mult_reg      <= xi_mult_comb;
            xi_reg           <= (xi_round_comb > 32'h0000_FFFF) ? 16'hFFFF : xi_round_comb[15:0];
        end
    end

    // Step 6: Instantiate Negative Exponential Approximation
    exp_approx u_exp (
        .clk           (clk),
        .rst           (rst),
        .start         (start_exp),
        .xi_in         (xi_reg),
        .busy          (exp_busy),
        .done          (exp_done),
        .err_underflow (err_underflow),
        .t_prob_out    (t_prob_out)
    );

endmodule
