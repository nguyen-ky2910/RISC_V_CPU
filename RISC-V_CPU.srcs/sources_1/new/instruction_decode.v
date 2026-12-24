`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2025 04:33:18 PM
// Design Name: 
// Module Name: instruction_decode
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


module instruction_decode(
    input           clk, rst_n, RegWriteW, FlushE,
    input [4:0]     RDW,
    input [31:0]    InstrD, PCD, PCPlus4D, ResultW,

    output RegWriteE,ALUSrcE,MemWriteE,BranchE, JumpE,
    output [1:0]    ResultSrcE,
    output [3:0]    ALUControlE,
    output reg [2:0] Funct3E,
    output reg JalrE,
    output [31:0]   RD1_E, RD2_E, Imm_Ext_E,
    output [4:0]    RS1_D, RS2_D, RS1_E, RS2_E, RD_E,
    output [31:0]   PCE, PCPlus4E
);
    wire            RegWriteD,ALUSrcD,MemWriteD,BranchD, JumpD, JalrD;
    wire [2:0]      ImmSrcD;
    wire [1:0]      ResultSrcD;
    wire [3:0]      ALUControlD;
    wire [31:0]     RD1_D, RD2_D, Imm_Ext_D;

    reg             RegWriteD_r,ALUSrcD_r,MemWriteD_r,BranchD_r, JumpD_r;
    reg [1:0]       ResultSrcD_r;
    reg [3:0]       ALUControlD_r;
    reg [31:0]      RD1_D_r, RD2_D_r, Imm_Ext_D_r;
    reg [4:0]       RD_D_r, RS1_D_r, RS2_D_r;
    reg [31:0]      PCD_r, PCPlus4D_r;

    control_unit_top  Control (
                            .Op(InstrD[6:0]),
                            .RegWrite(RegWriteD),
                            .ImmSrc(ImmSrcD),
                            .ALUSrc(ALUSrcD),
                            .MemWrite(MemWriteD),
                            .ResultSrc(ResultSrcD),
                            .Jump(JumpD),
                            .Jalr(JalrD),
                            .Branch(BranchD),
                            .funct3(InstrD[14:12]),
                            .funct7(InstrD[31:25]),
                            .ALUControl(ALUControlD)
                            );

    // Ignore instruction fields which are immediates instead of source registers.
    assign RS1_D = ((RegWriteD && ImmSrcD == 3'b000) || MemWriteD || BranchD) ? InstrD[19:15] : 5'd0;
    assign RS2_D = (InstrD[6:0] == 7'b0110011 || MemWriteD || BranchD) ? InstrD[24:20] : 5'd0;

    register_file Resgister_File (
                        .clk(clk),
                        .rst_n(rst_n),
                        .WE3(RegWriteW),
                        .WD3(ResultW),
                        .A1(RS1_D),
                        .A2(RS2_D),
                        .A3(RDW),
                        .RD1(RD1_D),
                        .RD2(RD2_D)
                        );

    extend    extension (
                        .In(InstrD[31:0]),
                        .Imm_Ext(Imm_Ext_D),
                        .ImmSrc(ImmSrcD)
                        );

   
    always @(posedge clk or negedge rst_n) begin
        if(rst_n == 1'b0) begin
            RegWriteD_r     <= 1'b0;
            ALUSrcD_r       <= 1'b0;
            MemWriteD_r     <= 1'b0;
            ResultSrcD_r    <= 2'b00;
            JumpD_r         <= 1'b0;
            BranchD_r       <= 1'b0;
            ALUControlD_r   <= 4'b0000;
            Funct3E         <= 3'b0;
            JalrE           <= 1'b0;
            RD1_D_r         <= 32'h00000000; 
            RD2_D_r         <= 32'h00000000; 
            Imm_Ext_D_r     <= 32'h00000000;
            RD_D_r          <= 5'h00;
            PCD_r           <= 32'h00000000; 
            PCPlus4D_r      <= 32'h00000000;
            RS1_D_r         <= 5'h00;
            RS2_D_r         <= 5'h00;
        end
        else if (FlushE) begin
            // Bubble: disable all effects and clear the dependency tags.
            RegWriteD_r  <= 1'b0;
            MemWriteD_r  <= 1'b0;
            ResultSrcD_r <= 2'b00;
            JumpD_r      <= 1'b0;
            BranchD_r    <= 1'b0;
            Funct3E      <= 3'b0;
            JalrE        <= 1'b0;
            RD_D_r       <= 5'b0;
            RS1_D_r      <= 5'b0;
            RS2_D_r      <= 5'b0;
        end
        else begin
            RegWriteD_r     <= RegWriteD;
            ALUSrcD_r       <= ALUSrcD;
            MemWriteD_r     <= MemWriteD;
            ResultSrcD_r    <= ResultSrcD;
            JumpD_r         <= JumpD;
            BranchD_r       <= BranchD;
            ALUControlD_r   <= ALUControlD;
            Funct3E         <= InstrD[14:12];
            JalrE           <= JalrD;
            // U-type has no rs1. LUI adds zero, AUIPC adds this instruction's PC.
            RD1_D_r         <= (InstrD[6:0] == 7'b0010111) ? PCD : RD1_D;
            RD2_D_r         <= RD2_D; 
            Imm_Ext_D_r     <= Imm_Ext_D;
            RD_D_r          <= InstrD[11:7];
            PCD_r           <= PCD; 
            PCPlus4D_r      <= PCPlus4D;
            RS1_D_r         <= RS1_D;
            RS2_D_r         <= RS2_D;
        end
    end

    assign RegWriteE        = RegWriteD_r;
    assign ALUSrcE          = ALUSrcD_r;
    assign MemWriteE        = MemWriteD_r;
    assign ResultSrcE       = ResultSrcD_r;
    assign JumpE            = JumpD_r;
    assign BranchE          = BranchD_r;
    assign ALUControlE      = ALUControlD_r;
    assign RD1_E            = RD1_D_r;
    assign RD2_E            = RD2_D_r;
    assign Imm_Ext_E        = Imm_Ext_D_r;
    assign RD_E             = RD_D_r;
    assign PCE              = PCD_r;
    assign PCPlus4E         = PCPlus4D_r;
    assign RS1_E            = RS1_D_r;
    assign RS2_E            = RS2_D_r;

endmodule
