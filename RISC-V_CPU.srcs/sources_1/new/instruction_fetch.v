`timescale 1ns / 1ps

// The PC metadata and synchronous ROM response advance on the same edge.
module instruction_fetch(
    input PCSrcE, rst_n, clk, StallF, StallD, FlushD,
    input [31:0] PCTargetE,
    output [31:0] InstrD, PCD, PCPlus4D,
    output reg ValidD,
    output FetchFaultD
);
    localparam [31:0] NOP = 32'h00000013;
    wire [31:0] PC_F, PCF, PCPlus4F, InstrF;
    reg [31:0] PCF_reg, PCPlus4F_reg;
    wire AcceptF = rst_n && !StallD && !FlushD;
    wire AddressOK = (PCF[31:10] == 0) && (PCF[1:0] == 0);

    mux_2_1 Mux(.a(PCPlus4F), .b(PCTargetE), .s(PCSrcE), .c(PC_F));
    pc_module PC(.clk(clk), .rst_n(rst_n), .pc_next(StallF ? PCF : PC_F), .pc(PCF));
    pc_adder PCA(.a(PCF), .b(32'd4), .c(PCPlus4F));
    instruction_rom IM(
        .clk(clk),
        .ReadEnable(AcceptF && AddressOK),
        .A(PCF[9:2]),
        .RD(InstrF)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ValidD <= 1'b0;
            PCF_reg <= 32'b0;
            PCPlus4F_reg <= 32'b0;
        end else if (FlushD) begin
            ValidD <= 1'b0;
            PCF_reg <= 32'b0;
            PCPlus4F_reg <= 32'b0;
        end else if (!StallD) begin
            ValidD <= 1'b1;
            PCF_reg <= PCF;
            PCPlus4F_reg <= PCPlus4F;
        end
    end

    // Invalid addresses never alias a low ROM word. Keep their PCs for fault reporting.
    assign PCD = PCF_reg;
    assign PCPlus4D = PCPlus4F_reg;
    assign FetchFaultD = ValidD && ((PCD[31:10] != 0) || (PCD[1:0] != 0));
    assign InstrD = !rst_n ? 32'b0 : (!ValidD || FetchFaultD) ? NOP : InstrF;
endmodule
