`timescale 1ns / 1ps

// Generate the common pipeline controls for each supported opcode.
module main_decoder(
    input [6:0] Op,
    output RegWrite, MemWrite, Branch, ALUSrc, Jump, Jalr,
    output [1:0] ALUOp, ResultSrc,
    output [2:0] ImmSrc
);
    wire RegALU = (Op == 7'b0110011);
    wire ImmALU = (Op == 7'b0010011);
    wire Load   = (Op == 7'b0000011);
    wire Upper  = (Op == 7'b0110111) || (Op == 7'b0010111); // LUI, AUIPC
    wire Jal    = (Op == 7'b1101111);

    assign MemWrite  = (Op == 7'b0100011);
    assign Branch    = (Op == 7'b1100011);
    assign Jalr      = (Op == 7'b1100111);
    assign Jump      = Jal || Jalr;
    assign RegWrite  = RegALU || ImmALU || Load || Jump || Upper;
    assign ALUSrc    = ImmALU || Load || MemWrite || Upper || Jump;
    assign ResultSrc = Load ? 2'b01 : Jump ? 2'b10 : 2'b00;
    assign ALUOp     = (RegALU || ImmALU) ? 2'b10 : Branch ? 2'b01 : 2'b00;
    assign ImmSrc    = MemWrite ? 3'b001 : // S
                       Branch   ? 3'b010 : // B
                       Jal      ? 3'b011 : // J
                       Upper    ? 3'b100 : // U
                                  3'b000;  // I, including JALR
endmodule
