`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2025 03:28:24 PM
// Design Name: 
// Module Name: control_unit_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module control_unit_top(
    input [6:0]Op,funct7, 
    input [2:0]funct3, 
    output RegWrite,ALUSrc,MemWrite,Branch, Jump, Jalr,
    output [2:0] ImmSrc,
    output [1:0] ResultSrc,
    output [3:0]ALUControl
    );
    wire [1:0]ALUOp;
    
    // Unsupported encodings have no architectural side effects.
    reg ValidEncoding;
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
            default: ValidEncoding = 1'b1; // main_decoder ignores unknown opcodes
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
                            .funct7(funct7),
                            .Op(Op),
                            .ALUControl(ALUControl)
    );

endmodule
