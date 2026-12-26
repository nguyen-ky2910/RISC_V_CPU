`timescale 1ns / 1ps

// Select the value returned to the register file and the forwarding network.
module instruction_writeback(
    input [1:0] ResultSrcW,
    input [31:0] PCPlus4W,
    input [31:0] ALU_ResultW,
    input [31:0] ReadDataW,
    output [31:0] ResultW
);

    assign ResultW = (ResultSrcW == 2'b00) ? ALU_ResultW :
                     (ResultSrcW == 2'b01) ? ReadDataW :
                     (ResultSrcW == 2'b10) ? PCPlus4W :
                     32'b0; // Reserved result source

endmodule
