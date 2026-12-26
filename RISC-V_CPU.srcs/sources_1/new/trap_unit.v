`timescale 1ns / 1ps

// Resolve synchronous faults in program order. A fault in MEM outranks
// everything in EX. The older instruction already in WB may still commit.
module trap_unit(
    input clk, rst_n,
    input DecodeFaultE, PCSrcE,
    input [3:0] DecodeCauseE,
    input [31:0] DecodeValueE, PCTargetE,
    input DataFaultM, MisalignedM, MemWriteM,
    input [31:0] PCPlus4M, ALU_ResultM,
    output Stop,
    output reg Trap,
    output reg [3:0] TrapCause,
    output reg [31:0] TrapPC, TrapValue
);
    localparam [3:0] BAD_TARGET = 0, LOAD_ALIGN = 4, LOAD_ACCESS = 5,
                     STORE_ALIGN = 6, STORE_ACCESS = 7;

    // A misaligned target faults on the jump or taken branch itself.
    // A word-aligned target outside the ROM faults later on instruction fetch.
    wire BadTargetE = PCSrcE && (PCTargetE[1:0] != 2'b00);
    wire FaultE = DecodeFaultE || BadTargetE;
    reg PendingM;
    reg [3:0] CauseM;
    reg [31:0] ValueM;
    wire [3:0] DataCauseM = MemWriteM ? (MisalignedM ? STORE_ALIGN : STORE_ACCESS) :
                                        (MisalignedM ? LOAD_ALIGN : LOAD_ACCESS);

    // Stop immediately to suppress the faulting link write or a younger store.
    // Keep PC metadata moving into MEM until the first fault is recorded.
    assign Stop = FaultE || PendingM || DataFaultM || Trap;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            PendingM <= 1'b0;
            CauseM <= 4'b0;
            ValueM <= 32'b0;
        end else begin
            PendingM <= FaultE;
            CauseM <= DecodeFaultE ? DecodeCauseE : BAD_TARGET;
            ValueM <= DecodeFaultE ? DecodeValueE : PCTargetE;
        end
    end

    // This core exposes a halt-on-trap interface. Only reset resumes execution.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            Trap <= 1'b0;
            TrapCause <= 4'b0;
            TrapPC <= 32'b0;
            TrapValue <= 32'b0;
        end else if (!Trap && (PendingM || DataFaultM)) begin
            Trap <= 1'b1;
            TrapCause <= PendingM ? CauseM : DataCauseM;
            TrapPC <= PCPlus4M - 32'd4;
            TrapValue <= PendingM ? ValueM : ALU_ResultM;
        end
    end
endmodule
