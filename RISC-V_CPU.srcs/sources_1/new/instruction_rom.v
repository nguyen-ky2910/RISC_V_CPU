`timescale 1ns / 1ps

// The ROM output register is the instruction field of IF/ID. Holding
// ReadEnable low preserves the decoded instruction during a load stall.
module instruction_rom(
    input clk, ReadEnable,
    input [31:0] A,
    output reg [31:0] RD
);
    (* rom_style = "block" *) reg [31:0] mem [0:255];
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h00000013;
        $readmemh("memfile.mem", mem);
    end

    // Reset and flush affect the valid bit outside the block RAM.
    always @(posedge clk) begin
        if (ReadEnable)
            RD <= mem[A[9:2]];
    end
endmodule
