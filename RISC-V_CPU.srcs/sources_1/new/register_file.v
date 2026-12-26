`timescale 1ns / 1ps

// Two combinational read ports share a rising-edge write port. Register x0 is constant.
module register_file(
    input [4:0] A1, A2, A3,
    input clk, rst_n, WE3,
    input [31:0] WD3,
    output [31:0] RD1, RD2
);

    reg [31:0] register [31:0];
    integer i;

    always @ (posedge clk or negedge rst_n)
    begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1) begin
                register[i] <= 32'b0;
            end
        end
        else if (WE3 == 1'b1 && A3 != 5'h00) begin
             register[A3] <= WD3;
        end
    end

    // WB and ID/EX latch on the same edge. Bypass WD3 before that edge.
    assign RD1 = (A1 == 0) ? 32'b0 :
                 (WE3 && A1 == A3) ? WD3 : register[A1];
    assign RD2 = (A2 == 0) ? 32'b0 :
                 (WE3 && A2 == A3) ? WD3 : register[A2];
endmodule
