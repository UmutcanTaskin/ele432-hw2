// =============================================================================
// controller_smoke_tb.sv  --  optional smoke test
//
// This is NOT the official `controller_testbench.sv` from STAR. It is a quick
// sanity test that drives the controller through one instance of each
// supported instruction and prints the state-by-state outputs so you can
// eyeball the FSM. Use the official testbench + .tv file for grading.
//
// Run with Icarus:
//   iverilog -g2012 -o ctrl_sim controller.sv controller_smoke_tb.sv
//   vvp ctrl_sim
// =============================================================================
`timescale 1ns/1ps

module controller_smoke_tb;

    logic        clk, reset;
    logic [6:0]  op;
    logic [2:0]  funct3;
    logic        funct7b5;
    logic        zero;

    logic [1:0]  immsrc;
    logic [1:0]  alusrca, alusrcb;
    logic [1:0]  resultsrc;
    logic        adrsrc;
    logic [2:0]  alucontrol;
    logic        irwrite, pcwrite;
    logic        regwrite, memwrite;

    controller dut(.*);

    // 10 ns clock
    initial clk = 0;
    always  #5 clk = ~clk;

    // Helper to label one instruction run.
    task automatic run_instr(input string label,
                             input logic [6:0] new_op,
                             input logic [2:0] new_f3,
                             input logic       new_f7b5,
                             input logic       new_zero,
                             input int         cycles);
        $display("\n==== %s : op=%07b funct3=%03b funct7b5=%0b zero=%0b ====",
                 label, new_op, new_f3, new_f7b5, new_zero);
        op       = new_op;
        funct3   = new_f3;
        funct7b5 = new_f7b5;
        zero     = new_zero;
        repeat (cycles) begin
            @(posedge clk);
            #1;
            $display("  state=%0d  alusrca=%b alusrcb=%b alucontrol=%b resultsrc=%b adrsrc=%b irwrite=%b pcwrite=%b regwrite=%b memwrite=%b immsrc=%b",
                     dut.fsm.state, alusrca, alusrcb, alucontrol,
                     resultsrc, adrsrc, irwrite, pcwrite,
                     regwrite, memwrite, immsrc);
        end
    endtask

    initial begin
        // Reset
        reset = 1; op = '0; funct3 = '0; funct7b5 = 0; zero = 0;
        @(posedge clk); @(posedge clk);
        reset = 0;

        // R-type: add  (op=0110011, funct3=000, funct7b5=0)
        // Expected state path:  S0 -> S1 -> S6 -> S7 -> S0
        run_instr("R-type ADD",  7'b0110011, 3'b000, 1'b0, 1'b0, 5);

        // R-type: sub  (op=0110011, funct3=000, funct7b5=1)
        // ALUControl in S6 should be 001 (sub).
        run_instr("R-type SUB",  7'b0110011, 3'b000, 1'b1, 1'b0, 5);

        // I-type ALU: andi (op=0010011, funct3=111)
        // Path: S0 -> S1 -> S8 -> S7 -> S0;  ALUControl in S8 = 010 (and)
        run_instr("I-type ANDI", 7'b0010011, 3'b111, 1'b0, 1'b0, 5);

        // lw (op=0000011)
        // Path: S0 -> S1 -> S2 -> S3 -> S4 -> S0
        run_instr("LW",          7'b0000011, 3'b010, 1'b0, 1'b0, 6);

        // sw (op=0100011)
        // Path: S0 -> S1 -> S2 -> S5 -> S0
        run_instr("SW",          7'b0100011, 3'b010, 1'b0, 1'b0, 5);

        // beq taken (zero=1)
        // Path: S0 -> S1 -> S10 -> S0;  pcwrite should pulse in S10.
        run_instr("BEQ taken",   7'b1100011, 3'b000, 1'b0, 1'b1, 4);

        // beq not taken (zero=0)
        // Same path but pcwrite must stay low in S10.
        run_instr("BEQ ntaken",  7'b1100011, 3'b000, 1'b0, 1'b0, 4);

        // jal
        // Path: S0 -> S1 -> S9 -> S7 -> S0;  pcwrite pulses in S9.
        run_instr("JAL",         7'b1101111, 3'b000, 1'b0, 1'b0, 5);

        $display("\nSmoke test finished. Compare states against Figure 2 by eye.");
        $finish;
    end

endmodule
