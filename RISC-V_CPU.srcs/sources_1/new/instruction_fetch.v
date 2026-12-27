`timescale 1ns / 1ps

// The PC metadata and synchronous ROM response advance on the same edge.
module instruction_fetch #(
    parameter integer IMEM_ADDR_BITS = 8,
    parameter IMEM_FILE = "memfile.mem"
) (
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
    // Check the entire byte address before truncating it to the ROM index.
    function in_rom;
        input [31:0] address;
        begin
            in_rom = (address[31:IMEM_ADDR_BITS+2] == 0) && (address[1:0] == 0);
        end
    endfunction
    wire AddressOK = in_rom(PCF);

    mux_2_1 Mux(.a(PCPlus4F), .b(PCTargetE), .s(PCSrcE), .c(PC_F));
    pc_module PC(.clk(clk), .rst_n(rst_n), .pc_next(StallF ? PCF : PC_F), .pc(PCF));
    pc_adder PCA(.a(PCF), .b(32'd4), .c(PCPlus4F));
    instruction_rom #(
        .ADDR_BITS(IMEM_ADDR_BITS),
        .INIT_FILE(IMEM_FILE)
    ) IM(
        .clk(clk),
        .ReadEnable(AcceptF && AddressOK),
        .A(PCF[IMEM_ADDR_BITS+1:2]),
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
    assign FetchFaultD = ValidD && !in_rom(PCD);
    assign InstrD = !rst_n ? 32'b0 : (!ValidD || FetchFaultD) ? NOP : InstrF;
endmodule
