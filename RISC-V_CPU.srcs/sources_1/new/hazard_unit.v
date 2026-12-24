`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/20/2025 09:50:32 AM
// Design Name: 
// Module Name: hazard_unit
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


module hazard_unit(
    input rst_n, RegWriteM, RegWriteW, PCSrcE,
    input [4:0] RD_E, RD_M, RD_W, Rs1_D, Rs2_D, Rs1_E, Rs2_E,
    input [1:0] ResultSrcE, ResultSrcM,
    output StallF, StallD, FlushD, FlushE,
    output [1:0] ForwardAE, ForwardBE
);
    // The EX/MEM ALU value of a load is its address. Wait for data in WB.
    wire LoadUse = (ResultSrcE == 2'b01) && (RD_E != 0) &&
                   ((RD_E == Rs1_D) || (RD_E == Rs2_D));

    // A taken transfer discards both younger instructions.
    assign FlushD = rst_n && PCSrcE;
    assign StallF = rst_n && LoadUse && !PCSrcE;
    assign StallD = StallF;
    assign FlushE = StallF || FlushD;

    wire ForwardM = RegWriteM && (RD_M != 0) && (ResultSrcM == 2'b00);
    wire ForwardW = RegWriteW && (RD_W != 0);
    assign ForwardAE = !rst_n ? 2'b00 :
                       (ForwardM && RD_M == Rs1_E) ? 2'b10 :
                       (ForwardW && RD_W == Rs1_E) ? 2'b01 : 2'b00;
    assign ForwardBE = !rst_n ? 2'b00 :
                       (ForwardM && RD_M == Rs2_E) ? 2'b10 :
                       (ForwardW && RD_W == Rs2_E) ? 2'b01 : 2'b00;
endmodule
