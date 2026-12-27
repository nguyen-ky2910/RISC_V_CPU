`timescale 1ns / 1ps

// Check fault ordering using the public trace signals and the final RAM state.
module tb_traps;
    reg clk, rst_n;
    wire Trap, RetireValid, TraceRegWrite, TraceMemWrite;
    wire [3:0] TrapCause;
    wire [31:0] TrapPC, TrapValue;
    integer i, checks;

    RISC_V_CPU caoky(
        .clk(clk), .rst_n(rst_n),
        .Trap(Trap), .TrapCause(TrapCause), .TrapPC(TrapPC), .TrapValue(TrapValue),
        .RetireValid(RetireValid), .TraceRegWrite(TraceRegWrite), .TraceMemWrite(TraceMemWrite)
    );
    initial clk = 0;
    always #5 clk = ~clk;

    // Replace the program only under reset. The RAM intentionally survives reset.
    task prepare;
        begin
            rst_n = 0;
            @(negedge clk);
            if ({Trap, TrapCause, TrapPC, TrapValue} !== 0)
                $fatal(1, "Reset did not clear the previous trap");
            for (i = 0; i < 256; i = i + 1)
                caoky.Fetch.IM.mem[i] = 32'h00000013;
        end
    endtask

    task check_fault;
        input [3:0] cause;
        input [31:0] pc, value;
        integer cycles;
        begin
            rst_n = 1;
            cycles = 0;
            while (Trap === 0 && cycles < 20) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            repeat (4) begin
                if ({Trap, TrapCause, TrapPC, TrapValue} !== {1'b1, cause, pc, value})
                    $fatal(1, "Case %0d trap=%b cause=%0d PC=%h value=%h",
                           checks, Trap, TrapCause, TrapPC, TrapValue);
                if ({caoky.StallF, caoky.StallD, caoky.FlushD, caoky.FlushE} !== 4'b1011)
                    $fatal(1, "The fault must freeze fetch and discard both younger slots");
                if ({RetireValid, TraceRegWrite, TraceMemWrite} !== 0)
                    $fatal(1, "Side effect after trap");
                @(negedge clk);
            end
            checks = checks + 1;
        end
    endtask

    task fault_at_pc4;
        input [31:0] instruction;
        input [3:0] cause;
        input [31:0] value;
        begin
            prepare;
            caoky.Fetch.IM.mem[0] = 32'h02a00093; // addi x1,x0,42
            caoky.Fetch.IM.mem[1] = instruction;
            caoky.Fetch.IM.mem[2] = 32'h00102023; // younger store
            caoky.Fetch.IM.mem[3] = 32'h00100193; // younger register write
            check_fault(cause, 4, value);
            if (caoky.Decode.Register_File.register[1] !== 42 ||
                caoky.Decode.Register_File.register[2] !== 0 ||
                caoky.Decode.Register_File.register[3] !== 0 ||
                caoky.Memory.dmem.mem[0] !== 0)
                $fatal(1, "Imprecise trap for %h", instruction);
        end
    endtask

    initial begin
        checks = 0;
        fault_at_pc4(32'hffffffff, 2, 32'hffffffff);
        fault_at_pc4(32'h00000000, 2, 0);
        fault_at_pc4(32'h00000073, 11, 0);       // ECALL
        fault_at_pc4(32'h00100073, 3, 0);        // EBREAK
        fault_at_pc4(32'h0020016f, 0, 6);        // jal x2,+2
        fault_at_pc4(32'h00108167, 0, 42);       // jalr x2,x1,1
        fault_at_pc4(32'h00000163, 0, 6);        // beq x0,x0,+2
        fault_at_pc4(32'h00202103, 4, 2);        // lw x2,2(x0)
        fault_at_pc4(32'h00101003, 4, 1);        // lh x0,1(x0)
        fault_at_pc4(32'h40002003, 5, 1024);     // lw x0,1024(x0)
        fault_at_pc4(32'hfff00103, 5, -32'd1);   // lb x2,-1(x0)
        fault_at_pc4(32'h00102123, 6, 2);        // sw x1,2(x0)
        fault_at_pc4(32'h40102023, 7, 1024);     // sw x1,1024(x0)

        // An older data fault wins over a simultaneous illegal instruction in EX.
        prepare;
        caoky.Fetch.IM.mem[0] = 32'h40002103;
        caoky.Fetch.IM.mem[1] = 32'hffffffff;
        check_fault(5, 0, 1024);

        // A valid jump to an unmapped address must retire its link.
        prepare;
        caoky.Fetch.IM.mem[0] = 32'h4000016f; // jal x2,+1024
        check_fault(1, 1024, 1024);
        if (caoky.Decode.Register_File.register[2] !== 4)
            $fatal(1, "Link lost on target fetch fault");

        // The untaken branch has a misaligned target. The taken branch
        // squashes an illegal instruction and a store before they can issue.
        prepare;
        caoky.Fetch.IM.mem[0] = 32'h00001163; // bne x0,x0,+2
        caoky.Fetch.IM.mem[1] = 32'h00000663; // beq x0,x0,+12
        caoky.Fetch.IM.mem[2] = 32'hffffffff;
        caoky.Fetch.IM.mem[3] = 32'h00102023;
        caoky.Fetch.IM.mem[4] = 32'h0ff0000f; // fence
        caoky.Fetch.IM.mem[5] = 32'h00100073; // ebreak
        check_fault(3, 20, 0);

        // A store older than the fault must still reach RAM.
        prepare;
        caoky.Fetch.IM.mem[0] = 32'h00900093;
        caoky.Fetch.IM.mem[1] = 32'h00102223;
        caoky.Fetch.IM.mem[2] = 32'h00100073;
        check_fault(3, 8, 0);
        if (caoky.Memory.dmem.mem[1] !== 9)
            $fatal(1, "Older store was discarded");

        $display("PASS tb_traps");
        $finish;
    end
endmodule
