`timescale 1ns / 1ps

// Select the original operand, the WB value, or the most recent MEM result.
module mux_3_1(
    input [31:0] a, b, c,
    input [1:0] s,
    output [31:0] d
);

    assign d = (s == 2'b00) ? a :
               (s == 2'b01) ? b :
               (s == 2'b10) ? c : 32'b0;
endmodule
