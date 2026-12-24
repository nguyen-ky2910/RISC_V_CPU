`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2025 04:19:47 PM
// Design Name: 
// Module Name: extend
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


module extend (
    input [31:0] In,
    input [1:0] ImmSrc,
    output [31:0] Imm_Ext
    );

    assign Imm_Ext = (ImmSrc == 2'b00) ? {{20{In[31]}}, In[31:20]} :                         // I-Type (lw, addi)
                     (ImmSrc == 2'b01) ? {{20{In[31]}}, In[31:25], In[11:7]} :               // S-Type (sw)
                     (ImmSrc == 2'b10) ? {{20{In[31]}}, In[7], In[30:25], In[11:8], 1'b0} :  // B-Type (beq) 
                     (ImmSrc == 2'b11) ? {{12{In[31]}}, In[19:12], In[20], In[30:21], 1'b0} : // J-Type
                     32'b0;
endmodule
