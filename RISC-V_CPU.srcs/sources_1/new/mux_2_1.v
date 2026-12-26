`timescale 1ns / 1ps

// Select one of two 32-bit datapath values.
module mux_2_1(
    input [31:0] a, b,
    input s,
    output [31:0] c
);

    assign c = s ? b : a;

endmodule
