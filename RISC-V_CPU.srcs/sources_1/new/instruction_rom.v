`timescale 1ns / 1ps

// Read a word from the program image using a byte-addressed PC.
module instruction_rom(
    input rst_n,
    input [31:0] A,
    output [31:0] RD
);

    reg [31:0] mem[0:255];
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h00000013; // NOP outside the program
        $readmemh("memfile.mem", mem);
    end

    assign RD = !rst_n ? 32'b0 :
                (A[31:10] == 0 && A[1:0] == 0) ? mem[A[9:2]] : 32'h00000013;
endmodule
