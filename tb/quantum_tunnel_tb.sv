// =============================================================================
// File: quantum_tunnel_tb.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Top-Level SystemVerilog Verification Testbench (tb_top).
//   Instantiates:
//     - Physical interface: quantum_tunnel_if
//     - Design Under Test: quantum_tunnel_top
//     - Concurrent Assertions: quantum_tunnel_assertions
//     - Layered OOP Environment: quantum_environment
//   Dumps VCD simulation waveforms and executes 100 randomized verification packets.
// =============================================================================

`timescale 1ns/1ps

`include "quantum_tunnel_if.sv"
`include "quantum_tunnel_scoreboard.sv"
`include "quantum_tunnel_test.sv"
`include "quantum_tunnel_assertions.sv"

module quantum_tunnel_tb;
    parameter int NUM_TESTS = 100;
    logic clk;

    // 100 MHz Clock Generator (Period = 10 ns)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Interface Instantiation
    quantum_tunnel_if intf(clk);

    // Design Under Test (DUT) Instantiation
    quantum_tunnel_top dut (
        .clk          (intf.clk),
        .rst          (intf.rst),
        .start        (intf.start),
        .v0_in        (intf.v0_in),
        .e_in         (intf.e_in),
        .a_in         (intf.a_in),
        .mr_in        (intf.mr_in),
        .busy         (intf.busy),
        .done         (intf.done),
        .err          (intf.err),
        .t_prob_out   (intf.t_prob_out),
        .exponent_out (intf.exponent_out),
        .status_out   (intf.status_out)
    );

    // Concurrent Assertions Instantiation
    quantum_tunnel_assertions u_sva (
        .clk          (intf.clk),
        .rst          (intf.rst),
        .start        (intf.start),
        .v0_in        (intf.v0_in),
        .e_in         (intf.e_in),
        .a_in         (intf.a_in),
        .mr_in        (intf.mr_in),
        .busy         (intf.busy),
        .done         (intf.done),
        .err          (intf.err),
        .t_prob_out   (intf.t_prob_out),
        .exponent_out (intf.exponent_out),
        .status_out   (intf.status_out)
    );

    // Testbench Environment Handle
    quantum_environment env;

    // Simulation Execution Block
    initial begin
        // Waveform Dump Configuration
        $dumpfile("quantum_tunnel_waveform.vcd");
        $dumpvars(0, quantum_tunnel_tb);

        // Power-On Reset Sequence
        intf.rst   = 1'b1;
        intf.start = 1'b0;
        intf.v0_in = 16'h0000;
        intf.e_in  = 16'h0000;
        intf.a_in  = 16'h0000;
        intf.mr_in = 16'h0000;

        repeat (4) @(posedge clk);
        #1;
        intf.rst = 1'b0;

        $display("------------------------------------------------------------------------------------------");
        $display("Starting SystemVerilog OOP Verification for Quantum Tunneling Accelerator...");
        $display("Simulation Snapshot: AMD Xilinx Vivado XSim / SystemVerilog IEEE Std 1800-2017");
        $display("Number of Randomized Transactions to Evaluate: %0d", NUM_TESTS);
        $display("------------------------------------------------------------------------------------------");

        // Construct & Execute Layered OOP Test Environment
        env = new(intf, NUM_TESTS);
        env.run();

        // Print Final Scoreboard Report
        env.report();

        #20;
        $display("Verification Complete. $finish called at time : %0t", $time);
        $finish;
    end

endmodule
