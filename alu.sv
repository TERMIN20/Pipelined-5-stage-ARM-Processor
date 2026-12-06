`timescale 1ns/1ps

module alu (input wire [63:0] A, input wire [63:0] B, input wire [2:0] cntrl, output wire [63:0] result, output wire negative, output wire zero, output wire overflow, output wire carry_out);

    wire [63:0] add_out, and_out, or_out, xor_out, logic_mux, arithmetic_mux;

    //adder
    adder64 a1 (
        .i0(A),
        .i1(B),
        .SUB(cntrl[0]),
        .out(add_out),
        .carry_out(carry_out),
        .overflow(overflow)
    );

    //and, or, xor gates generate
    genvar i;

    generate
        for (i = 0; i < 64; i++) begin
            SLOWOR o1 (or_out[i], A[i], B[i]);
            SLOWAND a1 (and_out[i], A[i], B[i]);
            SLOWXOR x1 (xor_out[i], A[i], B[i]);   
        end
    endgenerate

    //cntrl mux (8:1) through two 4:1 and one 2:
    
    // arithmetic 00 = B, 01 = unused, 10 = ADD, 11 = SUB
    mux4_64_1 m1 (.sel(cntrl[1:0]), .in({add_out, add_out, 64'b0, B}), .out(arithmetic_mux));

    //logical 00 = AND, 01 = OR, 10 = XOR, 11 = unused
    mux4_64_1 m2 (.sel(cntrl[1:0]), .in({64'b0, xor_out, or_out, and_out}), .out(logic_mux));

    // 0 - Arithmetic, 1 - Logical
    mux2_64_1 m3 (.sel(cntrl[2]), .i0(arithmetic_mux), .i1(logic_mux), .out(result));

    //flags - negative and zero remaining

    //negative flag
    assign negative = result[63]; //MSB of result

    //zero flag - or tree, and then inverted at the end
    wire [31:0] level1;
    wire [15:0] level2;
    wire [7:0] level3;
    wire [3:0] level4;
    wire [1:0] level5;
    wire final_or;

    genvar j;
    generate 
        for (j = 0; j < 32; j++) begin
            SLOWOR o1 (level1[j], result[2*j], result[2*j+1]);
        end

        for (j = 0; j < 16; j++) begin
            SLOWOR o1 (level2[j], level1[2*j], level1[2*j+1]);
        end

        for (j = 0; j < 8; j++) begin
            SLOWOR o1 (level3[j], level2[2*j], level2[2*j+1]);
        end

        for (j = 0; j < 4; j++) begin
            SLOWOR o1 (level4[j], level3[2*j], level3[2*j+1]);
        end

        for (j = 0; j < 2; j++) begin
            SLOWOR o1 (level5[j], level4[2*j], level4[2*j+1]);
        end
    endgenerate

    SLOWOR o_final (final_or, level5[0], level5[1]);
    SLOWNOT n1 (zero, final_or);
    

endmodule

//full adder for 64 bit bus
module adder64 (input wire [63:0] i0, input wire [63:0] i1, input wire SUB, output wire [63:0] out, output wire carry_out, output wire overflow);
    //64 of the full adder! with subtract 

    genvar i;
    wire [63:0] i1sub, cout;

    generate

        //invert i1 if subtract
        for (i = 0; i < 64; i++) begin
            SLOWXOR x1 (i1sub[i], i1[i], SUB);
        end

        full_adder f0 (i0[0], i1sub[0], SUB, out[0], cout[0]);
        for (i = 1; i<64; i++) begin
            full_adder f1 (i0[i], i1sub[i], cout[i-1], out[i], cout[i]);
        end
    endgenerate

    //assign cout, overflow, etc

    assign carry_out = cout[63];
    //check for overflow (if carry in and carry out for MSB are not the same)
    SLOWXOR x2 (overflow, cout[63], cout[62]);

    
endmodule

module full_adder (input wire i0, input wire i1, input wire cin, output wire out, output wire cout);
    wire cout1;
    wire cout2;
    wire cout3;

    //output is xor of inputs
    xor #50ps x1 (out, i0, i1, cin);

    //carry out is i1&i0 | i1&cin | i0&cin
    SLOWAND s1 (cout1, i0, i1);
    SLOWAND s2 (cout2, i0, cin);
    SLOWAND s3 (cout3, i1, cin);

    or #50ps o1 (cout, cout1, cout2, cout3);

endmodule

module full_adder_testbench ();
    parameter ClockDelay = 5000;
    logic clk, i0, i1, cin;
    wire out, cout;

    full_adder dut (i0, i1, cin, out, cout);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        @(posedge clk);

        for (int i = 0; i < 8; i++) begin
            {i0, i1, cin} = i;
            @(posedge clk);
        end
        $stop;
    end
endmodule

module adder64_testbench ();
    parameter ClockDelay = 5000;
    logic clk, SUB, overflow;
    logic [63:0] i0, i1;
    wire [63:0] out;
    wire cout;

    adder64 dut (i0, i1, SUB, out, cout, overflow);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        @(posedge clk);
        // addition: 10 + 20 
        i0 = 64'd10;
        i1 = 64'd20;
        SUB = 0;
        @(posedge clk);


        // subtraction 20 - 10
        i0 = 64'd20;
        i1 = 64'd10;
        SUB = 1;
        @(posedge clk);

        // subtraction 10 - 20
        i0 = 64'd10;
        i1 = 64'd20;
        SUB = 1;
        @(posedge clk);

        //carry out
        i0 = 64'hFFFFFFFFFFFFFFFF;
        i1 = 64'd1;
        SUB = 0;
        @(posedge clk);

        // addition overflow
        i0 = 64'h7FFFFFFFFFFFFFFF;
        i1 = 64'd1;
        SUB = 0;
        @(posedge clk);

        // subtraction overflow
        i0 = 64'h8000000000000000;
        i1 = 64'd1;
        SUB = 1;
        @(posedge clk);

        $stop;
    end
endmodule