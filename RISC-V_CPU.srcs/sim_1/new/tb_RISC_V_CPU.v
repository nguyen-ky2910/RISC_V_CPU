`timescale 1ns / 1ps

// Check the complete register and store sequence of the bundled program.
module tb_RISC_V_CPU;
    reg clk, rst_n;
    integer stores, loop_visits;

    // Use only public ports. The same scoreboard also runs on the synthesized netlist.
    wire RetireValid, TraceRegWrite, TraceMemWrite, Trap;
    wire [4:0] TraceRD;
    wire [31:0] TracePC, TraceResult, TraceAddress, TraceData;
    wire [1:0] TraceSize;
    wire [3:0] TrapCause;
    wire [31:0] TrapPC, TrapValue;

    RISC_V_CPU caoky(
        .clk(clk), .rst_n(rst_n),
        .RetireValid(RetireValid), .TraceRegWrite(TraceRegWrite), .TraceRD(TraceRD),
        .TracePC(TracePC), .TraceResult(TraceResult),
        .TraceMemWrite(TraceMemWrite), .TraceAddress(TraceAddress),
        .TraceData(TraceData), .TraceSize(TraceSize),
        .Trap(Trap), .TrapCause(TrapCause), .TrapPC(TrapPC), .TrapValue(TrapValue)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Check every nonzero destination in program order, including values
    // overwritten later. Bubbles and writes to x0 do not change the sequence.
    task check_write;
        input [31:0] pc;
        input [4:0] rd;
        input [31:0] value;
        begin
            @(posedge clk);
            while (TraceRegWrite !== 1)
                @(posedge clk);
            if (TracePC !== pc || TraceRD !== rd || TraceResult !== value)
                $fatal(1, "PC=%h wrote x%0d=%h expected x%0d=%h",
                       TracePC, TraceRD, TraceResult, rd, value);
        end
    endtask

    always @(posedge clk) begin
        if (rst_n && Trap !== 0)
            $fatal(1, "Trap at %h cause %0d value %h", TrapPC, TrapCause, TrapValue);
        if (rst_n && ((^ {RetireValid, TraceRegWrite, TraceMemWrite}) === 1'bx))
            $fatal(1, "Unknown write enable");
        if (!rst_n)
            loop_visits <= 0;
        else if (RetireValid && TracePC == 148)
            loop_visits <= loop_visits + 1;
        if (rst_n && TraceRegWrite && !RetireValid)
            $fatal(1, "Register write outside a valid WB slot");
        if (!rst_n)
            stores <= 0;
        else if (TraceMemWrite) begin
            if (TraceSize !== 2 || TraceAddress !== 4 * stores || TraceData !== 5)
                $fatal(1, "Unexpected store to %h", TraceAddress);
            stores <= stores + 1;
        end
    end

    initial begin
        #1500;
        $fatal(1, "Timeout before the demo completed");
    end

    initial begin
        rst_n = 0;
        // Keep reset asserted through the FPGA startup model in gate simulation.
        repeat (12) @(negedge clk);
        rst_n = 1;
        check_write(  4, 1, 5);
        check_write(  8, 2, 7);
        check_write( 12, 3, 1);
        check_write( 16, 4, 15);
        check_write( 20, 5, 255);
        check_write( 24, 6, 640); // SLL
        check_write( 28, 7, 1);   // SLT
        check_write( 32, 8, 2);   // XOR
        check_write( 36, 9, 7);   // OR
        check_write( 40, 10, 0);  // SRL
        check_write( 44, 11, 5);  // AND
        check_write( 48, 12, 0);  // SRA
        check_write( 52, 4, 56);
        check_write( 56, 5, 0);
        check_write( 60, 6, 0);
        check_write( 64, 7, 0);
        check_write( 68, 8, 56);
        check_write( 72, 10, 4);
        check_write( 76, 11, 5);
        check_write( 80, 12, 0);
        check_write( 84, 13, 1);
        check_write( 88, 14, 11);
        check_write( 92, 15, 11);
        check_write(104, 16, 5);
        check_write(108, 17, 5);
        check_write(112, 5, 3);
        check_write(116, 5, 2);
        check_write(116, 5, 1);
        check_write(116, 5, 0);
        check_write(136, 1, 32'hdeadc000);
        check_write(140, 2, 32'hbeef0000);
        check_write(144, 31, 20);
        // The ROM word after JAL is deliberately illegal. A fall-through
        // must be caught by the trap monitor, even without a register write.
        repeat (6) begin
            @(posedge clk);
            if (RetireValid && TracePC !== 148)
                $fatal(1, "Unexpected retirement after the final JAL at %h", TracePC);
            if (TraceRegWrite)
                $fatal(1, "Unexpected register write after the final JAL");
        end
        @(negedge clk);
        if (loop_visits < 2) $fatal(1, "The terminal JAL did not repeat");
        if (stores !== 2) $fatal(1, "Expected two stores, saw %0d", stores);
        $display("PASS tb_RISC_V_CPU");
        $finish;
    end
endmodule
