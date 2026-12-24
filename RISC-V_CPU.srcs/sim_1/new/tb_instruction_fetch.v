`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/17/2025 04:38:39 PM
// Design Name: 
// Module Name: tb_instruction_fetch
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



module tb_instruction_fetch(
);
    reg PCSrcE, rst_n, clk, stall;
    reg [31:0] PCTargetE;
    wire [31:0] InstrD, PCD, PCPlus4D;
    
    instruction_fetch caoky(
        .FlushD(PCSrcE),
        .StallF(stall),
        .StallD(stall),
        .clk(clk), 
        .rst_n(rst_n), 
        .PCSrcE(PCSrcE), 
        .PCTargetE(PCTargetE), 
        .InstrD(InstrD), 
        .PCD(PCD), 
        .PCPlus4D(PCPlus4D)
    );
  
    initial clk = 0;
    always #5 clk = ~clk;

    task check_fetch;
        input [31:0] address;
        begin
            @(negedge clk);
            if (PCD !== address || PCPlus4D !== address + 4 ||
                InstrD !== caoky.IM.mem[address[9:2]])
                $fatal(1, "Fetch at %h returned PC=%h instruction=%h", address, PCD, InstrD);
        end
    endtask

    initial begin
        rst_n = 0; stall = 0; PCSrcE = 0; PCTargetE = 32;
        @(negedge clk);
        if ({PCD, PCPlus4D, InstrD} !== 96'b0) $fatal(1, "Fetch reset");
        rst_n = 1;
        check_fetch(0);
        check_fetch(4);
        stall = 1;
        check_fetch(4);
        check_fetch(4);
        stall = 0;
        check_fetch(8);
        PCSrcE = 1;
        @(negedge clk);
        if (InstrD !== 32'h00000013 || PCPlus4D !== 0)
            $fatal(1, "Wrong-path instruction after flush");
        PCSrcE = 0;
        check_fetch(32);
        check_fetch(36);
        $display("PASS tb_instruction_fetch");
        $finish;
    end
endmodule
