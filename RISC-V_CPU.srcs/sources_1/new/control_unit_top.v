`timescale 1ns / 1ps

// Qualify instruction encodings before enabling register or memory writes.
module control_unit_top(
    input [6:0] Op, funct7,
    input [2:0] funct3,
    output RegWrite, ALUSrc, MemWrite, Branch, Jump, Jalr,
    output reg ValidEncoding,
    output [2:0] ImmSrc,
    output [1:0] ResultSrc,
    output [3:0] ALUControl
);

    wire [1:0] ALUOp;

    // Unsupported encodings have no architectural side effects.
    always @(*) begin
        case (Op)
            7'b0110011: ValidEncoding = (funct7 == 0) ||
                (funct7 == 7'b0100000 && (funct3 == 0 || funct3 == 5));
            7'b0010011: ValidEncoding = (funct3 != 1 && funct3 != 5) ||
                (funct7 == 0) || (funct3 == 5 && funct7 == 7'b0100000);
            7'b1100111: ValidEncoding = (funct3 == 0);
            7'b1100011: ValidEncoding = (funct3[2:1] != 2'b01);
            7'b0000011: ValidEncoding = (funct3 <= 2 || funct3 == 4 || funct3 == 5);
            7'b0100011: ValidEncoding = (funct3 <= 2);
            7'b0110111, 7'b0010111, 7'b1101111: ValidEncoding = 1'b1;
            // All accesses complete in order in this single-core RAM system.
            // FENCE therefore retires without issuing a memory operation.
            7'b0001111: ValidEncoding = (funct3 == 0);
            default: ValidEncoding = 1'b0;
        endcase
    end

    main_decoder Main_Decoder(
        .Op(ValidEncoding ? Op : 7'b0),
        .RegWrite(RegWrite),
        .ImmSrc(ImmSrc),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .Jump(Jump),
        .Jalr(Jalr),
        .Branch(Branch),
        .ALUSrc(ALUSrc),
        .ALUOp(ALUOp)
    );

    ALU_decoder ALU_Decoder(
        .ALUOp(ALUOp),
        .funct3(funct3),
        .Funct7Bit5(funct7[5]),
        .Op5(Op[5]),
        .ALUControl(ALUControl)
    );

endmodule
