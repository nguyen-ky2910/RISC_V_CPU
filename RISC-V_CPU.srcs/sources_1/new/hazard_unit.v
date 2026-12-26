`timescale 1ns / 1ps

// Resolve data dependencies and discard younger instructions on a redirect.
module hazard_unit(
    input rst_n, RegWriteM, RegWriteW, PCSrcE, Stop,
    input [4:0] RD_E, RD_M, RD_W, Rs1_D, Rs2_D, Rs1_E, Rs2_E,
    input [1:0] ResultSrcE, ResultSrcM,
    output StallF, StallD, FlushD, FlushE,
    output [1:0] ForwardAE, ForwardBE
);
    // The EX/MEM ALU value of a load is its address. Wait for data in WB.
    wire LoadUse = (ResultSrcE == 2'b01) && (RD_E != 0) &&
                   ((RD_E == Rs1_D) || (RD_E == Rs2_D));

    // A trap freezes the PC and clears both younger slots. A redirect
    // clears the same slots but allows the target address to enter the PC.
    // Only a load dependency keeps the current decode instruction alive.
    assign FlushD = rst_n && (Stop || PCSrcE);
    assign StallD = rst_n && !FlushD && LoadUse;
    assign StallF = rst_n && (Stop || StallD);
    assign FlushE = StallD || FlushD;

    wire ForwardM = RegWriteM && (RD_M != 0) && (ResultSrcM == 2'b00);
    wire ForwardW = RegWriteW && (RD_W != 0);
    assign ForwardAE = !rst_n ? 2'b00 :
                       (ForwardM && RD_M == Rs1_E) ? 2'b10 :
                       (ForwardW && RD_W == Rs1_E) ? 2'b01 : 2'b00;
    assign ForwardBE = !rst_n ? 2'b00 :
                       (ForwardM && RD_M == Rs2_E) ? 2'b10 :
                       (ForwardW && RD_W == Rs2_E) ? 2'b01 : 2'b00;
endmodule
