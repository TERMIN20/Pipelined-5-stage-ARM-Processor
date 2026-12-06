`timescale 1ns/1ps

module mux2_1 (input wire sel, input wire i0, input wire i1, output wire out);
    wire selb;
    wire i0selb;
    wire i1sel;
    SLOWNOT n1 (selb, sel); 
    SLOWAND a1 (i0selb, i0, selb);
    SLOWAND a2 (i1sel, i1, sel);
    SLOWOR  o1 (out, i0selb, i1sel);    
endmodule

module mux2_64_1 (input wire sel, input wire[63:0] i0, input wire[63:0] i1, output wire[63:0] out);
    //2x64:1 mux, using 2:1 mux 
    genvar i;

    //generate 64 2:1 muxes
    generate 
        for(i = 0; i <64; i++) begin
            mux2_1 m1 (sel, i0[i], i1[i], out[i]);
        end
    endgenerate
endmodule

module mux4_64_1 (input wire [1:0] sel, input wire[3:0][63:0] in, output wire[63:0] out);
    //4x64:1 mux, using 2 2x64:1 muxes
    wire [1:0][63:0] out1;
    mux2_64_1 m1 (sel[0], in[0], in[1], out1[0]);
    mux2_64_1 m2 (sel[0], in[2], in[3], out1[1]);

    mux2_64_1 m3 (sel[1], out1[0], out1[1], out);
endmodule

module mux32_1 (input wire [4:0] sel, input wire [31:0][63:0] in, output wire [63:0] out);
    //32x64:1 mux, using 2x64:1 and 4x64:1 

    wire [15:0][63:0] out1;
    wire [3:0][63:0] out2;

    genvar i;

    generate
        //stage 1 is 16 2:1 muxes for sel[0]
        for (i = 0; i<16; i++) begin
            mux2_64_1 m (sel[0], in[i*2], in[2*i+1], out1[i]);
        end

        //stage 2 is 4 4:1 muxes for sel[2:1]
        for (i = 0; i<4; i++) begin
            mux4_64_1 m (sel[2:1], out1[i*4 +: 4], out2[i]);
        end
    endgenerate

    //stage 3 is one 4:1 mux for sel[4:3]
    mux4_64_1 m (sel[4:3], out2, out);

endmodule

module decoder5_32(input wire [4:0] sel, input wire en, output wire [31:0] out);
    genvar i, j;

    generate
        wire [4:0] selb;

        for (j = 0; j < 5; j++) begin
            SLOWNOT n (selb[j], sel[j]);
        end

        //generate checks for each register
        for (i = 0; i < 32; i++) begin
            wire [4:0] andbits;
            wire firsthalf;
            for (j = 0; j < 5; j++) begin
                if (i[j]) begin
                    assign andbits[j] = sel[j];
                end else begin
                    assign andbits[j] = selb[j];
                end
            end

            //break up and gate into two, to follow the 4 input limit
            and #50ps (firsthalf, andbits[2], andbits[1], andbits[0]);
            and #50ps (out[i], firsthalf, andbits[4], andbits[3], en);
        end
    endgenerate

endmodule

module SLOWNOT (output wire out, input wire in);
    not #50ps n1 (out, in);
endmodule

module SLOWOR (output wire out, input wire i1, input wire i2);
    or #50ps o1 (out, i1, i2);
endmodule

module SLOWAND (output wire out, input wire i1, input wire i2);
    and #50ps a1 (out, i1, i2);
endmodule

module SLOWXOR (output wire out, input wire i1, input wire i2);
    xor #50ps x1 (out, i1, i2);
endmodule

module mux2_1_testbench();
    parameter ClockDelay = 5000;
    logic clk;

    logic sel, i0, i1, out;

    mux2_1 m1 (sel, i0, i1, out);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        sel <= 0;

        @(posedge clk);
        i0 <= 0;
        i1 <= 0;
        @(posedge clk);
        i0 <= 1;
        i1 <= 0;
        @(posedge clk);
        i0 <= 0;
        i1 <= 1;
        @(posedge clk);
        i0 <= 1;
        i1 <= 1;
        @(posedge clk);

        sel <= 1;

        @(posedge clk);
        i0 <= 0;
        i1 <= 0;
        @(posedge clk);
        i0 <= 1;
        i1 <= 0;
        @(posedge clk);
        i0 <= 0;
        i1 <= 1;
        @(posedge clk);
        i0 <= 1;
        i1 <= 1;
        @(posedge clk);
    end

endmodule

module mux2_64_1_testbench();
    parameter ClockDelay = 5000;
    logic clk;

    logic sel;
    logic [63:0] i0, i1, out;

    mux2_64_1 m1 (sel, i0, i1, out);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        sel <= 0;

        @(posedge clk);
        //random 64 bits for each
        std::randomize(i0);
        std::randomize(i1);
        @(posedge clk);
        i0 <= 0;
        i1 <= 0;

        sel <= 1; 
        @(posedge clk);
        //random 64 bits for each
        std::randomize(i0);
        std::randomize(i1);
        @(posedge clk);
        i0 <= 0;
        i1 <= 0;

        $stop;
    end
endmodule

module mux4_64_1_testbench();
    parameter ClockDelay = 5000;
    logic clk;

    logic [1:0] sel;
    logic [63:0] out;
    logic [3:0] [63:0] in;

    mux4_64_1 m1 (sel, in, out);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        sel <= 2'b10;
        //random 64 bits for each
        @(posedge clk);
        in[0] <= 64'h00000000000000A0;
        in[1] <= 64'h00000000000000A1;
        in[2] <= 64'h00000000000000A2;
        in[3] <= 64'h00000000000000A3;
        sel <= 2'b00;
        @(posedge clk);
        for (int i = 0; i < 4; i++) begin
            @(posedge clk);
            sel <= sel + 1;
        end

        $stop;
    end

endmodule

module mux32_1_testbench();
    parameter ClockDelay = 5000;
    logic clk;

    logic [4:0] sel;
    logic [63:0] out;
    logic [31:0] [63:0] in;

    mux32_1 m1 (sel, in, out);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        //random 64 bits for each
        @(posedge clk);
        for (int i = 0; i < 32; i++) begin
            in[i] <= 64'h0000000000000000 + i;
        end
        sel <= 4'b0000;
        @(posedge clk);
        for (int i = 0; i < 32; i++) begin
            @(posedge clk);
            sel <= sel + 1;
        end

        $stop;
    end

endmodule

module decoder5_32_testbench();
    parameter ClockDelay = 5000;
    logic clk, en; 
    logic [31:0] out;

    logic [4:0] sel;

    decoder5_32 d1 (sel, en, out);

    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin

        @(posedge clk);
        en <= 1'b1;
        sel <= 4'b0000;
        @(posedge clk);
        for (int i = 0; i < 5; i++) begin
            @(posedge clk);
            sel <= sel + 1;
        end

        @(posedge clk);
        en <= 1'b0;
        for (int i = 0; i < 5; i++) begin
            @(posedge clk);
            sel <= sel + 1;
        end

        $stop;
    end

endmodule