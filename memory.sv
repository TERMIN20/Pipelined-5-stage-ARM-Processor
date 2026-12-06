`timescale 1ns/1ps

module memory import datastructs::*;
(
    input logic clk,

    input ex_mem_t EX_MEM_q,

    output mem_wb_t MEM_WB_d
);


    wire [63:0] mem_read_data;
    wire [63:0] WriteData;

    wire mem_write_enable;
    wire mem_read_enable;

    // stop invalid instructions from accessing memory
    SLOWAND mem_write_gate (
        mem_write_enable,
        EX_MEM_q.valid,
        EX_MEM_q.MemWrite
    );

    SLOWAND mem_read_gate (
        mem_read_enable,
        EX_MEM_q.valid,
        EX_MEM_q.MemRead
    );


    // Data memory
    datamem d1 (
        .address(EX_MEM_q.alu_result),
        .write_enable(mem_write_enable),
        .read_enable(mem_read_enable),
        .write_data(EX_MEM_q.store_data),
        .clk(clk),
        .xfer_size(4'd8),
        .read_data(mem_read_data)
    );


    // Select final writeback value 00 - ALU result, 01 - Memory output, 10 - PC + 4
    mux4_64_1 WB_mux (
        .sel(EX_MEM_q.RegWriteSel),
        .in({
            64'b0,
            EX_MEM_q.pc_plus4,
            mem_read_data,
            EX_MEM_q.alu_result
        }),
        .out(WriteData)
    );


    // update MEM/WB register input
    assign MEM_WB_d.valid = EX_MEM_q.valid;

    assign MEM_WB_d.WriteData = WriteData;

    assign MEM_WB_d.WriteRegister = EX_MEM_q.WriteRegister;

    assign MEM_WB_d.RegWrite = EX_MEM_q.RegWrite;

endmodule

module memory_testbench import datastructs::*;
();

    parameter ClockDelay = 5000;

    logic clk;

    ex_mem_t EX_MEM_q;
    mem_wb_t MEM_WB_d;

    memory dut (
        .clk(clk),
        .EX_MEM_q(EX_MEM_q),
        .MEM_WB_d(MEM_WB_d)
    );

    initial begin
        clk = 0;
        forever #(ClockDelay/2) clk = ~clk;
    end

    initial begin

        EX_MEM_q = '0;

        EX_MEM_q.valid = 1;
        EX_MEM_q.alu_result = 64'd25;
        EX_MEM_q.WriteRegister = 5'd1;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.RegWriteSel = 2'b00;

        @(negedge clk);

        EX_MEM_q = '0;
        EX_MEM_q.valid = 1;
        EX_MEM_q.alu_result = 64'd8;
        EX_MEM_q.store_data = 64'd100;
        EX_MEM_q.MemWrite = 1;

        @(negedge clk);


        EX_MEM_q = '0;
        EX_MEM_q.valid = 1;
        EX_MEM_q.alu_result = 64'd8;
        EX_MEM_q.MemRead = 1;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.WriteRegister = 5'd2;
        EX_MEM_q.RegWriteSel = 2'b01;

        @(negedge clk);

        EX_MEM_q = '0;
        EX_MEM_q.valid = 1;
        EX_MEM_q.pc_plus4 = 64'd104;
        EX_MEM_q.WriteRegister = 5'd30;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.RegWriteSel = 2'b10;

        @(negedge clk);


        // Invalid store
        EX_MEM_q = '0;
        EX_MEM_q.valid = 0;
        EX_MEM_q.alu_result = 64'd8;
        EX_MEM_q.store_data = 64'd999;
        EX_MEM_q.MemWrite = 1;

        @(negedge clk);

        EX_MEM_q = '0;
        EX_MEM_q.valid = 1;
        EX_MEM_q.alu_result = 64'd8;
        EX_MEM_q.MemRead = 1;
        EX_MEM_q.RegWrite = 1;
        EX_MEM_q.WriteRegister = 5'd3;
        EX_MEM_q.RegWriteSel = 2'b01;

        @(negedge clk);

        $stop;

    end

endmodule