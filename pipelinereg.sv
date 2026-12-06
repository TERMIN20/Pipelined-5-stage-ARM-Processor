`timescale 1ns/1ps

module pipelinereg #(
    parameter WIDTH = 64
)(
    input wire clk,
    input wire reset,
    input wire [WIDTH-1:0] d,
    output wire [WIDTH-1:0] q
);

    genvar i;

    generate
        for (i = 0; i < WIDTH; i++) begin
            D_FF ff (
                .q(q[i]),
                .d(d[i]),
                .reset(reset),
                .clk(clk)
            );
        end
    endgenerate

endmodule