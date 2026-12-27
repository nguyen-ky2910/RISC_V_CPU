`timescale 1ns / 1ps

// Align memory data and destination metadata at the MEM/WB boundary.
module instruction_memory #(
    parameter integer DMEM_ADDR_BITS = 8
) (
    input clk, rst_n, RegWriteM, MemWriteM,
    input [1:0] ResultSrcM,
    input [2:0] Funct3M,
    input [4:0] RD_M,
    input [31:0] PCPlus4M, WriteDataM, ALU_ResultM,

    output RegWriteW, StoreValidM, DataFaultM, MisalignedM,
    output [1:0] ResultSrcW,
    output [4:0] RD_W,
    output [31:0] PCPlus4W, ALU_ResultW, ReadDataW
);

    wire AccessOK;

    reg RegWriteM_r;
    reg [1:0] ResultSrcM_r;
    reg [4:0] RD_M_r;
    reg [31:0] PCPlus4M_r, ALU_ResultM_r;

    // Use the same access check as the RAM, including size and alignment.
    assign StoreValidM = MemWriteM && AccessOK;
    // Loads into x0 still perform address checks.
    assign DataFaultM = rst_n && (MemWriteM || ResultSrcM == 2'b01) && !AccessOK;

    data_memory #(.ADDR_BITS(DMEM_ADDR_BITS)) dmem (
        .Funct3M(Funct3M),
        .AccessOK(AccessOK),
        .MisalignedM(MisalignedM),
        .clk(clk),
        .rst_n(rst_n),
        .WE(MemWriteM),
        .WD(WriteDataM),
        .A(ALU_ResultM),
        .RD(ReadDataW)
    );

    always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0) begin
            RegWriteM_r <= 1'b0;
            ResultSrcM_r <= 2'b00;
            RD_M_r <= 5'h00;
            PCPlus4M_r <= 32'h00000000;
            ALU_ResultM_r <= 32'h00000000;
        end
        else begin
            // Suppress invalid loads; ordinary ALU results are not RAM addresses.
            RegWriteM_r <= RegWriteM && (ResultSrcM != 2'b01 || AccessOK);
            ResultSrcM_r <= ResultSrcM;
            RD_M_r <= RD_M;
            PCPlus4M_r <= PCPlus4M;
            ALU_ResultM_r <= ALU_ResultM;
        end
    end

    assign RegWriteW = RegWriteM_r;
    assign ResultSrcW = ResultSrcM_r;
    assign RD_W = RD_M_r;
    assign PCPlus4W = PCPlus4M_r;
    assign ALU_ResultW = ALU_ResultM_r;

endmodule
