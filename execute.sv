`timescale 1ns/1ps

module execute import datastructs::*;
(
    input wire clk,
    input wire reset,
    input id_ex_t ID_EX_q,
    input wire [63:0] forwarded_A,
    input wire [63:0] forwarded_B, 

    output ex_mem_t EX_MEM_d,
    output wire branch_taken,
    output wire [63:0] branch_target
);

    wire [31:0] instruction;

    wire [63:0] alu_B;
    wire [63:0] alu_result;
    wire [63:0] pc_plus4;

    wire negative;
    wire zero;
    wire overflow;
    wire carry_out;

    wire flag_write_enable;

    wire negative_flag;
    wire zero_flag;
    wire overflow_flag;
    wire carry_flag;

    wire [3:0] flags_alu;
    wire [3:0] flags_next;
    wire [3:0] flags_q;

    wire [63:0] imm26_offset;
    wire [63:0] imm19_offset;
    wire [63:0] branch_offset;
    wire [63:0] pc_branch_target;

    wire is_B, is_BL, is_BR;
    wire is_CBZ, is_LT;

    wire less_than;
    wire take_cbz, take_lt;
    wire take_unconditional;
    wire take_branch;

    assign instruction = ID_EX_q.instruction;


    // ALUSrc mux
    mux4_64_1 ALUSrc_mux (
        .sel(ID_EX_q.ctrl.ALUSrc),
        .in({
            64'b0,
            {52'b0, instruction[21:10]},
            {{55{instruction[20]}}, instruction[20:12]},
            forwarded_B
        }),
        .out(alu_B)
    );


    // ALU
    alu a1 (
        .A(forwarded_A),
        .B(alu_B),
        .cntrl(ID_EX_q.ctrl.ALUOp),
        .result(alu_result),
        .negative(negative),
        .zero(zero),
        .overflow(overflow),
        .carry_out(carry_out)
    );

    SLOWAND flag_en (
        flag_write_enable,
        ID_EX_q.valid,
        ID_EX_q.ctrl.FlagWrite
    );

    assign flags_alu = {
        negative,
        zero,
        overflow,
        carry_out
    };

    assign {
        negative_flag,
        zero_flag,
        overflow_flag,
        carry_flag
    } = flags_q;

    genvar f;

    generate
        for (f = 0; f < 4; f++) begin : flag_regs

            mux2_1 flag_mux (
                .sel(flag_write_enable),
                .i0(flags_q[f]),
                .i1(flags_alu[f]),
                .out(flags_next[f])
            );

            D_FF flag_ff (
                .q(flags_q[f]),
                .d(flags_next[f]),
                .reset(reset),
                .clk(clk)
            );

        end
    endgenerate

    // PC + 4 for BL
    adder64 pc_adder (
        .i0(ID_EX_q.pc),
        .i1(64'd4),
        .SUB(1'b0),
        .out(pc_plus4),
        .carry_out(),
        .overflow()
    );

    //check branch commands
    comparator5 check_B (
        .A({2'b00, ID_EX_q.ctrl.branch_type}),
        .B({2'b00, BR_B}),
        .equal(is_B)
    );

    comparator5 check_BL (
        .A({2'b00, ID_EX_q.ctrl.branch_type}),
        .B({2'b00, BR_BL}),
        .equal(is_BL)
    );

    comparator5 check_BR (
        .A({2'b00, ID_EX_q.ctrl.branch_type}),
        .B({2'b00, BR_REG}),
        .equal(is_BR)
    );

    comparator5 check_CBZ (
        .A({2'b00, ID_EX_q.ctrl.branch_type}),
        .B({2'b00, BR_CBZ}),
        .equal(is_CBZ)
    );

    comparator5 check_LT (
        .A({2'b00, ID_EX_q.ctrl.branch_type}),
        .B({2'b00, BR_LT}),
        .equal(is_LT)
    );

    //branch conditions
    // B.LT condition
    SLOWXOR lt_condition (
        less_than,
        negative_flag,
        overflow_flag
    );

    // Conditional branches
    SLOWAND cbz_condition (
        take_cbz,
        is_CBZ,
        zero
    );

    SLOWAND blt_condition (
        take_lt,
        is_LT,
        less_than
    );

    // Unconditional branches
    or #50ps unconditional_branch (
        take_unconditional,
        is_B,
        is_BL,
        is_BR
    );

    // take branch
    or #50ps branch_decision (
        take_branch,
        take_unconditional,
        take_cbz,
        take_lt
    );

    // Prevent invalid instructions from branching
    SLOWAND branch_enable (
        branch_taken,
        ID_EX_q.valid,
        take_branch
    );

    // branch targets - SE and shift left by 2
    assign imm26_offset = {
        {36{instruction[25]}},
        instruction[25:0],
        2'b00
    };

    assign imm19_offset = {
        {43{instruction[23]}},
        instruction[23:5],
        2'b00
    };

    // pick branch target
    mux2_64_1 branch_imm_mux (
        .sel(ID_EX_q.ctrl.ImmSel),
        .i0(imm26_offset),
        .i1(imm19_offset),
        .out(branch_offset)
    );

    adder64 branch_adder (
        .i0(ID_EX_q.pc),
        .i1(branch_offset),
        .SUB(1'b0),
        .out(pc_branch_target),
        .carry_out(),
        .overflow()
    );

    // Select bw relative branch and BR
    mux2_64_1 branch_target_mux (
        .sel(is_BR),
        .i0(pc_branch_target),
        .i1(forwarded_B),
        .out(branch_target)
    );


    // EX/MEM pipeline register inputs
    assign EX_MEM_d.valid = ID_EX_q.valid;

    assign EX_MEM_d.alu_result = alu_result;
    assign EX_MEM_d.store_data = forwarded_B;
    assign EX_MEM_d.pc_plus4 = pc_plus4;

    assign EX_MEM_d.WriteRegister = ID_EX_q.WriteRegister;

    assign EX_MEM_d.RegWrite = ID_EX_q.ctrl.RegWrite;
    assign EX_MEM_d.MemWrite = ID_EX_q.ctrl.MemWrite;
    assign EX_MEM_d.MemRead = ID_EX_q.ctrl.MemRead;

    assign EX_MEM_d.RegWriteSel = ID_EX_q.ctrl.RegWriteSel;

endmodule

module execute_testbench import datastructs::*;
();

    parameter ClockDelay = 5000;

    logic clk;

    id_ex_t ID_EX_q;
    ex_mem_t EX_MEM_d;

    execute dut (
        .ID_EX_q(ID_EX_q),
        .EX_MEM_d(EX_MEM_d)
    );

    initial begin
        clk = 0;
        forever #(ClockDelay/2) clk = ~clk;
    end

    initial begin

        ID_EX_q = '0;

        ID_EX_q.valid = 1;

        // Expected: 10 + 5 = 15
        ID_EX_q.pc = 64'd0;
        ID_EX_q.instruction = 32'h91001423;

        ID_EX_q.ReadData1 = 64'd10;
        ID_EX_q.ReadData2 = 64'd0;

        ID_EX_q.WriteRegister = 5'd3;

        ID_EX_q.ctrl.ALUSrc = 2'b10;
        ID_EX_q.ctrl.ALUOp = 3'b010;
        ID_EX_q.ctrl.RegWrite = 1;

        @(negedge clk);

        // Expected: 10 + 20 = 30
        ID_EX_q.pc = 64'd4;
        ID_EX_q.instruction = 32'hAB020023;

        ID_EX_q.ReadData1 = 64'd10;
        ID_EX_q.ReadData2 = 64'd20;

        ID_EX_q.ctrl.ALUSrc = 2'b00;
        ID_EX_q.ctrl.ALUOp = 3'b010;
        ID_EX_q.ctrl.FlagWrite = 1;

        @(negedge clk);

        // Expected: 10 - 20 = -10
        ID_EX_q.pc = 64'd8;
        ID_EX_q.instruction = 32'hEB020023;

        ID_EX_q.ctrl.ALUOp = 3'b011;

        @(negedge clk);

        // Expected address: 100 + 8 = 108
        ID_EX_q.pc = 64'd12;
        ID_EX_q.instruction = 32'hF8408023;

        ID_EX_q.ReadData1 = 64'd100;

        ID_EX_q.ctrl = '0;
        ID_EX_q.ctrl.ALUSrc = 2'b01;
        ID_EX_q.ctrl.ALUOp = 3'b010;
        ID_EX_q.ctrl.MemRead = 1;
        ID_EX_q.ctrl.RegWrite = 1;
        ID_EX_q.ctrl.RegWriteSel = 2'b01;

        @(negedge clk);

        // Expected address: 108
        // Expected store data: 25
        ID_EX_q.pc = 64'd16;
        ID_EX_q.instruction = 32'hF8008022;

        ID_EX_q.ReadData1 = 64'd100;
        ID_EX_q.ReadData2 = 64'd25;

        ID_EX_q.ctrl = '0;
        ID_EX_q.ctrl.ALUSrc = 2'b01;
        ID_EX_q.ctrl.ALUOp = 3'b010;
        ID_EX_q.ctrl.MemWrite = 1;

        @(negedge clk);


        // LDUR X3, [X1, #-8]
        // Expected address: 100 - 8 = 92
        ID_EX_q.pc = 64'd20;
        ID_EX_q.instruction = 32'hF85F8023;

        ID_EX_q.ctrl = '0;
        ID_EX_q.ctrl.ALUSrc = 2'b01;
        ID_EX_q.ctrl.ALUOp = 3'b010;
        ID_EX_q.ctrl.MemRead = 1;
        ID_EX_q.ctrl.RegWrite = 1;
        ID_EX_q.ctrl.RegWriteSel = 2'b01;

        @(negedge clk);

        // Expected PC + 4 = 104
        ID_EX_q.pc = 64'd100;
        ID_EX_q.instruction = 32'h94000000;

        ID_EX_q.WriteRegister = 5'd30;

        ID_EX_q.ctrl = '0;
        ID_EX_q.ctrl.branch_type = BR_BL;
        ID_EX_q.ctrl.RegWrite = 1;
        ID_EX_q.ctrl.RegWriteSel = 2'b10;

        @(negedge clk);

        $stop;

    end

endmodule