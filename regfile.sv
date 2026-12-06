module regfile (
    output wire [63:0] ReadData1,
    output wire [63:0] ReadData2,
    input  wire [63:0] WriteData,
    input  wire [4:0] ReadRegister1,
    input  wire [4:0] ReadRegister2,
    input  wire [4:0] WriteRegister,
    input  wire RegWrite,
    input  wire clk
    );

    wire [31:0] write_en;
    wire [31:0][63:0] registers;

    // decode write port and send enable
    decoder5_32 d1 (
        WriteRegister,
        RegWrite,
        write_en
    );

    genvar i;

    // generate 32 registers
    generate
        for (i = 0; i < 31; i++) begin
            reg64 r (
                WriteData,
                write_en[i],
                registers[i],
                clk
            );
        end
    endgenerate

    assign registers[31] = 64'b0;

    // two read ports
    mux32_1 m1 (
        ReadRegister1,
        registers,
        ReadData1
    );

    mux32_1 m2 (
        ReadRegister2,
        registers,
        ReadData2
    );
    
endmodule

module reg64 (
    input  wire [63:0] WriteData,
    input  wire WriteEn,
    output wire [63:0] ReadData,
    input  wire clk
    );

    parameter ClockDelay = 5000;

    wire [63:0] d, q;
    wire reset;

    //connect 2x64:1 mux to add enable functionality
    mux2_64_1 m1 (WriteEn, q, WriteData, d);

    genvar i;

    //create array of 64 D FFs
    generate
        for(i = 0; i < 64; i++) begin
            D_FF di (q[i], d[i], 1'b0, clk);
        end
    endgenerate

    assign ReadData = q;

endmodule

module reg64_testbench();
    parameter ClockDelay = 5000;
    logic [63:0] WriteData, ReadData;
    logic WriteEn, clk;

    reg64 r1 (WriteData, WriteEn, ReadData, clk);

    initial begin 
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        @(posedge clk);
        WriteEn <= 1; 
        WriteData <= 64'h1230010204080001;
        @(posedge clk);
        WriteEn <= 0;
        WriteData <= 0;
        @(posedge clk);
        WriteEn <= 0;
        WriteData <= 64'h2325510505050001;
        @(posedge clk);
        WriteEn <= 1;
        WriteData <= 64'h2325510505050001;
    end

endmodule

module regfile_testbench();
    parameter ClockDelay = 5000;

    logic clk, RegWrite;
    logic [63:0] WriteData, ReadData1, ReadData2;
    logic [4:0] ReadRegister1, ReadRegister2, WriteRegister;

    regfile r1 (
        ReadData1,
        ReadData2,
        WriteData,
        ReadRegister1,
        ReadRegister2,
        WriteRegister,
        RegWrite,
        clk
    );

    initial begin 
        clk <= 0;
        forever #(ClockDelay/2) clk <= ~clk;
    end

    initial begin
        RegWrite <= 0;
        WriteData <= 0;
        WriteRegister <= 0;
        ReadRegister1 <= 0;
        ReadRegister2 <= 0;

        @(negedge clk);
        RegWrite <= 1;
        WriteRegister <= 5'd1;
        WriteData <= 64'h1111111111111111;


        @(negedge clk);
        WriteRegister <= 5'd2;
        WriteData <= 64'h2222222222222222;

        @(negedge clk);
        WriteRegister <= 5'd3;
        WriteData <= 64'h3333333333333333;

        @(negedge clk);
        RegWrite <= 0;

        ReadRegister1 <= 5'd1;
        ReadRegister2 <= 5'd2;

        @(negedge clk);
        ReadRegister1 <= 5'd2;
        ReadRegister2 <= 5'd3;

        @(negedge clk);
        ReadRegister1 <= 5'd31;
        ReadRegister2 <= 5'd1;

        @(negedge clk);
        $stop;
    end

endmodule