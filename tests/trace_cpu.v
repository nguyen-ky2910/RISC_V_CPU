`timescale 1ns / 1ps

// Machine-readable retirement trace for tests/run.py. WB is older than MEM.
module trace_cpu;
    reg clk, rst_n;
    wire RetireValid, TraceRegWrite, TraceMemWrite, Trap;
    wire [3:0] TrapCause;
    wire [31:0] TrapPC, TrapValue;
    wire [4:0] TraceRD;
    wire [31:0] TracePC, TraceResult, TraceAddress, TraceData;
    wire [1:0] TraceSize;

    RISC_V_CPU caoky(
        .clk(clk), .rst_n(rst_n),
        .Trap(Trap), .TrapCause(TrapCause), .TrapPC(TrapPC), .TrapValue(TrapValue),
        .RetireValid(RetireValid), .TraceRegWrite(TraceRegWrite), .TraceRD(TraceRD),
        .TracePC(TracePC), .TraceResult(TraceResult),
        .TraceMemWrite(TraceMemWrite), .TraceAddress(TraceAddress),
        .TraceData(TraceData), .TraceSize(TraceSize)
    );
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;
        // Enough time for 225 loads with stalls plus the pipeline drain.
        repeat (470) @(negedge clk);
        $finish;
    end

    always @(posedge clk) begin
        if (rst_n) begin
            if (Trap !== 0)
                $fatal(1, "Fault at PC=%h cause=%0d value=%h", TrapPC, TrapCause, TrapValue);
            if ((^{RetireValid, TraceRegWrite, TraceMemWrite}) === 1'bx)
                $fatal(1, "Unknown write enable in trace");
            if (TraceRegWrite && !RetireValid)
                $fatal(1, "Register write without retirement");
            if (RetireValid)
                $display("P %08h", TracePC);
            if (TraceRegWrite)
                $display("W %0d %08h %08h", TraceRD, TraceResult, TracePC);
            if (TraceMemWrite)
                $display("M %08h %08h %0d", TraceAddress, TraceData, TraceSize);
        end
    end
endmodule
