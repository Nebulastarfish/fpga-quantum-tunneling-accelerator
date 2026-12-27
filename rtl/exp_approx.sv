// =============================================================================
// File: exp_approx.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Fixed-Point Negative Exponential Approximation Unit: T = exp(-xi).
//   Input: Tunneling exponent xi in UQ8.8 format.
//   Output: Transmission probability T in UQ0.16 format.
//   Employs mathematical range-reduction and piecewise Taylor evaluation:
//     xi = xi_int + xi_frac
//     exp(-xi) = exp(-xi_int) * exp(-xi_frac)
//   - exp(-xi_int) is retrieved from a synchronous 16-entry LUT (UQ0.16).
//   - exp(-xi_frac) is evaluated using a 2nd-order series: 1 - x + 0.5*x^2.
//   - Any exponent with integer part >= 16 underflows to 16'h0000.
// =============================================================================

`timescale 1ns/1ps

module exp_approx (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,
    input  logic [15:0] xi_in,         // Exponent in UQ8.8 (0.0 to 255.996)
    
    output logic        busy,
    output logic        done,
    output logic        err_underflow, // Exponent too large, T suppressed to 0
    output logic [15:0] t_prob_out     // Probability in UQ0.16 (0.0 to 0.99998)
);

    typedef enum logic [1:0] {
        EXP_IDLE  = 2'b00,
        EXP_CALC1 = 2'b01,
        EXP_CALC2 = 2'b10,
        EXP_DONE  = 2'b11
    } exp_state_t;

    exp_state_t state;

    logic [7:0]  xi_int;
    logic [7:0]  xi_frac;
    logic [15:0] lut_int_val;
    logic [15:0] x_val;
    logic [31:0] x_sq;
    logic [15:0] x_sq_half;
    logic [16:0] frac_res;
    logic [31:0] final_product;

    // 16-entry ROM lookup for exp(-n) in UQ0.16 format (n = 0..15)
    function automatic logic [15:0] get_exp_int_lut(input logic [3:0] idx);
        case (idx)
            4'd0:  get_exp_int_lut = 16'hFFFF; // exp(0)  = 1.00000 -> 65535
            4'd1:  get_exp_int_lut = 16'h5E2D; // exp(-1) = 0.36788 -> 24109
            4'd2:  get_exp_int_lut = 16'h22A5; // exp(-2) = 0.13534 -> 8869
            4'd3:  get_exp_int_lut = 16'h0CC0; // exp(-3) = 0.04979 -> 3263
            4'd4:  get_exp_int_lut = 16'h04B0; // exp(-4) = 0.01832 -> 1200
            4'd5:  get_exp_int_lut = 16'h01BA; // exp(-5) = 0.00674 -> 442
            4'd6:  get_exp_int_lut = 16'h00A2; // exp(-6) = 0.00248 -> 162
            4'd7:  get_exp_int_lut = 16'h003C; // exp(-7) = 0.00091 -> 60
            4'd8:  get_exp_int_lut = 16'h0016; // exp(-8) = 0.00034 -> 22
            4'd9:  get_exp_int_lut = 16'h0008; // exp(-9) = 0.00012 -> 8
            4'd10: get_exp_int_lut = 16'h0003; // exp(-10)= 0.00005 -> 3
            4'd11: get_exp_int_lut = 16'h0001; // exp(-11)= 0.00002 -> 1
            default: get_exp_int_lut = 16'h0000; // >= 12 underflows 16-bit fraction
        endcase
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            state         <= EXP_IDLE;
            busy          <= 1'b0;
            done          <= 1'b0;
            err_underflow <= 1'b0;
            t_prob_out    <= 16'h0000;
            xi_int        <= 8'd0;
            xi_frac       <= 8'd0;
            lut_int_val   <= 16'd0;
            x_val         <= 16'd0;
            x_sq          <= 32'd0;
            x_sq_half     <= 16'd0;
            frac_res      <= 17'd0;
            final_product <= 32'd0;
        end else begin
            case (state)
                EXP_IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        busy    <= 1'b1;
                        xi_int  <= xi_in[15:8];
                        xi_frac <= xi_in[7:0];
                        state   <= EXP_CALC1;
                    end else begin
                        busy <= 1'b0;
                    end
                end

                EXP_CALC1: begin
                    if (xi_int >= 8'd16) begin
                        // Exponent exceeds dynamic representation range: clear all intermediates
                        lut_int_val   <= 16'h0000;
                        x_val         <= 16'd0;
                        x_sq          <= 32'd0;
                        x_sq_half     <= 16'd0;
                        frac_res      <= 17'd0;
                        final_product <= 32'd0;
                        err_underflow <= 1'b1;
                        state         <= EXP_DONE;
                    end else begin
                        lut_int_val   <= get_exp_int_lut(xi_int[3:0]);
                        err_underflow <= 1'b0;
                        // Format fractional part x into UQ0.16: x = xi_frac << 8
                        x_val         <= {xi_frac, 8'h00};
                        // Square of fractional part
                        x_sq          <= ({xi_frac, 8'h00}) * ({xi_frac, 8'h00});
                        state         <= EXP_CALC2;
                    end
                end

                EXP_CALC2: begin
                    // 4th-order Taylor series for exp(-x) in UQ0.16:
                    //   exp(-x) ~ 1 - x + x^2/2 - x^3/6 + x^4/24
                    logic [15:0] x_sq_hi;
                    logic [15:0] x_sq_half_r;
                    logic [31:0] x_cube_hi;
                    logic [15:0] x_cube_sixth;
                    logic [31:0] x_quad_hi;
                    logic [15:0] x_quad_24th;
                    logic [16:0] frac_taylor;
                    x_sq_hi      = x_sq[31:16];
                    x_sq_half_r  = (x_sq + 32'd65536) >> 17;
                    x_cube_hi    = (x_sq_hi * x_val) >> 16;
                    // Divide by 6 via fixed-point reciprocal (1/6 ≈ 10923 / 65536)
                    x_cube_sixth = ((x_cube_hi * 32'd10923) + 32'd32768) >> 16;
                    x_quad_hi    = (x_sq_hi * x_sq_hi) >> 16;
                    // Divide by 24 via fixed-point reciprocal (1/24 ≈ 2731 / 65536)
                    x_quad_24th  = ((x_quad_hi * 32'd2731) + 32'd32768) >> 16;
                    frac_taylor  = 17'd65535 - {1'b0, x_val} + {1'b0, x_sq_half_r} - {1'b0, x_cube_sixth} + {1'b0, x_quad_24th};
                    x_sq_half     <= x_sq_half_r;
                    frac_res      <= frac_taylor;
                    final_product <= lut_int_val * frac_taylor[15:0];
                    state <= EXP_DONE;
                end

                EXP_DONE: begin
                    busy       <= 1'b0;
                    done       <= 1'b1;
                    if (err_underflow || (xi_int >= 8'd16)) begin
                        t_prob_out <= 16'h0000;
                    end else begin
                        // Round-to-nearest upper 16 fractional bits with saturation
                        if (final_product >= 32'hFFFF_8000)
                            t_prob_out <= 16'hFFFF;
                        else
                            t_prob_out <= (final_product + 32'h0000_8000) >> 16;
                    end
                    state <= EXP_IDLE;
                end

                default: state <= EXP_IDLE;
            endcase
        end
    end

endmodule
