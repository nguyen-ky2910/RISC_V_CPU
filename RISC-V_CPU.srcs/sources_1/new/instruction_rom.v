`timescale 1ns / 1ps

// The ROM output register is the instruction field of IF/ID. Holding
// ReadEnable low preserves the decoded instruction during a load stall.
module instruction_rom #(
    parameter integer ADDR_BITS = 8,
    parameter INIT_FILE = "memfile.mem"
) (
    input clk, ReadEnable,
    input [ADDR_BITS-1:0] A,
    output reg [31:0] RD
);
    localparam integer WORDS = 1 << ADDR_BITS;
    (* rom_style = "block" *) reg [31:0] mem [0:WORDS-1];
    integer i;
    initial begin
        for (i = 0; i < WORDS; i = i + 1)
            mem[i] = 32'h00000013;
        // An empty name selects a NOP-filled ROM for simulation fixtures.
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    // Reset and flush affect the valid bit outside the block RAM.
    always @(posedge clk) begin
        if (ReadEnable)
            RD <= mem[A];
    end
endmodule
