`timescale 1ns/1ps
module cpu (input wire clk, input wire reset);
    
    //PC
    wire [63:0] pc_current, pc_next, pc_plus4;
    wire [31:0] instruction;

    //Control Signals
    wire Reg2Loc, RegWrite, MemWrite, MemRead;
    wire ImmSel, FlagWrite, WriteDestSel;
    wire [1:0] ALUSrc, RegWriteSel, PCsel;
    wire [2:0] ALUOp;
    
    //ALU vars
    wire [63:0] alu_B, alu_result, mem_read_data;
    wire negative, zero, overflow, carry_out;

    //regfile vars
    wire [4:0] ReadRegister2, WriteRegister;
    wire [4:0] BLRegister;
    wire [63:0] ReadData1, ReadData2, WriteData;
    wire [63:0] forwarded_A;
    wire [63:0] forwarded_B;

    //flags
    wire negative_flag, overflow_flag;

    import datastructs::*;

    if_id_t IF_ID_d, IF_ID_q;
    id_ex_t ID_EX_d, ID_EX_q;
    ex_mem_t EX_MEM_d, EX_MEM_q;
    mem_wb_t MEM_WB_d, MEM_WB_q;

    wire branch_taken;
    wire [63:0] branch_target;
    wire reg_write_enable;
        

    // Temporarily disable branches
    // assign branch_taken = 1'b0;
    // assign branch_target = 64'b0;

    // Instruction Fetch
    fetch IF_stage (
        .clk(clk),
        .reset(reset),
        .branch_taken(branch_taken),
        .branch_target(branch_target),
        .IF_ID_d(IF_ID_d)
    );

    // IF/ID Pipeline Register
    pipelinereg #(
        .WIDTH($bits(if_id_t))
    ) IF_ID_reg (
        .clk(clk),
        .reset(reset),
        .d(IF_ID_d),
        .q(IF_ID_q)
    );

    

    decode ID_stage (
        .clk(clk),
        .IF_ID_q(IF_ID_q),

        .WriteData_WB(MEM_WB_q.WriteData),
        .WriteRegister_WB(MEM_WB_q.WriteRegister),
        .RegWrite_WB(reg_write_enable),

        .ID_EX_d(ID_EX_d)
    );

    pipelinereg #(
        .WIDTH($bits(id_ex_t))
    ) ID_EX_reg (
        .clk(clk),
        .reset(reset),
        .d(ID_EX_d),
        .q(ID_EX_q)
    );

    forwarding FWD (
        .ID_EX_q(ID_EX_q),
        .EX_MEM_q(EX_MEM_q),
        .MEM_WB_q(MEM_WB_q),
        .forwarded_A(forwarded_A),
        .forwarded_B(forwarded_B)
    );

    //execute
    execute EX_stage (
        .clk(clk),
        .reset(reset),
        .ID_EX_q(ID_EX_q),
        .forwarded_A(forwarded_A), 
        .forwarded_B(forwarded_B),  
        .EX_MEM_d(EX_MEM_d),

        .branch_taken(branch_taken),
        .branch_target(branch_target)
    );


    // EX/MEM Pipeline Register
    pipelinereg #(
        .WIDTH($bits(ex_mem_t))
    ) EX_MEM_reg (
        .clk(clk),
        .reset(reset),
        .d(EX_MEM_d),
        .q(EX_MEM_q)
    );

    //mem
    memory MEM_stage (
        .clk(clk),
        .EX_MEM_q(EX_MEM_q),
        .MEM_WB_d(MEM_WB_d)
    );

    // MEM/WB Pipeline Register
    pipelinereg #(
        .WIDTH($bits(mem_wb_t))
    ) MEM_WB_reg (
        .clk(clk),
        .reset(reset),
        .d(MEM_WB_d),
        .q(MEM_WB_q)
    );

    SLOWAND reg_write_gate (
        reg_write_enable,
        MEM_WB_q.valid,
        MEM_WB_q.RegWrite
    );

    
endmodule

module cpu_testbench();

    parameter ClockDelay = 5000;

    logic clk;
    logic reset;

    cpu dut (
        .clk(clk),
        .reset(reset)
    );

    initial begin
        clk = 0;
        forever #(ClockDelay/2) clk = ~clk;
    end

    initial begin

        reset = 1;

        repeat (2) @(negedge clk);

        reset = 0;

        repeat (1000) @(negedge clk);

        $stop;

    end

endmodule

