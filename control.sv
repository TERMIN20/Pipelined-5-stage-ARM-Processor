`timescale 1ns/1ps

module control import datastructs::*; 
(
    input logic [31:0] instruction,
    output control_t ctrl
);

    always_comb begin
        ctrl.Reg2Loc     = 1'b0;
        ctrl.ALUSrc      = 2'b00;
        ctrl.RegWriteSel = 2'b00;
        ctrl.WriteDestSel = 1'b0;
        ctrl.RegWrite    = 1'b0;
        ctrl.MemRead     = 1'b0;
        ctrl.MemWrite    = 1'b0;
        ctrl.ImmSel      = 1'b0;
        ctrl.ALUOp       = 3'b010;
        ctrl.FlagWrite   = 1'b0;
        ctrl.branch_type = BR_NONE;


        // ADDI
        if (instruction[31:22] == 10'b1001000100) begin
            ctrl.ALUSrc   = 2'b10;    // Imm12
            ctrl.ALUOp    = 3'b010;   // ADD
            ctrl.RegWrite = 1'b1;
        end

        // ADDS
        else if (instruction[31:21] == 11'b10101011000) begin
            ctrl.Reg2Loc   = 1'b1;    
            ctrl.ALUSrc    = 2'b00;   // Db
            ctrl.ALUOp     = 3'b010;  // ADD
            ctrl.RegWrite  = 1'b1;
            ctrl.FlagWrite = 1'b1;
        end

        // SUBS
        else if (instruction[31:21] == 11'b11101011000) begin
            ctrl.Reg2Loc   = 1'b1;    // Rm
            ctrl.ALUSrc    = 2'b00;   // Db
            ctrl.ALUOp     = 3'b011;  // SUB
            ctrl.RegWrite  = 1'b1;
            ctrl.FlagWrite = 1'b1;
        end

        // LDUR
        else if (instruction[31:21] == 11'b11111000010) begin
            ctrl.ALUSrc      = 2'b01; // Imm9
            ctrl.ALUOp       = 3'b010;
            ctrl.MemRead     = 1'b1;
            ctrl.RegWrite    = 1'b1;
            ctrl.RegWriteSel = 2'b01; // Memory output
        end

        // STUR
        else if (instruction[31:21] == 11'b11111000000) begin
            ctrl.Reg2Loc  = 1'b0;     // Rd
            ctrl.ALUSrc   = 2'b01;    // Imm9
            ctrl.ALUOp    = 3'b010;
            ctrl.MemWrite = 1'b1;
        end

        // B
        else if (instruction[31:26] == 6'b000101) begin
            ctrl.ImmSel = 1'b0;      // Imm26
            ctrl.branch_type = BR_B;
        end

        // B.LT
        else if ((instruction[31:24] == 8'b01010100) &&
                 (instruction[4:0] == 5'b01011)) begin

            ctrl.ImmSel = 1'b1;      // Imm19
            ctrl.branch_type = BR_LT;
        end

        // BL
        else if (instruction[31:26] == 6'b100101) begin
            ctrl.branch_type = BR_BL;
            ctrl.ImmSel       = 1'b0;  // Imm26
            ctrl.RegWrite     = 1'b1;
            ctrl.RegWriteSel  = 2'b10; // PC + 4
            ctrl.WriteDestSel = 1'b1;  // X30
        end

        // BR
        else if (instruction[31:21] == 11'b11010110000) begin
            ctrl.branch_type = BR_REG;
        end

        // CBZ
        else if (instruction[31:24] == 8'b10110100) begin
            ctrl.Reg2Loc = 1'b0;     // Rd
            ctrl.ALUSrc  = 2'b00;    // ReadData2
            ctrl.ALUOp   = 3'b000;   // PASS_B
            ctrl.ImmSel  = 1'b1;     // Imm19

            ctrl.branch_type = BR_CBZ;
        end

    end

endmodule

module control_testbench();

    import datastructs::*;

    parameter ClockDelay = 5000;

    logic clk;
    logic [31:0] instruction;

    control_t ctrl;

    control dut (
        .instruction(instruction),
        .ctrl(ctrl)
    );

    initial begin
        clk <= 0;
        forever #(ClockDelay/2) clk <= ~clk;
    end

    initial begin

        instruction <= 0;

        @(posedge clk);
        instruction <= 32'h91000000; // ADDI

        @(posedge clk);
        instruction <= 32'hAB000000; // ADDS

        @(posedge clk);
        instruction <= 32'hEB000000; // SUBS

        @(posedge clk);
        instruction <= 32'hF8400000; // LDUR

        @(posedge clk);
        instruction <= 32'hF8000000; // STUR

        @(posedge clk);
        instruction <= 32'h14000000; // B

        @(posedge clk);
        instruction <= 32'h5400000B; // B.LT

        @(posedge clk);
        instruction <= 32'h94000000; // BL

        @(posedge clk);
        instruction <= 32'hD61F0060; // BR X3

        @(posedge clk);
        instruction <= 32'hB4000000; // CBZ

        @(posedge clk);
        instruction <= 32'h00000000; // Default

        @(posedge clk);
        $stop;

    end

endmodule