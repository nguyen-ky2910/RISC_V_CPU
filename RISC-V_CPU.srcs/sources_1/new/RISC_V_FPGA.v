`timescale 1ns / 1ps

// Optional FPGA integration wrapper. Keep the core reset contract unchanged
// for systems that already provide a synchronous reset release.
module RISC_V_FPGA #(
    parameter integer IMEM_ADDR_BITS = 8,
    parameter integer DMEM_ADDR_BITS = 8,
    parameter IMEM_FILE = "memfile.mem"
) (
    input clk, rst_n,
    // Drive this selector in the clk domain. The monitor samples it on each edge.
    input [3:0] MonitorSelect,
    output reg [31:0] MonitorData,
    output Trap
);
    // Assert immediately. Shift in ones for two rising edges before allowing
    // the core to run. Only the last synchronizer stage drives the reset tree.
    (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *) reg [1:0] reset_pipe;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            reset_pipe <= 2'b00;
        else
            reset_pipe <= {reset_pipe[0], 1'b1};
    end
    wire core_rst_n = reset_pipe[1];

    wire RetireValid, TraceRegWrite;
    wire [31:0] TracePC, TraceResult, TrapPC, TrapValue;
    wire [3:0] TrapCause;
    wire [4:0] TraceRD;
    wire TraceMemWrite;
    wire [31:0] TraceAddress, TraceData;
    wire [1:0] TraceSize;

    RISC_V_CPU #(
        .IMEM_ADDR_BITS(IMEM_ADDR_BITS),
        .DMEM_ADDR_BITS(DMEM_ADDR_BITS),
        .IMEM_FILE(IMEM_FILE)
    ) cpu (
        .clk(clk), .rst_n(core_rst_n),
        .RetireValid(RetireValid), .TracePC(TracePC),
        .TraceRegWrite(TraceRegWrite), .TraceRD(TraceRD), .TraceResult(TraceResult),
        .TraceMemWrite(TraceMemWrite), .TraceAddress(TraceAddress),
        .TraceData(TraceData), .TraceSize(TraceSize),
        .Trap(Trap), .TrapCause(TrapCause), .TrapPC(TrapPC), .TrapValue(TrapValue)
    );

    // Preserve the last successful events while the pipeline is idle or halted.
    reg [31:0] LastPC, LastResult;
    reg [4:0] LastRD;
    reg [31:0] LastAddress, LastData;
    reg [1:0] LastSize;
    reg StoreSeen;
    always @(posedge clk or negedge core_rst_n) begin
        if (!core_rst_n) begin
            LastPC <= 0;
            LastResult <= 0;
            LastRD <= 0;
            LastAddress <= 0;
            LastData <= 0;
            LastSize <= 0;
            StoreSeen <= 0;
        end else begin
            if (RetireValid)
                LastPC <= TracePC;
            if (TraceMemWrite) begin
                LastAddress <= TraceAddress;
                LastData <= TraceData;
                LastSize <= TraceSize;
                StoreSeen <= 1'b1;
            end
            if (TraceRegWrite) begin
                LastResult <= TraceResult;
                LastRD <= TraceRD;
            end
        end
    end

    // A registered monitor avoids routing the entire trace to package pins.
    always @(posedge clk or negedge core_rst_n) begin
        if (!core_rst_n)
            MonitorData <= 0;
        else begin
            case (MonitorSelect)
                4'd0: MonitorData <= LastPC;
                4'd1: MonitorData <= LastResult;
                4'd2: MonitorData <= {27'b0, LastRD};
                4'd3: MonitorData <= TrapPC;
                4'd4: MonitorData <= TrapValue;
                4'd5: MonitorData <= {27'b0, Trap, TrapCause};
                4'd10: MonitorData <= LastAddress;
                4'd11: MonitorData <= LastData;
                4'd12: MonitorData <= {29'b0, StoreSeen, LastSize};
                default: MonitorData <= 0;
            endcase
        end
    end
endmodule
