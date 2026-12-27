// =============================================================================
// File: quantum_tunnel_test.sv
// Project: FPGA-Based Fixed-Point Accelerator for Quantum Tunneling Analysis
// Student: MASETTI NIHAR RAJ (Roll No: 24B81A7725)
// Institution: CVR College of Engineering
// Course: VLSI Design Verification using HVL (Academic Year 2026-2027)
// Description:
//   Layered OOP SystemVerilog Testbench Environment:
//   - Polymorphic Transactions (Base TunnelPacket, ThinBarrier, ThickBarrier, InvalidEnergy, Boundary)
//   - Weighted Randomization using SystemVerilog 'dist' constraints
//   - Generator, Driver, Monitor, and Environment orchestration
// =============================================================================

`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// BASE TRANSACTION CLASS
// -----------------------------------------------------------------------------
class TunnelPacket;
    rand bit [15:0] v0;  // UQ8.8
    rand bit [15:0] e;   // UQ8.8
    rand bit [15:0] a;   // UQ8.8
    rand bit [15:0] mr;  // UQ8.8

    // Constraints for physical semiconductor tunneling regime
    constraint c_tunneling_regime {
        // V0 between 1.0 eV and 6.0 eV (256 to 1536)
        v0 inside {[16'h0100 : 16'h0600]};
        
        // E strictly less than V0 by at least 0.1 eV (26 in UQ8.8)
        e inside {[16'h0040 : 16'h0580]};
        (v0 - e) >= 16'd26;
        
        // Thickness a between 0.3 nm and 2.5 nm (77 to 640 in UQ8.8)
        a inside {[16'h004D : 16'h0280]};
        
        // Effective mass mr dist between typical values (GaAs=0.067, Si=0.26, Oxide=0.5, Free=1.0)
        mr dist {
            16'd17  := 20, // 0.067 (GaAs conduction band)
            16'd31  := 15, // 0.12  (InAs / Narrow gap)
            16'd67  := 30, // 0.26  (Silicon transverse effective mass)
            16'd102 := 15, // 0.40  (HfO2 gate dielectric)
            16'd128 := 10, // 0.50  (SiO2 gate dielectric)
            16'd256 := 10  // 1.00  (Free electron rest mass)
        };
    }

    virtual function string get_type();
        return "NOMINAL";
    endfunction
endclass

// -----------------------------------------------------------------------------
// DERIVED TRANSACTION CLASSES (OOP INHERITANCE)
// -----------------------------------------------------------------------------
class ThinBarrierPacket extends TunnelPacket;
    // Forces barrier width <= 0.6 nm (high transmission probability)
    constraint c_thin {
        a inside {[16'h0033 : 16'h0099]}; // 0.2 nm to 0.6 nm
        (v0 - e) inside {[16'd26 : 16'd256]}; // 0.1 eV to 1.0 eV gap
    }

    virtual function string get_type();
        return "THIN_BARRIER";
    endfunction
endclass

class ThickBarrierPacket extends TunnelPacket;
    // Forces barrier width >= 1.8 nm (deep tunneling attenuation, low transmission)
    constraint c_thick {
        a inside {[16'h01CC : 16'h0300]}; // 1.8 nm to 3.0 nm
        (v0 - e) inside {[16'd256 : 16'd768]}; // 1.0 eV to 3.0 eV gap
    }

    virtual function string get_type();
        return "THICK_BARRIER";
    endfunction
endclass

class InvalidEnergyPacket extends TunnelPacket;
    // Negative test: Forces E >= V0 (Classical above-barrier transport)
    constraint c_invalid {
        e >= v0;
        v0 inside {[16'h0100 : 16'h0400]};
        e  inside {[16'h0100 : 16'h0500]};
    }

    virtual function string get_type();
        return "INVALID_ENERGY";
    endfunction
endclass

class BoundaryPacket extends TunnelPacket;
    // Extremities: maximum rated barrier height or minimum gap
    constraint c_boundary {
        v0 == 16'h0800; // 8.0 eV
        (v0 - e) == 16'd13; // 0.05 eV tiny gap
        a == 16'h0033; // 0.2 nm
        mr == 16'd256; // 1.00 m0
    }

    virtual function string get_type();
        return "BOUNDARY";
    endfunction
endclass

// -----------------------------------------------------------------------------
// GENERATOR CLASS
// -----------------------------------------------------------------------------
class quantum_generator;
    mailbox #(TunnelPacket) gen2drv;
    int n;

    function new(mailbox #(TunnelPacket) gen2drv, int n);
        this.gen2drv = gen2drv;
        this.n       = n;
    endfunction

    task run();
        TunnelPacket        base_pkt;
        ThinBarrierPacket   thin_pkt;
        ThickBarrierPacket  thick_pkt;
        InvalidEnergyPacket inv_pkt;
        BoundaryPacket      bound_pkt;
        int rand_sel;

        repeat(n) begin
            rand_sel = $urandom_range(0, 99);
            // Weighted test distribution:
            // 45% Nominal, 25% Thin, 15% Thick, 10% Invalid Energy, 5% Boundary
            if (rand_sel < 45) begin
                base_pkt = new();
                assert(base_pkt.randomize()) else $display("Randomization failed for base_pkt");
                gen2drv.put(base_pkt);
            end else if (rand_sel < 70) begin
                thin_pkt = new();
                assert(thin_pkt.randomize()) else $display("Randomization failed for thin_pkt");
                gen2drv.put(thin_pkt);
            end else if (rand_sel < 85) begin
                thick_pkt = new();
                assert(thick_pkt.randomize()) else $display("Randomization failed for thick_pkt");
                gen2drv.put(thick_pkt);
            end else if (rand_sel < 95) begin
                inv_pkt = new();
                assert(inv_pkt.randomize()) else $display("Randomization failed for inv_pkt");
                gen2drv.put(inv_pkt);
            end else begin
                bound_pkt = new();
                assert(bound_pkt.randomize()) else $display("Randomization failed for bound_pkt");
                gen2drv.put(bound_pkt);
            end
        end
    endtask
endclass

// -----------------------------------------------------------------------------
// DRIVER CLASS
// -----------------------------------------------------------------------------
class quantum_driver;
    virtual quantum_tunnel_if vif;
    mailbox #(TunnelPacket) gen2drv;
    int n;

    function new(virtual quantum_tunnel_if vif, mailbox #(TunnelPacket) gen2drv, int n);
        this.vif     = vif;
        this.gen2drv = gen2drv;
        this.n       = n;
    endfunction

    task run();
        TunnelPacket pkt;
        repeat(n) begin
            gen2drv.get(pkt);

            // Wait until DUT is ready
            @(posedge vif.clk);
            while (vif.busy) @(posedge vif.clk);

            // Drive inputs synchronously
            vif.v0_in <= pkt.v0;
            vif.e_in  <= pkt.e;
            vif.a_in  <= pkt.a;
            vif.mr_in <= pkt.mr;
            vif.start <= 1'b1;

            @(posedge vif.clk);
            vif.start <= 1'b0;

            // Wait for completion handshake
            @(posedge vif.clk);
            while (!vif.done) @(posedge vif.clk);
            @(posedge vif.clk);
        end
    endtask
endclass

// -----------------------------------------------------------------------------
// MONITOR CLASS
// -----------------------------------------------------------------------------
class quantum_monitor;
    virtual quantum_tunnel_if vif;
    mailbox #(quantum_tunnel_scoreboard::tunnel_trans_t) mon2sb;
    int n;

    function new(virtual quantum_tunnel_if vif,
                 mailbox #(quantum_tunnel_scoreboard::tunnel_trans_t) mon2sb,
                 int n);
        this.vif    = vif;
        this.mon2sb = mon2sb;
        this.n      = n;
    endfunction

    task run();
        quantum_tunnel_scoreboard::tunnel_trans_t tr;
        int tc_idx;
        tc_idx = 0;

        repeat(n) begin
            // Wait for assertion of done
            @(posedge vif.clk);
            while (!vif.done) @(posedge vif.clk);

            tc_idx++;
            tr.tc_id      = tc_idx;
            tr.v0         = vif.v0_in;
            tr.e          = vif.e_in;
            tr.a          = vif.a_in;
            tr.mr         = vif.mr_in;
            tr.act_t_prob = vif.t_prob_out;
            tr.act_xi     = vif.exponent_out;
            tr.act_status = vif.status_out;
            tr.act_err    = vif.err;

            // Classify packet type from parameters
            if (tr.e >= tr.v0)
                tr.tc_type = "INVALID_ENERGY";
            else if (tr.a <= 16'h0099)
                tr.tc_type = "THIN_BARRIER";
            else if (tr.a >= 16'h01CC)
                tr.tc_type = "THICK_BARRIER";
            else if (tr.v0 == 16'h0800)
                tr.tc_type = "BOUNDARY";
            else
                tr.tc_type = "NOMINAL";

            mon2sb.put(tr);
            @(posedge vif.clk);
        end
    endtask
endclass

// -----------------------------------------------------------------------------
// ENVIRONMENT CLASS
// -----------------------------------------------------------------------------
class quantum_environment;
    virtual quantum_tunnel_if vif;
    mailbox #(TunnelPacket) gen2drv;
    mailbox #(quantum_tunnel_scoreboard::tunnel_trans_t) mon2sb;

    quantum_generator          gen;
    quantum_driver             drv;
    quantum_monitor            mon;
    quantum_tunnel_scoreboard  sb;
    int n;

    function new(virtual quantum_tunnel_if vif, int n);
        this.vif     = vif;
        this.n       = n;
        gen2drv      = new();
        mon2sb       = new();
        gen          = new(gen2drv, n);
        drv          = new(vif, gen2drv, n);
        mon          = new(vif, mon2sb, n);
        sb           = new(mon2sb, n);
    endfunction

    task run();
        fork
            gen.run();
            drv.run();
            mon.run();
            sb.run();
        join
    endtask

    function void report();
        sb.report();
    endfunction
endclass
