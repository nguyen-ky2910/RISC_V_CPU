`timescale 1ns / 1ps

// Add a byte offset to the program counter with 32-bit wraparound.
module pc_adder(
    input [31:0] a, b,
    output [31:0] c
);

    assign c = a + b;
endmodule
