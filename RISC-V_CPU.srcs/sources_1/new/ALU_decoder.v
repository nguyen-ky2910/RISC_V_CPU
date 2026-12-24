`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2025 03:07:10 PM
// Design Name: 
// Module Name: ALU_decoder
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

// module nay se quyet dinh tong the cho ALU( cong, tru , and , or)
module ALU_decoder(
    input [6:0] Op, funct7,
    input [2:0] funct3,
    input [1:0] ALUOp,
    output reg [3:0] ALUControl
);
    always @(*) begin
        ALUControl = 4'b0000; // Base + offset for loads and stores
        if (ALUOp == 2'b01)
            ALUControl = 4'b0001;
        else if (ALUOp == 2'b10) begin
            case (funct3)
                // Bit 30 is part of the immediate in ADDI.
                3'b000: ALUControl = (Op[5] && funct7[5]) ? 4'b0001 : 4'b0000;
                3'b001: ALUControl = 4'b1000; // SLL
                3'b010: ALUControl = 4'b0101; // SLT
                3'b011: ALUControl = 4'b1001; // SLTU
                3'b100: ALUControl = 4'b0100; // XOR
                3'b101: ALUControl = funct7[5] ? 4'b0111 : 4'b0110; // SRA/SRL
                3'b110: ALUControl = 4'b0011; // OR
                3'b111: ALUControl = 4'b0010; // AND
                default: ALUControl = 4'b0000;
            endcase
        end
    end
endmodule
