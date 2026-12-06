`timescale 1ns/1ps

module decode import datastructs::*;
(
    input logic clk,

    input if_id_t IF_ID_q,

    // Writeback inputs
    input logic [63:0] WriteData_WB,
    input logic [4:0] WriteRegister_WB,
    input logic RegWrite_WB,

    output id_ex_t ID_EX_d
);

    wire [31:0] instruction;

    wire [4:0] ReadRegister1;
    wire [4:0] ReadRegister2;
    wire [4:0] WriteRegister;
    wire [4:0] BLRegister;

    wire [63:0] ReadData1;
    wire [63:0] ReadData2;

    wire [63:0] bypassed_A;
    wire [63:0] bypassed_B;

    wire wb_match_A;
    wire wb_match_B;

    wire wb_is_x31;
    wire wb_not_x31;

    wire wb_bypass_enable;
    wire bypass_A;
    wire bypass_B;

    control_t ctrl;

    assign instruction = IF_ID_q.instruction;


    // Control unit
    control c1 (
        .instruction(instruction),
        .ctrl(ctrl)
    );


    // Register selection
    assign ReadRegister1 = instruction[9:5];
    assign BLRegister = 5'd30;

    genvar i;

    generate
        for (i = 0; i < 5; i++) begin : reg_select

            // Reg2Loc: 0 = Rd, 1 = Rm
            mux2_1 read_mux (
                .sel(ctrl.Reg2Loc),
                .i0(instruction[i]),
                .i1(instruction[i+16]),
                .out(ReadRegister2[i])
            );

            // WriteDestSel: 0 = Rd, 1 = X30
            mux2_1 write_mux (
                .sel(ctrl.WriteDestSel),
                .i0(instruction[i]),
                .i1(BLRegister[i]),
                .out(WriteRegister[i])
            );

        end
    endgenerate


    // Register file
    regfile r1 (
        .ReadData1(ReadData1),
        .ReadData2(ReadData2),

        .ReadRegister1(ReadRegister1),
        .ReadRegister2(ReadRegister2),

        .WriteRegister(WriteRegister_WB),
        .WriteData(WriteData_WB),
        .RegWrite(RegWrite_WB),

        .clk(clk)
    );

    // Compare WB destination with Decode source registers
    comparator5 wb_A (
        .A(WriteRegister_WB),
        .B(ReadRegister1),
        .equal(wb_match_A)
    );

    comparator5 wb_B (
        .A(WriteRegister_WB),
        .B(ReadRegister2),
        .equal(wb_match_B)
    );

    // Do not bypass writes to X31
    comparator5 wb_zero (
        .A(WriteRegister_WB),
        .B(5'd31),
        .equal(wb_is_x31)
    );

    SLOWNOT n1 (wb_not_x31, wb_is_x31);

    SLOWAND wb_en (
        wb_bypass_enable,
        RegWrite_WB,
        wb_not_x31
    );

    SLOWAND bypass_en_A (
        bypass_A,
        wb_bypass_enable,
        wb_match_A
    );

    SLOWAND bypass_en_B (
        bypass_B,
        wb_bypass_enable,
        wb_match_B
    );

    mux2_64_1 bypass_mux_A (
        .sel(bypass_A),
        .i0(ReadData1),
        .i1(WriteData_WB),
        .out(bypassed_A)
    );

    mux2_64_1 bypass_mux_B (
        .sel(bypass_B),
        .i0(ReadData2),
        .i1(WriteData_WB),
        .out(bypassed_B)
    );

    // update ID/EX register input
    assign ID_EX_d.valid = IF_ID_q.valid;
    assign ID_EX_d.pc = IF_ID_q.pc;
    assign ID_EX_d.instruction = instruction;

    assign ID_EX_d.ReadRegister1 = ReadRegister1;
    assign ID_EX_d.ReadRegister2 = ReadRegister2;
    assign ID_EX_d.WriteRegister = WriteRegister;

    assign ID_EX_d.ReadData1 = bypassed_A;
    assign ID_EX_d.ReadData2 = bypassed_B;

    assign ID_EX_d.ctrl = ctrl;

endmodule

module decode_testbench import datastructs::*;
();

    parameter ClockDelay = 5000;

    logic clk;

    if_id_t IF_ID_q;
    id_ex_t ID_EX_d;

    logic [63:0] WriteData_WB;
    logic [4:0] WriteRegister_WB;
    logic RegWrite_WB;

    decode dut (
        .clk(clk),
        .IF_ID_q(IF_ID_q),

        .WriteData_WB(WriteData_WB),
        .WriteRegister_WB(WriteRegister_WB),
        .RegWrite_WB(RegWrite_WB),

        .ID_EX_d(ID_EX_d)
    );

    initial begin
        clk = 0;
        forever #(ClockDelay/2) clk = ~clk;
    end

    initial begin

        IF_ID_q = '0;

        // Initialize X1 = 10
        WriteRegister_WB = 5'd1;
        WriteData_WB = 64'd10;
        RegWrite_WB = 1;

        @(negedge clk);

        // Initialize X2 = 20
        WriteRegister_WB = 5'd2;
        WriteData_WB = 64'd20;

        @(negedge clk);

        // Initialize X3 = 0
        WriteRegister_WB = 5'd3;
        WriteData_WB = 64'd0;

        @(negedge clk);

        RegWrite_WB = 0;
        IF_ID_q.valid = 1;


        // ADDI X3, X1, #5
        IF_ID_q.pc = 64'd0;
        IF_ID_q.instruction = 32'h91001423;

        @(negedge clk);


        // ADDS X3, X1, X2
        IF_ID_q.pc = 64'd4;
        IF_ID_q.instruction = 32'hAB020023;

        @(negedge clk);


        // SUBS X3, X2, X1
        IF_ID_q.pc = 64'd8;
        IF_ID_q.instruction = 32'hEB010043;

        @(negedge clk);


        // LDUR X3, [X1, #8]
        IF_ID_q.pc = 64'd12;
        IF_ID_q.instruction = 32'hF8408023;

        @(negedge clk);


        // STUR X2, [X1, #0]
        IF_ID_q.pc = 64'd16;
        IF_ID_q.instruction = 32'hF8000022;

        @(negedge clk);


        // BL
        IF_ID_q.pc = 64'd20;
        IF_ID_q.instruction = 32'h94000000;

        @(negedge clk);


        // Test invalid instruction
        IF_ID_q.valid = 0;

        @(negedge clk);

        $stop;

    end

endmodule