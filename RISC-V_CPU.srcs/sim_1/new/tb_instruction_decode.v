`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2025 05:01:53 PM
// Design Name: 
// Module Name: tb_instruction_decode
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


module tb_instruction_decode;

    // 1. Khai báo tín hi?u Input (reg) và Output (wire)
    reg clk;
    reg rst_n;
    
    // Tín hi?u t? giai ?o?n Writeback (?? gi? l?p vi?c ghi vào Register File)
    reg RegWriteW;
    reg [4:0] RDW;
    reg [31:0] ResultW;

    // Tín hi?u t? giai ?o?n Fetch (L?nh và PC)
    reg [31:0] InstrD;
    reg [31:0] PCD;
    reg [31:0] PCPlus4D;

    // Các tín hi?u Output c?n quan sát (Execute Stage)
    wire RegWriteE, ALUSrcE, MemWriteE, JumpE, BranchE;
    wire [1:0] ResultSrcE;
    wire [3:0] ALUControlE;
    wire [31:0] RD1_E, RD2_E, Imm_Ext_E;
    wire [4:0] RS1_E, RS2_E, RD_E;
    wire [31:0] PCE, PCPlus4E;

    // 2. Kh?i t?o DUT (Device Under Test)
    instruction_decode caoky (
        .FlushE(1'b0),
        .clk(clk), 
        .rst_n(rst_n), 
        .RegWriteW(RegWriteW), 
        .RDW(RDW), 
        .InstrD(InstrD), 
        .PCD(PCD), 
        .PCPlus4D(PCPlus4D), 
        .ResultW(ResultW), 
        .RegWriteE(RegWriteE), 
        .ALUSrcE(ALUSrcE), 
        .MemWriteE(MemWriteE), 
        .ResultSrcE(ResultSrcE), 
        .BranchE(BranchE),
        .JumpE(JumpE),
        .ALUControlE(ALUControlE), 
        .RD1_E(RD1_E), 
        .RD2_E(RD2_E), 
        .Imm_Ext_E(Imm_Ext_E), 
        .RS1_E(RS1_E), 
        .RS2_E(RS2_E), 
        .RD_E(RD_E), 
        .PCE(PCE), 
        .PCPlus4E(PCPlus4E)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Drive on falling edges, sample after the ID/EX register updates.
    task decode;
        input [31:0] instruction;
        begin
            InstrD = instruction;
            @(negedge clk);
            PCD = PCD + 4;
            PCPlus4D = PCPlus4D + 4;
        end
    endtask

    initial begin
        rst_n = 0;
        RegWriteW = 0;
        RDW = 0;
        ResultW = 0;
        InstrD = 0;
        PCD = 0;
        PCPlus4D = 4;
        @(negedge clk);
        rst_n = 1;
        RegWriteW = 1;
        RDW = 1; ResultW = 15;
        @(negedge clk);
        RDW = 2; ResultW = 25;
        @(negedge clk);
        RegWriteW = 0;

        decode(32'h002081b3); // add x3,x1,x2
        if ({RD1_E, RD2_E, RD_E} !== {32'd15, 32'd25, 5'd3} ||
            RegWriteE !== 1 || ALUSrcE !== 0 || ALUControlE !== 0)
            $fatal(1, "ADD decode");
        decode(32'hffb08213); // addi x4,x1,-5
        if (Imm_Ext_E !== -32'd5 || ALUSrcE !== 1 || ALUControlE !== 0)
            $fatal(1, "ADDI decode");
        decode(32'h00208463); // beq x1,x2,+8
        if (BranchE !== 1 || RegWriteE !== 0 || JumpE !== 0 ||
            Imm_Ext_E !== 8 || ALUControlE !== 1)
            $fatal(1, "BEQ must compare registers");
        decode(32'h0040a183); // lw x3,4(x1)
        if (ALUControlE !== 0 || ALUSrcE !== 1 || ResultSrcE !== 2'b01 ||
            RegWriteE !== 1 || MemWriteE !== 0 || Imm_Ext_E !== 4)
            $fatal(1, "LW must add base and offset");
        decode(32'hfe20ae23); // sw x2,-4(x1)
        if (ALUControlE !== 0 || ALUSrcE !== 1 || MemWriteE !== 1 ||
            RegWriteE !== 0 || Imm_Ext_E !== -32'd4)
            $fatal(1, "SW must add base and offset");
        decode(32'hffdff0ef); // jal x1,-4
        if (JumpE !== 1 || ResultSrcE !== 2'b10 || Imm_Ext_E !== -32'd4)
            $fatal(1, "JAL negative offset");
        decode(32'h004091e7); // Reserved JALR funct3
        if (JumpE !== 0 || RegWriteE !== 0) $fatal(1, "Invalid JALR");
        decode(32'h022081b3); // MUL belongs to the M extension
        if (RegWriteE !== 0) $fatal(1, "Unsupported MUL decoded as ADD");
        decode(32'h0020b023); // Invalid RV32 store size
        if (MemWriteE !== 0) $fatal(1, "Invalid store");
        // The WB value must be visible to both ports on this same edge.
        RegWriteW = 1; RDW = 1; ResultW = 32'd42;
        decode(32'h001081b3); // add x3,x1,x1
        if (RD1_E !== 42 || RD2_E !== 42) $fatal(1, "WB to ID bypass");
        RegWriteW = 0; ResultW = 32'd99;
        decode(32'h002081b3);
        if (RD1_E !== 42 || RD2_E !== 25) $fatal(1, "Disabled write");
        RegWriteW = 1; RDW = 0; ResultW = 32'hffffffff;
        decode(32'h000001b3); // add x3,x0,x0
        if (RD1_E !== 0 || RD2_E !== 0) $fatal(1, "x0 bypassed a write");
        $display("PASS tb_instruction_decode");
        $finish;
    end
endmodule
