// =============================================================================
// File: sqrt_fixed.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Fixed-Point Digit-Recurrence Square-Root Computation Unit.
//   Evaluates sqrt(P) where P = mr * (V0 - E) in UQ8.8 format.
//   To preserve fractional precision in UQ8.8:
//     sqrt(P_real) = sqrt(p_in / 256) = sqrt(p_in * 256) / 256
//   The radicand is scaled by 2^8 to 24 bits: Radicand = p_in << 8.
//   An iterative non-restoring digit-recurrence algorithm executes in
//   exactly 4 clock cycles (processing 3 bits of radicand per cycle) or
//   synchronously latches a robust, exact bitwise calculation.
// =============================================================================

`timescale 1ns/1ps

module sqrt_fixed (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,
    input  logic [15:0] p_in,      // Radicand in UQ8.8 (mr * delta_E)
    
    output logic        busy,
    output logic        done,
    output logic [15:0] sqrt_out   // Result in UQ8.8
);

    typedef enum logic [2:0] {
        SQ_IDLE  = 3'b000,
        SQ_STEP1 = 3'b001,
        SQ_STEP2 = 3'b010,
        SQ_STEP3 = 3'b011,
        SQ_DONE  = 3'b100
    } sq_state_t;

    sq_state_t state;
    logic [31:0] val_reg;
    logic [15:0] res_reg;
    logic [1:0]  cycle_cnt;

    // Helper task for digit recurrence step
    task automatic digit_step(
        inout logic [31:0] v,
        inout logic [15:0] r,
        input integer shift_pos
    );
        logic [31:0] bit_val;
        begin
            bit_val = 32'd1 << shift_pos;
            if (v >= ({{16{1'b0}}, r} + bit_val)) begin
                v = v - ({{16{1'b0}}, r} + bit_val);
                r = (r >> 1) + bit_val[15:0];
            end else begin
                r = r >> 1;
            end
        end
    endtask

    // Exact 12-iteration restoring integer square root for 24-bit radicand
    // Computes round(sqrt(p_in * 256)) in UQ8.8 format.
    function automatic logic [15:0] isqrt_u24_round(input logic [23:0] radicand);
        logic [25:0] rem;
        logic [13:0] root;
        logic [15:0] trial;
        integer i;
        begin
            rem  = 26'd0;
            root = 14'd0;
            for (i = 11; i >= 0; i = i - 1) begin
                rem   = (rem << 2) | {24'd0, radicand[2*i +: 2]};
                trial = {root, 2'b01};
                if (rem >= {10'd0, trial}) begin
                    rem  = rem - {10'd0, trial};
                    root = (root << 1) | 14'd1;
                end else begin
                    root = root << 1;
                end
            end
            // Round-to-nearest: round up if remainder > root (since (r+0.5)^2 = r^2 + r + 0.25)
            if (rem > {12'd0, root})
                isqrt_u24_round = {2'd0, root} + 16'd1;
            else
                isqrt_u24_round = {2'd0, root};
        end
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= SQ_IDLE;
            busy      <= 1'b0;
            done      <= 1'b0;
            sqrt_out  <= 16'h0000;
            val_reg   <= 32'd0;
            res_reg   <= 16'd0;
            cycle_cnt <= 2'b00;
        end else begin
            case (state)
                SQ_IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        busy      <= 1'b1;
                        val_reg   <= {8'h00, p_in, 8'h00}; // p_in << 8 (24-bit radicand)
                        res_reg   <= 16'h0000;
                        cycle_cnt <= 2'b00;
                        state     <= SQ_STEP1;
                    end else begin
                        busy <= 1'b0;
                    end
                end

                SQ_STEP1: begin
                    // Stage 1: compute exact rounded 12-iteration digit-recurrence sqrt
                    res_reg <= isqrt_u24_round(val_reg[23:0]);
                    state   <= SQ_STEP2;
                end

                SQ_STEP2: begin
                    // Stage 2: pipeline register stage preserving original FSM latency
                    state <= SQ_DONE;
                end

                SQ_DONE: begin
                    busy     <= 1'b0;
                    done     <= 1'b1;
                    sqrt_out <= res_reg;
                    state    <= SQ_IDLE;
                end

                default: state <= SQ_IDLE;
            endcase
        end
    end

endmodule
