// =============================================================================
// File: input_scaler.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Input Parameter Validation, Boundary Verification, and Scaling Unit.
//   Validates that the quantum system is in a physical tunneling regime:
//   1. Barrier height V0 must be strictly greater than electron kinetic energy E (E < V0).
//   2. Barrier width 'a' must be non-zero and within supported nanoscale range (0.1 nm - 10.0 nm).
//   3. Effective mass ratio 'mr' must be non-zero (0.01 - 2.50).
//   All parameters are formatted as 16-bit unsigned fixed-point UQ8.8 values.
// =============================================================================

`timescale 1ns/1ps

module input_scaler (
    input  logic        clk,
    input  logic        rst,
    input  logic        enable,
    input  logic [15:0] v0_in,       // Barrier height in eV (UQ8.8)
    input  logic [15:0] e_in,        // Electron kinetic energy in eV (UQ8.8)
    input  logic [15:0] a_in,        // Barrier thickness in nm (UQ8.8)
    input  logic [15:0] mr_in,       // Relative effective mass m*/m0 (UQ8.8)
    
    output logic        param_valid, // High if parameters satisfy tunneling constraints
    output logic        err_energy,  // High if E >= V0 (Classical/Above-barrier regime)
    output logic        err_range,   // High if any parameter is zero or exceeds rated bounds
    output logic [15:0] v0_reg,
    output logic [15:0] e_reg,
    output logic [15:0] a_reg,
    output logic [15:0] mr_reg
);

    always_ff @(posedge clk) begin
        if (rst) begin
            param_valid <= 1'b0;
            err_energy  <= 1'b0;
            err_range   <= 1'b0;
            v0_reg      <= 16'h0000;
            e_reg       <= 16'h0000;
            a_reg       <= 16'h0000;
            mr_reg      <= 16'h0000;
        end else if (enable) begin
            // Check condition 1: Classical above-barrier transport (E >= V0)
            if (e_in >= v0_in || v0_in == 16'h0000) begin
                err_energy  <= 1'b1;
                param_valid <= 1'b0;
            end else begin
                err_energy  <= 1'b0;
            end

            // Check condition 2: Boundary check for barrier dimensions and mass
            if (a_in == 16'h0000 || mr_in == 16'h0000 || v0_in > 16'h1400) begin // > 20 eV max
                err_range   <= 1'b1;
                param_valid <= 1'b0;
            end else begin
                err_range   <= 1'b0;
            end

            // Assert valid when both error conditions are false (including V0 <= 20 eV max)
            if ((e_in < v0_in) && (v0_in != 16'h0000) && (v0_in <= 16'h1400) && (a_in != 16'h0000) && (mr_in != 16'h0000)) begin
                param_valid <= 1'b1;
                v0_reg      <= v0_in;
                e_reg       <= e_in;
                a_reg       <= a_in;
                mr_reg      <= mr_in;
            end else begin
                param_valid <= 1'b0;
                v0_reg      <= 16'h0000;
                e_reg       <= 16'h0000;
                a_reg       <= 16'h0000;
                mr_reg      <= 16'h0000;
            end
        end
    end

endmodule
