`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2025 02:04:43 PM
// Design Name: 
// Module Name: tb_instruction_execute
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



module tb_instruction_execute;
    reg clk;
    reg rst_n;
    reg JumpE, RegWriteE, ALUSrcE, MemWriteE, BranchE;
    reg [1:0] ResultSrcE, ForwardA_E, ForwardB_E;
    reg [31:0] ResultW;
    reg [3:0] ALUControlE;
    reg [2:0] Funct3E;
    reg [31:0] RD1_E, RD2_E, Imm_Ext_E;
    reg [4:0] RD_E;
    reg [31:0] PCE, PCPlus4E;

    wire PCSrcE, RegWriteM, MemWriteM;
    wire [1:0] ResultSrcM;
    wire [4:0] RD_M;
    wire [31:0] PCPlus4M, WriteDataM, ALU_ResultM;
    wire [31:0] PCTargetE;

 
    instruction_execute caoky (
        .clk(clk), 
        .rst_n(rst_n), 
        .Funct3E(Funct3E),
        .JumpE(JumpE),
        .JalrE(1'b0),
        .RegWriteE(RegWriteE), 
        .ALUSrcE(ALUSrcE), 
        .MemWriteE(MemWriteE), 
        .ResultSrcE(ResultSrcE), 
        .BranchE(BranchE), 
        .ALUControlE(ALUControlE), 
        .ResultW(ResultW),
        .ForwardA_E(ForwardA_E),
        .ForwardB_E(ForwardB_E),
        .RD1_E(RD1_E), 
        .RD2_E(RD2_E), 
        .Imm_Ext_E(Imm_Ext_E), 
        .RD_E(RD_E), 
        .PCE(PCE), 
        .PCPlus4E(PCPlus4E), 
        .PCSrcE(PCSrcE), 
        .RegWriteM(RegWriteM), 
        .MemWriteM(MemWriteM), 
        .ResultSrcM(ResultSrcM), 
        .RD_M(RD_M), 
        .PCPlus4M(PCPlus4M), 
        .WriteDataM(WriteDataM), 
        .ALU_ResultM(ALU_ResultM), 
        .PCTargetE(PCTargetE)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_alu;
        input [3:0] control;
        input [31:0] left, right, expected;
        input carry, overflow;
        begin
            ALUControlE = control;
            RD1_E = left;
            RD2_E = right;
            #1;
            if ({caoky.alu.Carry, caoky.alu.OverFlow, caoky.ZeroE, caoky.alu.Negative}
                !== {carry, overflow, (expected == 0), expected[31]})
                $fatal(1, "ALU flags for control %h", control);
            @(negedge clk);
            if (ALU_ResultM !== expected)
                $fatal(1, "ALU %h (%h, %h) got %h expected %h",
                       control, left, right, ALU_ResultM, expected);
        end
    endtask

    initial begin
        rst_n = 0;
        Funct3E = 0;
        JumpE = 0; RegWriteE = 0; ALUSrcE = 0; MemWriteE = 0;
        ResultSrcE = 0; BranchE = 0; ALUControlE = 0;
        RD1_E = 0; RD2_E = 0; Imm_Ext_E = 0; RD_E = 0;
        ForwardA_E = 0; ForwardB_E = 0; ResultW = 0;
        PCE = 0; PCPlus4E = 4;
        @(negedge clk);
        rst_n = 1;
        RegWriteE = 1; RD_E = 5;
        check_alu(0, 10, 20, 30, 0, 0);
        check_alu(0, 32'hffffffff, 1, 0, 1, 0);
        check_alu(0, 32'h7fffffff, 1, 32'h80000000, 0, 1);
        check_alu(1, 32'h80000000, 1, 32'h7fffffff, 1, 1);
        check_alu(1, 0, 1, 32'hffffffff, 0, 0);
        check_alu(2, 5, 3, 1, 0, 0);
        check_alu(3, 5, 3, 7, 0, 0);
        check_alu(4, 5, 3, 6, 0, 0);
        check_alu(5, 32'h80000000, 1, 1, 0, 0);
        check_alu(6, 32'h80000000, 31, 1, 0, 0);
        check_alu(7, 32'h80000000, 31, 32'hffffffff, 0, 0);
        check_alu(8, 5, 7, 640, 0, 0);
        check_alu(8, 5, 32, 5, 0, 0);
        check_alu(9, 32'h80000000, 1, 0, 0, 0);

        ALUControlE = 0; ALUSrcE = 1; RD1_E = 10; Imm_Ext_E = 5;
        @(negedge clk);
        if (ALU_ResultM !== 15 || RD_M !== 5 || RegWriteM !== 1)
            $fatal(1, "ADDI pipeline");
        MemWriteE = 1; RegWriteE = 0;
        RD1_E = 100; Imm_Ext_E = 4; ResultW = 32'haaaa; ForwardB_E = 1;
        @(negedge clk);
        if (ALU_ResultM !== 104 || MemWriteM !== 1 || WriteDataM !== 32'haaaa)
            $fatal(1, "Store data must bypass the immediate mux");
        ForwardB_E = 0; MemWriteE = 0;
        BranchE = 1; ALUSrcE = 0; ALUControlE = 1;
        RD1_E = 50; RD2_E = 50; PCE = 200; Imm_Ext_E = 8;
        #1;
        if (PCSrcE !== 1 || PCTargetE !== 208) $fatal(1, "BEQ");
        RD1_E = -1; RD2_E = 1;
        #1; if (PCSrcE !== 0) $fatal(1, "BEQ unequal");
        Funct3E = 1; #1; if (PCSrcE !== 1) $fatal(1, "BNE");
        Funct3E = 4; #1; if (PCSrcE !== 1) $fatal(1, "BLT");
        Funct3E = 5; #1; if (PCSrcE !== 0) $fatal(1, "BGE");
        Funct3E = 6; #1; if (PCSrcE !== 0) $fatal(1, "BLTU");
        Funct3E = 7; #1; if (PCSrcE !== 1) $fatal(1, "BGEU");
        BranchE = 0; JumpE = 1; RD2_E = 51;
        #1;
        if (PCSrcE !== 1) $fatal(1, "Jump");
        $display("PASS tb_instruction_execute");
        $finish;
    end
endmodule
