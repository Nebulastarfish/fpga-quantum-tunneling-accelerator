// =============================================================================
// File: controller_fsm.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Finite State Machine and Sequencing Controller for Quantum Accelerator.
//   Manages start/busy/done handshaking, multi-stage arithmetic pipeline
//   coordination, error trapping, and output register latching.
// =============================================================================

`timescale 1ns/1ps

module controller_fsm (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,
    
    // Status feedback from datapath
    input  logic       param_valid,
    input  logic       err_energy,
    input  logic       err_range,
    input  logic       sqrt_done,
    input  logic       exp_done,
    input  logic       err_underflow,
    
    // Control strobes to datapath
    output logic       busy,
    output logic       done,
    output logic       err,
    output logic       scaler_en,
    output logic       calc_diff_en,
    output logic       start_sqrt,
    output logic       calc_xi_en,
    output logic       start_exp,
    output logic       latch_out_en,
    output logic [3:0] status_code
);

    typedef enum logic [3:0] {
        ST_IDLE      = 4'h0,
        ST_VALIDATE  = 4'h1,
        ST_DIFF      = 4'h2,
        ST_SQRT_TRIG = 4'h3,
        ST_SQRT_WAIT = 4'h4,
        ST_XI_CALC   = 4'h5,
        ST_EXP_TRIG  = 4'h6,
        ST_EXP_WAIT  = 4'h7,
        ST_LATCH     = 4'h8,
        ST_DONE      = 4'h9,
        ST_ERROR     = 4'hA
    } state_t;

    state_t state, next_state;
    logic [3:0] status_reg;

    assign status_code = status_reg;

    // Sequential State Register
    always_ff @(posedge clk) begin
        if (rst) begin
            state      <= ST_IDLE;
            status_reg <= 4'h0;
        end else begin
            state <= next_state;
            
            // Status flag latching
            if (state == ST_VALIDATE) begin
                if (err_energy)
                    status_reg <= 4'b0001; // Bit 0: Classical/Above-barrier error
                else if (err_range)
                    status_reg <= 4'b0100; // Bit 2: Out of physical bounds
            end else if (state == ST_EXP_WAIT && exp_done) begin
                if (err_underflow)
                    status_reg <= 4'b0010; // Bit 1: Underflow (deep tunneling)
                else
                    status_reg <= 4'b1000; // Bit 3: Nominal valid calculation
            end
        end
    end

    // Next-State Combinational Logic
    always_comb begin
        next_state   = state;
        busy         = 1'b1;
        done         = 1'b0;
        err          = 1'b0;
        scaler_en    = 1'b0;
        calc_diff_en = 1'b0;
        start_sqrt   = 1'b0;
        calc_xi_en   = 1'b0;
        start_exp    = 1'b0;
        latch_out_en = 1'b0;

        case (state)
            ST_IDLE: begin
                busy = 1'b0;
                if (start) begin
                    scaler_en  = 1'b1;
                    next_state = ST_VALIDATE;
                end
            end

            ST_VALIDATE: begin
                if (err_energy || err_range || !param_valid) begin
                    next_state = ST_ERROR;
                end else begin
                    calc_diff_en = 1'b1;
                    next_state   = ST_DIFF;
                end
            end

            ST_DIFF: begin
                start_sqrt = 1'b1;
                next_state = ST_SQRT_WAIT;
            end

            ST_SQRT_WAIT: begin
                if (sqrt_done) begin
                    calc_xi_en = 1'b1;
                    next_state = ST_XI_CALC;
                end
            end

            ST_XI_CALC: begin
                start_exp  = 1'b1;
                next_state = ST_EXP_WAIT;
            end

            ST_EXP_WAIT: begin
                if (exp_done) begin
                    latch_out_en = 1'b1;
                    next_state   = ST_LATCH;
                end
            end

            ST_LATCH: begin
                next_state = ST_DONE;
            end

            ST_DONE: begin
                busy = 1'b0;
                done = 1'b1;
                next_state = ST_IDLE;
            end

            ST_ERROR: begin
                busy = 1'b0;
                done = 1'b1;
                err  = 1'b1;
                next_state = ST_IDLE;
            end

            default: next_state = ST_IDLE;
        endcase
    end

endmodule
