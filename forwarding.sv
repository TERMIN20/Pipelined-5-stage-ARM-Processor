`timescale 1ns/1ps

module forwarding import datastructs::*;
(
    input id_ex_t ID_EX_q,
    input ex_mem_t EX_MEM_q,
    input mem_wb_t MEM_WB_q,

    output wire [63:0] forwarded_A,
    output wire [63:0] forwarded_B
);

    wire mem_match_A, mem_match_B;
    wire wb_match_A, wb_match_B;

    wire mem_is_x31, wb_is_x31;
    wire mem_not_x31, wb_not_x31;
    wire mem_not_load;

    wire mem_enable, wb_enable;

    wire forward_mem_A, forward_mem_B;
    wire forward_wb_A, forward_wb_B;

    wire [63:0] mem_forward_data;
    wire [63:0] wb_mux_A, wb_mux_B;


    // Compare EX/MEM destination with EX source registers
    comparator5 mem_A (
        .A(EX_MEM_q.WriteRegister),
        .B(ID_EX_q.ReadRegister1),
        .equal(mem_match_A)
    );

    comparator5 mem_B (
        .A(EX_MEM_q.WriteRegister),
        .B(ID_EX_q.ReadRegister2),
        .equal(mem_match_B)
    );


    // Compare MEM/WB destination with EX source registers
    comparator5 wb_A (
        .A(MEM_WB_q.WriteRegister),
        .B(ID_EX_q.ReadRegister1),
        .equal(wb_match_A)
    );

    comparator5 wb_B (
        .A(MEM_WB_q.WriteRegister),
        .B(ID_EX_q.ReadRegister2),
        .equal(wb_match_B)
    );


    // Check whether either destination is X31
    comparator5 mem_zero (
        .A(EX_MEM_q.WriteRegister),
        .B(5'd31),
        .equal(mem_is_x31)
    );

    comparator5 wb_zero (
        .A(MEM_WB_q.WriteRegister),
        .B(5'd31),
        .equal(wb_is_x31)
    );

    SLOWNOT n1 (mem_not_x31, mem_is_x31);
    SLOWNOT n2 (wb_not_x31, wb_is_x31);
    SLOWNOT n3 (mem_not_load, EX_MEM_q.MemRead);


    // forward en at each stage
    and #50ps mem_en (
        mem_enable,
        EX_MEM_q.valid,
        EX_MEM_q.RegWrite,
        mem_not_x31,
        mem_not_load
    );

    and #50ps wb_en (
        wb_enable,
        MEM_WB_q.valid,
        MEM_WB_q.RegWrite,
        wb_not_x31
    );


    // Forwarding select signals
    SLOWAND m1 (forward_mem_A, mem_enable, mem_match_A);
    SLOWAND m2 (forward_mem_B, mem_enable, mem_match_B);

    SLOWAND w1 (forward_wb_A, wb_enable, wb_match_A);
    SLOWAND w2 (forward_wb_B, wb_enable, wb_match_B);


    // EX/MEM forwarding value
    // Arithmetic: ALU result
    // BL: PC + 4
    mux2_64_1 mem_data_mux (
        .sel(EX_MEM_q.RegWriteSel[1]),
        .i0(EX_MEM_q.alu_result),
        .i1(EX_MEM_q.pc_plus4),
        .out(mem_forward_data)
    );


    // A
    mux2_64_1 wb_mux1 (
        .sel(forward_wb_A),
        .i0(ID_EX_q.ReadData1),
        .i1(MEM_WB_q.WriteData),
        .out(wb_mux_A)
    );

    mux2_64_1 mem_mux1 (
        .sel(forward_mem_A),
        .i0(wb_mux_A),
        .i1(mem_forward_data),
        .out(forwarded_A)
    );


    // B
    mux2_64_1 wb_mux2 (
        .sel(forward_wb_B),
        .i0(ID_EX_q.ReadData2),
        .i1(MEM_WB_q.WriteData),
        .out(wb_mux_B)
    );

    mux2_64_1 mem_mux2 (
        .sel(forward_mem_B),
        .i0(wb_mux_B),
        .i1(mem_forward_data),
        .out(forwarded_B)
    );

endmodule

// Compare two register addresses
module comparator5 (
    input wire [4:0] A,
    input wire [4:0] B,
    output wire equal
);

    wire [4:0] same;
    wire firsthalf;

    genvar i;

    generate
        for (i = 0; i < 5; i++) begin
            xnor #50ps x1 (same[i], A[i], B[i]);
        end
    endgenerate

    and #50ps a1 (firsthalf, same[0], same[1], same[2]);
    and #50ps a2 (equal, firsthalf, same[3], same[4]);

endmodule

module forwarding_testbench import datastructs::*;
();

    id_ex_t ID_EX_q;
    ex_mem_t EX_MEM_q;
    mem_wb_t MEM_WB_q;

    wire [63:0] forwarded_A;
    wire [63:0] forwarded_B;

    forwarding dut (
        .ID_EX_q(ID_EX_q),
        .EX_MEM_q(EX_MEM_q),
        .MEM_WB_q(MEM_WB_q),
        .forwarded_A(forwarded_A),
        .forwarded_B(forwarded_B)
    );

    initial begin

        ID_EX_q = '0;
        EX_MEM_q = '0;
        MEM_WB_q = '0;

        ID_EX_q.valid = 1;

        ID_EX_q.ReadRegister1 = 5'd3;
        ID_EX_q.ReadRegister2 = 5'd4;

        ID_EX_q.ReadData1 = 64'd10;
        ID_EX_q.ReadData2 = 64'd20;

        // A = 10, B = 20
        #1000;

        // A = 30, B = 20
        EX_MEM_q.valid = 1;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.WriteRegister = 5'd3;
        EX_MEM_q.alu_result = 64'd30;

        #1000;

        // A = 30, B = 40
        MEM_WB_q.valid = 1;
        MEM_WB_q.RegWrite = 1;
        MEM_WB_q.WriteRegister = 5'd4;
        MEM_WB_q.WriteData = 64'd40;

        #1000;


        // MEM should have priority
        // A = 30, B = 20
        MEM_WB_q.WriteRegister = 5'd3;

        #1000;


        // A = 40, B = 20
        EX_MEM_q.valid = 0;

        #1000;


        // A = 40, B = 20
        EX_MEM_q.valid = 1;
        EX_MEM_q.RegWrite = 0;

        #1000;

        // A = 0, B = 20
        ID_EX_q.ReadRegister1 = 5'd31;
        ID_EX_q.ReadData1 = 64'd0;

        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.WriteRegister = 5'd31;
        EX_MEM_q.alu_result = 64'd999;

        MEM_WB_q.WriteRegister = 5'd31;
        MEM_WB_q.WriteData = 64'd888;

        #1000;

        // A = 10, B = 20
        ID_EX_q.ReadRegister1 = 5'd3;
        ID_EX_q.ReadData1 = 64'd10;

        EX_MEM_q.WriteRegister = 5'd3;
        EX_MEM_q.MemRead = 1;
        EX_MEM_q.RegWriteSel = 2'b01;
        EX_MEM_q.alu_result = 64'd128;

        MEM_WB_q.valid = 0;

        #1000;

        // A = 55, B = 20
        EX_MEM_q.valid = 0;

        MEM_WB_q.valid = 1;
        MEM_WB_q.WriteRegister = 5'd3;
        MEM_WB_q.WriteData = 64'd55;

        #1000;

        // A = 104, B = 20
        MEM_WB_q.valid = 0;

        ID_EX_q.ReadRegister1 = 5'd30;

        EX_MEM_q.valid = 1;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.MemRead = 0;
        EX_MEM_q.WriteRegister = 5'd30;
        EX_MEM_q.RegWriteSel = 2'b10;
        EX_MEM_q.pc_plus4 = 64'd104;

        #1000;

        $stop;

    end

endmodule

