`timescale 1ns / 1ps

// Machine-readable retirement trace for tests/run.py. WB is older than MEM.
module trace_cpu;
    reg clk, rst_n;
    RISC_V_CPU caoky(.clk(clk), .rst_n(rst_n));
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
            if (caoky.RegWriteW && caoky.RDW != 0)
                $display("W %0d %08h %08h", caoky.RDW, caoky.ResultW, caoky.PCPlus4W - 4);
            if (caoky.MemWriteM)
                $display("M %08h %08h", caoky.ALU_ResultM, caoky.WriteDataM);
        end
    end
endmodule
