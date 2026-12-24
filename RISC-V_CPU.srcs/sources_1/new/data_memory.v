`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2025 06:51:17 PM
// Design Name: 
// Module Name: data_memory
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



module data_memory(
    input clk, rst_n, WE,
    input [2:0] Funct3M,
    input [31:0] A, WD,
    output AccessOK,
    output reg [31:0] RD
);
    reg [31:0] mem[0:255];
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'b0;
    end

    // Little endian, 1 KiB. Never alias an invalid address onto another word.
    wire [7:0] index = A[9:2];
    wire [4:0] byteShift = {A[1:0], 3'b000};
    wire [4:0] halfShift = {A[1], 4'b0000};
    wire [31:0] wordData = mem[index];
    wire [7:0] byteData = wordData[byteShift +: 8];
    wire [15:0] halfData = wordData[halfShift +: 16];
    wire aligned = (Funct3M[1:0] == 2'b00) ||
                   (Funct3M[1:0] == 2'b01 && !A[0]) ||
                   (Funct3M == 3'b010 && A[1:0] == 0);
    assign AccessOK = rst_n && (A[31:10] == 0) && aligned && !(WE && Funct3M[2]);

    always @(posedge clk) begin
        if (WE && AccessOK) begin
            case (Funct3M)
                3'b000: mem[index][byteShift +: 8]  <= WD[7:0];  // SB
                3'b001: mem[index][halfShift +: 16] <= WD[15:0]; // SH
                3'b010: mem[index]                  <= WD;       // SW
            endcase
        end
    end

    always @(*) begin
        RD = 32'b0;
        if (AccessOK) begin
            case (Funct3M)
                3'b000: RD = {{24{byteData[7]}}, byteData};  // LB
                3'b001: RD = {{16{halfData[15]}}, halfData}; // LH
                3'b010: RD = wordData;                      // LW
                3'b100: RD = {24'b0, byteData};              // LBU
                3'b101: RD = {16'b0, halfData};              // LHU
                default: RD = 32'b0;
            endcase
        end
    end
endmodule
