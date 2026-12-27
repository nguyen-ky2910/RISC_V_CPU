`timescale 1ns / 1ps

// Little-endian data RAM. The registered read port is part of MEM/WB.
// Address checks and lane selection use the incoming MEM request.
module data_memory #(
    parameter integer ADDR_BITS = 8
) (
    input clk, rst_n, WE,
    input [2:0] Funct3M,
    input [31:0] A, WD,
    output AccessOK, MisalignedM,
    output reg [31:0] RD
);
    localparam integer WORDS = 1 << ADDR_BITS;
    (* ram_style = "block" *) reg [31:0] mem [0:WORDS-1];
    reg [31:0] WordW;
    reg [2:0] Funct3W;
    reg [1:0] LaneW;
    reg ReadValidW;

    integer i;
    initial begin
        for (i = 0; i < WORDS; i = i + 1)
            mem[i] = 32'b0;
    end

    wire [ADDR_BITS-1:0] index = A[ADDR_BITS+1:2];
    wire IsByte = (Funct3M[1:0] == 2'b00);
    wire IsHalf = (Funct3M[1:0] == 2'b01);
    wire Aligned = IsByte || (IsHalf && !A[0]) ||
                   (Funct3M == 3'b010 && A[1:0] == 0);
    assign MisalignedM = !Aligned;
    assign AccessOK = rst_n && (A[31:ADDR_BITS+2] == 0) && Aligned && !(WE && Funct3M[2]);

    // Replicate narrow data so each lane needs only its own write enable.
    wire [31:0] WriteWord = IsByte ? {4{WD[7:0]}} : IsHalf ? {2{WD[15:0]}} : WD;
    wire [3:0] Mask = IsByte ? (4'b0001 << A[1:0]) :
                      IsHalf ? (A[1] ? 4'b1100 : 4'b0011) : 4'b1111;
    wire [3:0] ByteEnable = (WE && AccessOK) ? Mask : 4'b0000;

    // Keep the RAM port free of asynchronous reset logic for BRAM inference.
    always @(posedge clk) begin
        if (ByteEnable[0]) mem[index][7:0]   <= WriteWord[7:0];
        if (ByteEnable[1]) mem[index][15:8]  <= WriteWord[15:8];
        if (ByteEnable[2]) mem[index][23:16] <= WriteWord[23:16];
        if (ByteEnable[3]) mem[index][31:24] <= WriteWord[31:24];
        WordW <= mem[index];
    end

    // Delaying the lane and extension mode with the word is essential for
    // back-to-back loads that use different addresses or widths.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ReadValidW <= 1'b0;
            Funct3W <= 3'b0;
            LaneW <= 2'b0;
        end else begin
            ReadValidW <= AccessOK && !WE;
            Funct3W <= Funct3M;
            LaneW <= A[1:0];
        end
    end

    wire [7:0] ByteW = WordW[{LaneW, 3'b000} +: 8];
    wire [15:0] HalfW = LaneW[1] ? WordW[31:16] : WordW[15:0];
    always @(*) begin
        RD = 32'b0;
        if (ReadValidW) begin
            case (Funct3W)
                3'b000: RD = {{24{ByteW[7]}}, ByteW};   // LB
                3'b001: RD = {{16{HalfW[15]}}, HalfW};  // LH
                3'b010: RD = WordW;                    // LW
                3'b100: RD = {24'b0, ByteW};            // LBU
                3'b101: RD = {16'b0, HalfW};            // LHU
                default: RD = 32'b0;
            endcase
        end
    end
endmodule
