// =============================================================================
// File: quantum_tunnel_top.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Top-Level Synthesizable Module for the Quantum Tunneling Accelerator.
//   Integrates:
//     1. input_scaler: Parameter range validation & scaling
//     2. tunneling_core: Datapath arithmetic (V0 - E, Sqrt, Exponent, Exp)
//     3. controller_fsm: Sequential multi-stage state control
//     4. Synchronous output registers: t_prob_out, exponent_out, status_out
// =============================================================================

`timescale 1ns/1ps

module quantum_tunnel_top (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,
    
    // Model input parameters (UQ8.8 format)
    input  logic [15:0] v0_in,         // Barrier height in eV
    input  logic [15:0] e_in,          // Electron energy in eV
    input  logic [15:0] a_in,          // Barrier width in nm
    input  logic [15:0] mr_in,         // Relative effective mass (m*/m0)
    
    // Handshake control & status flags
    output logic        busy,
    output logic        done,
    output logic        err,
    
    // Output numerical results
    output logic [15:0] t_prob_out,    // Transmission probability (UQ0.16)
    output logic [15:0] exponent_out,  // Tunneling factor xi = 2*kappa*a (UQ8.8)
    output logic [3:0]  status_out     // [3]=Valid, [2]=RangeErr, [1]=Underflow, [0]=InvEnergy
);

    // Internal inter-module signals
    logic        scaler_en;
    logic        param_valid;
    logic        err_energy;
    logic        err_range;
    logic [15:0] v0_reg;
    logic [15:0] e_reg;
    logic [15:0] a_reg;
    logic [15:0] mr_reg;

    logic        calc_diff_en;
    logic        start_sqrt;
    logic        calc_xi_en;
    logic        start_exp;
    logic        latch_out_en;
    logic [3:0]  status_code;

    logic        sqrt_busy;
    logic        sqrt_done;
    logic        exp_busy;
    logic        exp_done;
    logic        err_underflow;

    logic [15:0] delta_e_out;
    logic [15:0] p_prod_out;
    logic [15:0] sqrt_res_out;
    logic [15:0] core_xi_out;
    logic [15:0] core_t_prob_out;

    logic [15:0] t_prob_reg;
    logic [15:0] exponent_reg;
    logic [3:0]  status_reg;

    assign t_prob_out   = err ? 16'h0000 : t_prob_reg;
    assign exponent_out = err ? 16'h0000 : exponent_reg;
    assign status_out   = err ? status_code : status_reg;

    // 1. Input Parameter Scaler & Range Validator
    input_scaler u_scaler (
        .clk         (clk),
        .rst         (rst),
        .enable      (scaler_en),
        .v0_in       (v0_in),
        .e_in        (e_in),
        .a_in        (a_in),
        .mr_in       (mr_in),
        .param_valid (param_valid),
        .err_energy  (err_energy),
        .err_range   (err_range),
        .v0_reg      (v0_reg),
        .e_reg       (e_reg),
        .a_reg       (a_reg),
        .mr_reg      (mr_reg)
    );

    // 2. Multi-Stage Controller FSM
    controller_fsm u_fsm (
        .clk           (clk),
        .rst           (rst),
        .start         (start),
        .param_valid   (param_valid),
        .err_energy    (err_energy),
        .err_range     (err_range),
        .sqrt_done     (sqrt_done),
        .exp_done      (exp_done),
        .err_underflow (err_underflow),
        .busy          (busy),
        .done          (done),
        .err           (err),
        .scaler_en     (scaler_en),
        .calc_diff_en  (calc_diff_en),
        .start_sqrt    (start_sqrt),
        .calc_xi_en    (calc_xi_en),
        .start_exp     (start_exp),
        .latch_out_en  (latch_out_en),
        .status_code   (status_code)
    );

    // 3. Arithmetic Datapath Core
    tunneling_core u_core (
        .clk           (clk),
        .rst           (rst),
        .calc_diff_en  (calc_diff_en),
        .start_sqrt    (start_sqrt),
        .calc_xi_en    (calc_xi_en),
        .start_exp     (start_exp),
        .v0_val        (v0_reg),
        .e_val         (e_reg),
        .a_val         (a_reg),
        .mr_val        (mr_reg),
        .sqrt_busy     (sqrt_busy),
        .sqrt_done     (sqrt_done),
        .exp_busy      (exp_busy),
        .exp_done      (exp_done),
        .err_underflow (err_underflow),
        .delta_e_out   (delta_e_out),
        .p_prod_out    (p_prod_out),
        .sqrt_res_out  (sqrt_res_out),
        .xi_out        (core_xi_out),
        .t_prob_out    (core_t_prob_out)
    );

    // 4. Synchronous Output Registers
    always_ff @(posedge clk) begin
        if (rst) begin
            t_prob_reg   <= 16'h0000;
            exponent_reg <= 16'h0000;
            status_reg   <= 4'h0;
        end else if (latch_out_en) begin
            t_prob_reg   <= core_t_prob_out;
            exponent_reg <= core_xi_out;
            status_reg   <= status_code;
        end else if (err) begin
            t_prob_reg   <= 16'h0000;
            exponent_reg <= 16'h0000;
            status_reg   <= status_code;
        end
    end

endmodule
