`timescale 1ns / 1ps

// Hold the fetch address. Reset restarts execution at byte address zero.
module pc_module(
    input clk, rst_n,
    input [31:0] pc_next,
    output reg [31:0] pc
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc <= 32'b0;
        else
            pc <= pc_next;
    end
endmodule
