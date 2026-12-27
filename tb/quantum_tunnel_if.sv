// =============================================================================
// File: quantum_tunnel_if.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   SystemVerilog Interface encapsulating input parameters, handshake signals,
//   output transmission probabilities, and clocking blocks for synchronous verification.
// =============================================================================

`timescale 1ns/1ps

interface quantum_tunnel_if (input logic clk);
    logic        rst;
    logic        start;
    
    // Model Inputs (UQ8.8 format)
    logic [15:0] v0_in;
    logic [15:0] e_in;
    logic [15:0] a_in;
    logic [15:0] mr_in;
    
    // Handshake & Output Results
    logic        busy;
    logic        done;
    logic        err;
    logic [15:0] t_prob_out;    // UQ0.16 format
    logic [15:0] exponent_out;  // UQ8.8 format
    logic [3:0]  status_out;

    // Driver Clocking Block
    clocking drv_cb @(posedge clk);
        default input #1 output #1;
        output start;
        output v0_in;
        output e_in;
        output a_in;
        output mr_in;
        input  busy;
        input  done;
        input  err;
    endclocking

    // Monitor Clocking Block
    clocking mon_cb @(posedge clk);
        default input #1 output #1;
        input start;
        input v0_in;
        input e_in;
        input a_in;
        input mr_in;
        input busy;
        input done;
        input err;
        input t_prob_out;
        input exponent_out;
        input status_out;
    endclocking

    // Modports
    modport DRV (clocking drv_cb, output rst);
    modport MON (clocking mon_cb, input clk, rst);
    modport DUT (
        input  clk, rst, start, v0_in, e_in, a_in, mr_in,
        output busy, done, err, t_prob_out, exponent_out, status_out
    );

endinterface
