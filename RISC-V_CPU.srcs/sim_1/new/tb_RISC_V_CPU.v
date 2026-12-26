`timescale 1ns / 1ps

// Check the complete register and store sequence of the bundled program.
module tb_RISC_V_CPU;
    reg clk, rst_n;
    integer stores;

    RISC_V_CPU caoky(.clk(clk), .rst_n(rst_n));
    initial clk = 0;
    always #5 clk = ~clk;

    // Check every nonzero destination in program order, including values
    // overwritten later. Bubbles and writes to x0 do not change the sequence.
    task check_write;
        input [4:0] rd;
        input [31:0] value;
        begin
            @(posedge clk);
            while (!(caoky.RegWriteW && caoky.RDW != 0))
                @(posedge clk);
            if (caoky.RDW !== rd || caoky.ResultW !== value)
                $fatal(1, "PC=%h wrote x%0d=%h expected x%0d=%h",
                       caoky.PCPlus4W - 4, caoky.RDW, caoky.ResultW, rd, value);
        end
    endtask

    always @(posedge clk) begin
        if (!rst_n)
            stores <= 0;
        else if (caoky.MemWriteM) begin
            if (caoky.ALU_ResultM !== 4 * stores || caoky.WriteDataM !== 5)
                $fatal(1, "Unexpected store to %h", caoky.ALU_ResultM);
            stores <= stores + 1;
        end
    end

    initial begin
        #1500;
        $fatal(1, "Timeout before the demo completed");
    end

    initial begin
        rst_n = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;
        check_write(1, 5);
        check_write(2, 7);
        check_write(3, 1);
        check_write(4, 15);
        check_write(5, 255);
        check_write(6, 640); // SLL
        check_write(7, 1);   // SLT
        check_write(8, 2);   // XOR
        check_write(9, 7);   // OR
        check_write(10, 0);  // SRL
        check_write(11, 5);  // AND
        check_write(12, 0);  // SRA
        check_write(4, 56);
        check_write(5, 0);
        check_write(6, 0);
        check_write(7, 0);
        check_write(8, 56);
        check_write(10, 4);
        check_write(11, 5);
        check_write(12, 0);
        check_write(13, 1);
        check_write(14, 11);
        check_write(15, 11);
        check_write(16, 5);
        check_write(17, 5);
        check_write(5, 3);
        check_write(5, 2);
        check_write(5, 1);
        check_write(5, 0);
        check_write(1, 32'hdeadc000);
        check_write(2, 32'hbeef0000);
        check_write(31, 20);
        repeat (6) begin
            @(posedge clk);
            if (caoky.RegWriteW && caoky.RDW != 0)
                $fatal(1, "Unexpected register write after the final JAL");
        end
        @(negedge clk);
        if (stores !== 2 || caoky.Memory.dmem.mem[0] !== 5 ||
            caoky.Memory.dmem.mem[1] !== 5 ||
            caoky.Decode.Register_File.register[31] !== 20)
            $fatal(1, "Incorrect final state");
        $display("PASS tb_RISC_V_CPU");
        $finish;
    end
endmodule
