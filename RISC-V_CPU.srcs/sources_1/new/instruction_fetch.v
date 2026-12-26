`timescale 1ns / 1ps

// Keep the instruction and its PC together across stalls and redirects.
module instruction_fetch(
    input PCSrcE, rst_n, clk, StallF, StallD, FlushD,
    input [31:0] PCTargetE,
    output [31:0] InstrD, PCD, PCPlus4D
);

    wire [31:0] PC_F, PCF, PCPlus4F;
    wire [31:0] InstrF;
    reg [31:0] InstrF_reg, PCF_reg, PCPlus4F_reg;

    mux_2_1 Mux( .a(PCPlus4F), .b(PCTargetE), .s(PCSrcE), .c(PC_F));
    pc_module PC( .clk(clk), .rst_n(rst_n), .pc_next(StallF ? PCF : PC_F), .pc(PCF));
    instruction_rom IM( .rst_n(rst_n), .A(PCF), .RD(InstrF));
    pc_adder PCA( .a(PCF), .b(32'h00000004), .c(PCPlus4F));

    always @(posedge clk or negedge rst_n) begin
        if(~rst_n) begin
            InstrF_reg <= 32'h00000000;
            PCF_reg <= 32'h00000000;
            PCPlus4F_reg <= 32'h00000000;
        end
        else if (FlushD) begin
            InstrF_reg   <= 32'h00000013; // addi x0,x0,0
            PCF_reg      <= 32'b0;
            PCPlus4F_reg <= 32'b0;
        end
        else if (!StallD) begin
            InstrF_reg <= InstrF;
            PCF_reg <= PCF;
            PCPlus4F_reg <= PCPlus4F;
        end
    end

    assign  InstrD = (~rst_n) ? 32'h00000000 : InstrF_reg;
    assign  PCD = (~rst_n) ? 32'h00000000 : PCF_reg;
    assign  PCPlus4D = (~rst_n) ? 32'h00000000 : PCPlus4F_reg;

endmodule
