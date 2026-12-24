`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2025 08:52:50 PM
// Design Name: 
// Module Name: tb_instruction_memory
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



module tb_instruction_memory;
    reg clk;
    reg rst_n;
    reg RegWriteM, MemWriteM;
    reg [1:0] ResultSrcM;
    reg [2:0] Funct3M;
    reg [4:0] RD_M;
    reg [31:0] PCPlus4M, WriteDataM, ALU_ResultM;

    wire RegWriteW;
    wire [1:0] ResultSrcW;
    wire [4:0] RD_W;
    wire [31:0] PCPlus4W, ALU_ResultW, ReadDataW;


    instruction_memory caoky (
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
        .RD_W(RD_W), 
        .PCPlus4W(PCPlus4W), 
        .ALU_ResultW(ALU_ResultW), 
        .ReadDataW(ReadDataW)
    );
    initial clk = 0;
    always #5 clk = ~clk;

    task store;
        input [2:0] size;
        input [31:0] address, value;
        begin
            MemWriteM = 1; RegWriteM = 0; ResultSrcM = 0;
            Funct3M = size; ALU_ResultM = address; WriteDataM = value;
            @(negedge clk);
            if (RegWriteW !== 0) $fatal(1, "Store wrote a register");
        end
    endtask

    task check_load;
        input [2:0] size;
        input [31:0] address, expected;
        input valid;
        begin
            MemWriteM = 0; RegWriteM = 1; ResultSrcM = 1;
            Funct3M = size; ALU_ResultM = address;
            @(negedge clk);
            if (RegWriteW !== valid || ReadDataW !== expected ||
                ResultSrcW !== 1 || RD_W !== RD_M)
                $fatal(1, "Load funct3=%b addr=%h got %h expected %h",
                       size, address, ReadDataW, expected);
        end
    endtask

    initial begin
        rst_n = 0; RegWriteM = 0; MemWriteM = 0; ResultSrcM = 0;
        RD_M = 5; PCPlus4M = 28; WriteDataM = 0; ALU_ResultM = 0; Funct3M = 0;
        @(negedge clk);
        rst_n = 1;

        store(2, 4, 32'haabbccdd);
        check_load(2, 4, 32'haabbccdd, 1);
        check_load(0, 5, 32'hffffffcc, 1);
        check_load(4, 7, 32'h000000aa, 1);
        check_load(1, 6, 32'hffffaabb, 1);
        check_load(5, 4, 32'h0000ccdd, 1);
        store(0, 5, 32'h12345678);
        store(1, 6, 32'habcd1234);
        check_load(2, 4, 32'h123478dd, 1);

        // Out-of-range and misaligned accesses must leave valid words intact.
        store(2, 1028, 0);
        store(2, 5, 0);
        store(1, 7, 0);
        check_load(2, 1028, 0, 0);
        check_load(2, 5, 0, 0);
        check_load(2, 4, 32'h123478dd, 1);
        store(0, 1023, 32'h80);
        check_load(0, 1023, 32'hffffff80, 1);

        ALU_ResultM = 32'h11223344;
        ResultSrcM = 0;
        @(negedge clk);
        if (RegWriteW !== 1 || ALU_ResultW !== 32'h11223344 || PCPlus4W !== 28)
            $fatal(1, "ALU pass-through");
        $display("PASS tb_instruction_memory");
        $finish;
    end
endmodule
