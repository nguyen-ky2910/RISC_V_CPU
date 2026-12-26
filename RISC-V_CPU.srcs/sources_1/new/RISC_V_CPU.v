`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/20/2025 11:02:58 AM
// Design Name: 
// Module Name: RISC_V_CPU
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

module RISC_V_CPU(
    input clk, rst_n,

    // Sample each channel on a rising edge when its write enable is high.
    output TraceRegWrite,
    output [31:0] TracePC, TraceResult,
    output [4:0] TraceRD,
    output TraceMemWrite,
    output [31:0] TraceAddress, TraceData,
    output [1:0] TraceSize
);
 
    wire JalrE, PCSrcE, RegWriteW, RegWriteE, ALUSrcE, MemWriteE, JumpE, BranchE, RegWriteM, MemWriteM;
    wire [1:0] ResultSrcE, ResultSrcM, ResultSrcW;
    wire [3:0] ALUControlE;
    wire [4:0] RD_E, RD_M, RDW;
    wire [31:0] PCTargetE, InstrD, PCD, PCPlus4D, ResultW, RD1_E, RD2_E, Imm_Ext_E, PCE, PCPlus4E, PCPlus4M, WriteDataM, ALU_ResultM;
    wire [31:0] PCPlus4W, ALU_ResultW, ReadDataW;
    wire [4:0] RS1_E, RS2_E, RS1_D, RS2_D;
    wire StallF, StallD, FlushD, FlushE;
    wire [2:0] Funct3E, Funct3M;
    wire [1:0] ForwardBE, ForwardAE;
    
    // A write to x0 has no architectural effect. The PC belongs to the
    // instruction at WB, even when a branch has already redirected fetch.
    assign TraceRegWrite = rst_n && RegWriteW && (RDW != 0);
    assign TracePC = PCPlus4W - 32'd4;
    assign TraceRD = RDW;
    assign TraceResult = ResultW;

    // The store channel reports the unshifted source and byte address.
    // TraceSize encodes byte, halfword and word as 0, 1 and 2.
    assign TraceAddress = ALU_ResultM;
    assign TraceData = WriteDataM;
    assign TraceSize = Funct3M[1:0];

    instruction_fetch Fetch (
                        .FlushD(FlushD),
                        .StallF(StallF),
                        .StallD(StallD),
                        .clk(clk), 
                        .rst_n(rst_n), 
                        .PCSrcE(PCSrcE), 
                        .PCTargetE(PCTargetE), 
                        .InstrD(InstrD), 
                        .PCD(PCD), 
                        .PCPlus4D(PCPlus4D)
                    );

    instruction_decode Decode (
                        .Funct3E(Funct3E),
                        .JalrE(JalrE),
                        .FlushE(FlushE),
                        .RS1_D(RS1_D),
                        .RS2_D(RS2_D),
                        .clk(clk), 
                        .rst_n(rst_n), 
                        .InstrD(InstrD), 
                        .PCD(PCD), 
                        .PCPlus4D(PCPlus4D), 
                        .RegWriteW(RegWriteW), 
                        .RDW(RDW), 
                        .ResultW(ResultW), 
                        .RegWriteE(RegWriteE), 
                        .ALUSrcE(ALUSrcE), 
                        .MemWriteE(MemWriteE), 
                        .ResultSrcE(ResultSrcE),
                        .JumpE ( JumpE),
                        .BranchE(BranchE),  
                        .ALUControlE(ALUControlE), 
                        .RD1_E(RD1_E), 
                        .RD2_E(RD2_E), 
                        .Imm_Ext_E(Imm_Ext_E), 
                        .RD_E(RD_E), 
                        .PCE(PCE), 
                        .PCPlus4E(PCPlus4E),
                        .RS1_E(RS1_E),
                        .RS2_E(RS2_E)
                    );

    instruction_execute Execute (
                        .Funct3M(Funct3M),
                        .Funct3E(Funct3E),
                        .JalrE(JalrE),
                        .clk(clk), 
                        .rst_n(rst_n), 
                        .RegWriteE(RegWriteE), 
                        .ALUSrcE(ALUSrcE), 
                        .MemWriteE(MemWriteE), 
                        .ResultSrcE(ResultSrcE), 
                        .JumpE (JumpE),
                        .BranchE(BranchE), 
                        .ALUControlE(ALUControlE), 
                        .RD1_E(RD1_E), 
                        .RD2_E(RD2_E), 
                        .Imm_Ext_E(Imm_Ext_E), 
                        .RD_E(RD_E), 
                        .PCE(PCE), 
                        .PCPlus4E(PCPlus4E), 
                        .PCSrcE(PCSrcE), 
                        .PCTargetE(PCTargetE), 
                        .RegWriteM(RegWriteM), 
                        .MemWriteM(MemWriteM), 
                        .ResultSrcM(ResultSrcM), 
                        .RD_M(RD_M), 
                        .PCPlus4M(PCPlus4M), 
                        .WriteDataM(WriteDataM), 
                        .ALU_ResultM(ALU_ResultM),
                        .ResultW(ResultW),
                        .ForwardA_E(ForwardAE),
                        .ForwardB_E(ForwardBE)
                    );
    
    instruction_memory Memory (
                        .StoreValidM(TraceMemWrite),
                        .Funct3M(Funct3M),
                        .clk(clk), 
                        .rst_n(rst_n), 
                        .RegWriteM(RegWriteM), 
                        .MemWriteM(MemWriteM), 
                        .ResultSrcM(ResultSrcM), 
                        .RD_M(RD_M), 
                        .PCPlus4M(PCPlus4M), 
                        .WriteDataM(WriteDataM), 
                        .ALU_ResultM(ALU_ResultM), 
                        .RegWriteW(RegWriteW), 
                        .ResultSrcW(ResultSrcW), 
                        .RD_W(RDW), 
                        .PCPlus4W(PCPlus4W), 
                        .ALU_ResultW(ALU_ResultW), 
                        .ReadDataW(ReadDataW)
                    );

    instruction_writeback WriteBack (
                        .ResultSrcW(ResultSrcW), 
                        .PCPlus4W(PCPlus4W), 
                        .ALU_ResultW(ALU_ResultW), 
                        .ReadDataW(ReadDataW), 
                        .ResultW(ResultW)
                    );

    hazard_unit Hazard_Unit (
                        .PCSrcE(PCSrcE),
                        .FlushD(FlushD),
                        .Rs1_D(RS1_D),
                        .Rs2_D(RS2_D),
                        .RD_E(RD_E),
                        .ResultSrcE(ResultSrcE),
                        .ResultSrcM(ResultSrcM),
                        .StallF(StallF),
                        .StallD(StallD),
                        .FlushE(FlushE),
                        .rst_n(rst_n), 
                        .RegWriteM(RegWriteM), 
                        .RegWriteW(RegWriteW), 
                        .RD_M(RD_M), 
                        .RD_W(RDW), 
                        .Rs1_E(RS1_E), 
                        .Rs2_E(RS2_E), 
                        .ForwardAE(ForwardAE), 
                        .ForwardBE(ForwardBE)
                        );
endmodule
