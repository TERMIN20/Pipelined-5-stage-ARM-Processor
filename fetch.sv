`timescale 1ns/1ps

module fetch import datastructs::*;
(
    input logic clk,
    input logic reset,

    input logic branch_taken,
    input logic [63:0] branch_target,

    output if_id_t IF_ID_d
);

    wire [63:0] pc_current;
    wire [63:0] pc_next;
    wire [63:0] pc_plus4;
    wire [31:0] instruction;
    wire not_reset;
    wire not_branch_taken;

    pc p1 (
        .pc_next(pc_next),
        .clk(clk),
        .reset(reset),
        .pc_current(pc_current)
    );

    // PC + 4
    adder64 a1 (
        .i0(pc_current),
        .i1(64'd4),
        .SUB(1'b0),
        .out(pc_plus4),
        .carry_out(),
        .overflow()
    );

    // Select next PC
    mux2_64_1 m1 (
        .sel(branch_taken),
        .i0(pc_plus4),
        .i1(branch_target),
        .out(pc_next)
    );

    //get instruction at PC
    instructmem imem (
        .address(pc_current),
        .instruction(instruction),
        .clk(clk)
    );

    assign IF_ID_d.pc = pc_current;
    assign IF_ID_d.instruction = instruction;
    

    SLOWNOT reset_inv (
        not_reset,
        reset
    );

    SLOWNOT branch_inv (
        not_branch_taken,
        branch_taken
    );

    SLOWAND fetch_valid (
        IF_ID_d.valid,
        not_reset,
        not_branch_taken
    );


endmodule

module fetch_testbench();

    import datastructs::*;

    parameter ClockDelay = 5000;

    logic clk;
    logic reset;
    logic branch_taken;
    logic [63:0] branch_target;

    if_id_t IF_ID_d;

    fetch dut (
        .clk(clk),
        .reset(reset),
        .branch_taken(branch_taken),
        .branch_target(branch_target),
        .IF_ID_d(IF_ID_d)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(ClockDelay/2) clk = ~clk;
    end

    initial begin

        // Test 1: Reset
        reset = 1;
        branch_taken = 0;
        branch_target = 0;

        repeat (2) @(negedge clk);

        // Test 2: Sequential instruction fetching
        reset = 0;

        repeat (5) @(negedge clk);

        // Test 3: Branch to address 40
        branch_taken = 1;
        branch_target = 64'd40;

        @(negedge clk);

        // Test 4: Resume sequential fetching
        branch_taken = 0;

        repeat (3) @(negedge clk);

        // Test 5: Reset again
        reset = 1;

        @(negedge clk);

        $stop;

    end

endmodule