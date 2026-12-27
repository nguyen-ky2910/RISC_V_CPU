`timescale 1ns / 1ps

// Exercise asynchronous assertion and synchronous release between clock edges.
module tb_fpga;
    reg clk, rst_n;
    reg [3:0] MonitorSelect;
    wire [31:0] MonitorData;
    wire Trap;

    RISC_V_FPGA dut(
        .clk(clk), .rst_n(rst_n),
        .MonitorSelect(MonitorSelect), .MonitorData(MonitorData), .Trap(Trap)
    );
    initial clk = 0;
    always #5 clk = ~clk;

    task read_monitor;
        input [3:0] selector;
        input [31:0] expected;
        begin
            MonitorSelect = selector;
            @(negedge clk);
            if (MonitorData !== expected)
                $fatal(1, "Monitor %0d: got %h expected %h", selector, MonitorData, expected);
        end
    endtask

    task release_reset;
        begin
            rst_n = 1;
            @(posedge clk);
            #1;
            if (dut.core_rst_n !== 0) $fatal(1, "Reset released after one edge");
            @(posedge clk);
            #1;
            if (dut.core_rst_n !== 1 || dut.cpu.ValidD !== 0)
                $fatal(1, "Release must take two edges before fetch");
            @(negedge clk);
        end
    endtask

    initial begin
        MonitorSelect = 0;
        rst_n = 0;
        @(negedge clk);
        #2;
        release_reset;
        repeat (70) @(negedge clk);
        if (Trap !== 0) $fatal(1, "Demo trapped after synchronized reset");
        read_monitor(0, 148);
        read_monitor(1, 20);
        read_monitor(2, 31);
        read_monitor(10, 4);
        read_monitor(11, 5);
        read_monitor(12, 6); // Store seen, word size.
        read_monitor(15, 0);

        // Assert and release entirely between rising edges.
        #1 rst_n = 0;
        #1;
        if ({dut.core_rst_n, dut.cpu.ValidD, MonitorData, Trap} !== 0)
            $fatal(1, "Reset assertion did not clear the core immediately");
        dut.cpu.Fetch.IM.mem[0] = 32'h00700093; // addi x1,x0,7
        dut.cpu.Fetch.IM.mem[1] = 32'hffffffff; // illegal instruction
        #1;
        release_reset;
        repeat (12) @(negedge clk);
        if (Trap !== 1) $fatal(1, "Expected a sticky trap");
        read_monitor(1, 7);
        read_monitor(3, 4);
        read_monitor(4, 32'hffffffff);
        read_monitor(5, 18);
        read_monitor(12, 0);
        $display("PASS tb_fpga");
        $finish;
    end
endmodule
