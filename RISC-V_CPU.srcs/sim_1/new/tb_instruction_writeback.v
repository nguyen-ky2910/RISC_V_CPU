`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2025 10:24:33 PM
// Design Name: 
// Module Name: tb_instruction_writeback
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



module tb_instruction_writeback;
    reg [1:0] ResultSrcW;
    reg [31:0] PCPlus4W;
    reg [31:0] ALU_ResultW;
    reg [31:0] ReadDataW;

    wire [31:0] ResultW;

    instruction_writeback caoky (
        .ResultSrcW(ResultSrcW), 
        .PCPlus4W(PCPlus4W), 
        .ALU_ResultW(ALU_ResultW), 
        .ReadDataW(ReadDataW), 
        .ResultW(ResultW)
    );

    task check_source;
        input [1:0] sel;
        input [31:0] expected;
        begin
            ResultSrcW = sel;
            #1;
            if (ResultW !== expected)
                $fatal(1, "WB select %b got %h expected %h", sel, ResultW, expected);
        end
    endtask

    initial begin
        ALU_ResultW = 32'haaaa_aaaa;
        ReadDataW = 32'hbbbb_bbbb;
        PCPlus4W = 32'hcccc_cccc;
        check_source(2'b00, ALU_ResultW);
        check_source(2'b01, ReadDataW);
        check_source(2'b10, PCPlus4W);
        check_source(2'b11, 0);
        check_source(2'b00, ALU_ResultW);
        ALU_ResultW = 32'h1234_5678;
        #1;
        if (ResultW !== ALU_ResultW) $fatal(1, "WB did not follow the ALU");
        $display("PASS tb_instruction_writeback");
        $finish;
    end
endmodule
