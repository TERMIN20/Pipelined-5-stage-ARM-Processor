`timescale 1ns/1ps

module pc (input wire [63:0] pc_next, input wire clk, input wire reset, output wire [63:0] pc_current); //updates PC per clk cycle
  
    genvar i;

    generate
        for (i = 0; i < 64; i++) begin : pc_ff
            D_FF ff (
                .q(pc_current[i]),
                .d(pc_next[i]),
                .reset(reset),
                .clk(clk)
            );
        end
    endgenerate

endmodule

module pc_n (
    input wire [63:0] pc_current,
    input wire [63:0] branch_reg,
    input wire [18:0] Imm19,
    input wire [25:0] Imm26,
    input wire [1:0] PCsel,
    input wire ImmSel,

    output wire [63:0] pc_next,
    output wire [63:0] pc_plus4 //for BL 
); //calculates next PC

    wire [63:0] br_add;
    wire [63:0] pc_br;

    //calculate pc_br
    mux2_64_1 m1 (.sel(ImmSel), .i0({{36{Imm26[25]}}, Imm26, 2'b00}), .i1({{43{Imm19[18]}}, Imm19, 2'b00}), .out(br_add));

    adder64 a1 (.i0(pc_current), .i1(br_add), .SUB(1'b0), .out(pc_br), .carry_out(), .overflow());

    //calculate pc_plus4
    adder64 a2 (.i0(pc_current), .i1(64'd4), .SUB(1'b0), .out(pc_plus4), .carry_out(), .overflow());

    mux4_64_1 m2 (.sel(PCsel), .in({{64{1'b0}}, branch_reg, pc_br, pc_plus4}), .out(pc_next));

endmodule


module pc_n_testbench ();


    parameter ClockDelay = 5000;
    
    logic [63:0] pc_current;
    logic [63:0] branch_reg;
    logic [18:0] Imm19;
    logic [25:0] Imm26;
    logic [1:0] PCsel;
    logic ImmSel, clk;

    logic [63:0] pc_next, pc_plus4;

    pc_n dut (pc_current, branch_reg, Imm19, Imm26, PCsel, ImmSel, pc_next, pc_plus4);
    
    initial begin // Set up the clock
		clk <= 0;
		forever #(ClockDelay/2) clk <= ~clk;
	end

    initial begin
        @(posedge clk);
        pc_current <= {64{1'b0}};
        branch_reg <= 64'd10;
        Imm19 <= 19'd19;
        Imm26 <= 26'(-5);
        PCsel <= 0;
        ImmSel <= 0;

         @(posedge clk);
        for (int i = 0; i < 4; i++) begin
            @(posedge clk);
            PCsel <= PCsel + 1;
            ImmSel <= 1;
            @(posedge clk);
            ImmSel <= 0;
        end

        $stop;
    end


endmodule