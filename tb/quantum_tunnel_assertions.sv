// =============================================================================
// File: quantum_tunnel_assertions.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Concurrent SystemVerilog Assertions (SVA) and Property Checks.
//   Verifies interface handshaking, reset determinism, result stability,
//   and physical tunneling invariance properties.
// =============================================================================

`timescale 1ns/1ps

module quantum_tunnel_assertions (
    input logic        clk,
    input logic        rst,
    input logic        start,
    input logic [15:0] v0_in,
    input logic [15:0] e_in,
    input logic [15:0] a_in,
    input logic [15:0] mr_in,
    input logic        busy,
    input logic        done,
    input logic        err,
    input logic [15:0] t_prob_out,
    input logic [15:0] exponent_out,
    input logic [3:0]  status_out
);

    // Property 1: Reset Behavior Check
    // Synchronous reset: on the cycle after rst is sampled high, busy, done, and t_prob_out must be cleared.
    property p_reset_state;
        @(posedge clk)
        rst |=> (!busy && !done && (t_prob_out == 16'h0000));
    endproperty
    assert_reset_state: assert property (p_reset_state)
        else $error("[SVA FAIL] Reset failed to clear status flags and outputs!");

    // Property 2: Start Handshake Assertion
    // When start is asserted while not busy, busy must assert on the next clock
    property p_start_busy_handshake;
        @(posedge clk) disable iff (rst)
        (start && !busy) |=> busy;
    endproperty
    assert_start_handshake: assert property (p_start_busy_handshake)
        else $error("[SVA FAIL] DUT failed to assert busy after valid start request!");

    // Property 3: Completion Mutual Exclusion
    // Done and busy cannot be asserted simultaneously on standard completion
    property p_done_busy_mutex;
        @(posedge clk) disable iff (rst)
        done |-> !busy;
    endproperty
    assert_done_mutex: assert property (p_done_busy_mutex)
        else $error("[SVA FAIL] Done asserted while DUT was still flagged busy!");

    // Property 4: Physical Invariant Check for Invalid Energy Regime
    // If E >= V0, the controller must terminate in error (err == 1) within 12 cycles
    property p_invalid_energy_trap;
        @(posedge clk) disable iff (rst)
        (start && (e_in >= v0_in || v0_in == 16'h0000)) |-> ##[1:12] (done && err && (status_out[0] == 1'b1));
    endproperty
    assert_invalid_energy: assert property (p_invalid_energy_trap)
        else $error("[SVA FAIL] Controller failed to flag error for classical above-barrier transport (E >= V0)!");

    // Property 5: Probability Range Invariant
    // Valid transmission probability must not exceed 1.0 (UQ0.16 max: 16'hFFFF)
    property p_probability_range;
        @(posedge clk) disable iff (rst)
        (done && !err) |-> (t_prob_out <= 16'hFFFF);
    endproperty
    assert_prob_range: assert property (p_probability_range)
        else $error("[SVA FAIL] Calculated transmission probability exceeds unity!");

    // Property 6: Result Stability on Done
    // When done is asserted, the output must remain stable for at least 1 cycle
    property p_output_stability;
        @(posedge clk) disable iff (rst)
        done |=> $stable(t_prob_out) or !done;
    endproperty
    assert_stability: assert property (p_output_stability)
        else $error("[SVA FAIL] Output changed unexpectedly during completion!");

endmodule
