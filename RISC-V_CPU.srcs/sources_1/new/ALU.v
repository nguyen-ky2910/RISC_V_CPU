`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2025 11:08:25 AM
// Design Name: 
// Module Name: ALU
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


module ALU(
    input [31:0] A, B,
    input [3:0] ALUControl,
    output Carry, OverFlow, Zero, Negative,
    output reg [31:0] Result
);
    wire Sub = (ALUControl == 4'b0001);
    wire Arithmetic = Sub || (ALUControl == 4'b0000);
    wire [31:0] B_eff = Sub ? ~B : B;
    wire [31:0] Sum;
    wire Cout;

    // Keep the carry bit. For subtraction Carry=1 means no borrow.
    assign {Cout, Sum} = {1'b0, A} + {1'b0, B_eff} + {32'b0, Sub};
    assign Carry = Arithmetic && Cout;
    assign OverFlow = Arithmetic && (A[31] == B_eff[31]) && (Sum[31] != A[31]);

    always @(*) begin
        case (ALUControl)
            4'b0000, 4'b0001: Result = Sum;                    // ADD, SUB
            4'b0010: Result = A & B;                           // AND
            4'b0011: Result = A | B;                           // OR
            4'b0100: Result = A ^ B;                           // XOR
            4'b0101: Result = {31'b0, $signed(A) < $signed(B)}; // SLT
            4'b0110: Result = A >> B[4:0];                     // SRL
            4'b0111: Result = $signed(A) >>> B[4:0];           // SRA
            4'b1000: Result = A << B[4:0];                     // SLL
            4'b1001: Result = {31'b0, A < B};                  // SLTU
            default: Result = 32'b0;
        endcase
    end

    assign Zero = (Result == 0);
    assign Negative = Result[31];
endmodule
