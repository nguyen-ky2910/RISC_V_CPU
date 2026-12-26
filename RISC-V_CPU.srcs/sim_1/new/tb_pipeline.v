`timescale 1ns / 1ps

// Exercise dependencies and control transfers across actual stage boundaries.
module tb_pipeline;
    reg clk, rst_n;
    integer i, stalls;
    reg CheckHold, CheckFlush;
    reg [31:0] HeldPC, HeldInstruction;
    RISC_V_CPU caoky(.clk(clk), .rst_n(rst_n));

    initial clk = 0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst_n && caoky.JalrE &&
            caoky.PCTargetE !== (caoky.PCE == 120 ? 32'd132 : 32'd32))
            $fatal(1, "JALR must use forwarded rs1 and clear bit 0");
        if (!rst_n)
            stalls <= 0;
        else if (caoky.StallF)
            stalls <= stalls + 1;
    end

    // Check the next cycle, after all nonblocking assignments have settled.
    always @(posedge clk) begin
        if (rst_n && caoky.Trap !== 0) $fatal(1, "Unexpected trap");
        CheckHold <= rst_n && caoky.StallD;
        CheckFlush <= rst_n && caoky.FlushD;
        HeldPC <= caoky.PCD;
        HeldInstruction <= caoky.InstrD;
    end

    always @(negedge clk) begin
        if (rst_n && CheckHold &&
            {caoky.PCD, caoky.InstrD} !== {HeldPC, HeldInstruction})
            $fatal(1, "Load stall lost the dependent instruction");
        if (rst_n && CheckFlush && caoky.ValidD !== 0)
            $fatal(1, "Redirect retained a younger instruction");
        if (rst_n && (CheckHold || CheckFlush) &&
            {caoky.RegWriteE, caoky.MemWriteE, caoky.JumpE,
             caoky.BranchE, caoky.DecodeFaultE} !== 0)
            $fatal(1, "Pipeline bubble produced a side effect");
    end

    initial begin
        rst_n = 0;
        // Install a short program after the ROM's initial readmemh.
        #1;
        for (i = 0; i < 256; i = i + 1)
            caoky.Fetch.IM.mem[i] = 32'h00000013;

        caoky.Fetch.IM.mem[0]  = 32'h00c00093; // addi x1,x0,12
        caoky.Fetch.IM.mem[1]  = 32'h00102223; // sw x1,4(x0)
        caoky.Fetch.IM.mem[2]  = 32'h00402103; // lw x2,4(x0)
        caoky.Fetch.IM.mem[3]  = 32'h002101b3; // add x3,x2,x2 (stall)
        caoky.Fetch.IM.mem[4]  = 32'h00302423; // sw x3,8(x0)
        caoky.Fetch.IM.mem[5]  = 32'h00802203; // lw x4,8(x0)
        caoky.Fetch.IM.mem[6]  = 32'h00402823; // sw x4,16(x0) (stall)
        caoky.Fetch.IM.mem[7]  = 32'h00402283; // lw x5,4(x0)
        caoky.Fetch.IM.mem[8]  = 32'h0032a023; // sw x3,0(x5) (stall)
        caoky.Fetch.IM.mem[9]  = 32'h00c02303; // lw x6,12(x0)
        caoky.Fetch.IM.mem[10] = 32'h00600393; // addi x7,x0,6 (imm != rs2)
        caoky.Fetch.IM.mem[11] = 32'h00402003; // lw x0,4(x0)
        caoky.Fetch.IM.mem[12] = 32'h00000433; // add x8,x0,x0
        caoky.Fetch.IM.mem[13] = 32'h00700493; // addi x9,x0,7
        caoky.Fetch.IM.mem[14] = 32'h00148493; // addi x9,x9,1
        caoky.Fetch.IM.mem[15] = 32'h00948533; // add x10,x9,x9 (MEM wins)

        caoky.Fetch.IM.mem[16] = 32'h00300593; // addi x11,x0,3
        caoky.Fetch.IM.mem[17] = 32'hfff58593; // addi x11,x11,-1
        caoky.Fetch.IM.mem[18] = 32'hfe059ee3; // bne x11,x0,-4
        caoky.Fetch.IM.mem[19] = 32'h00160613; // addi x12,x12,1 (once)
        caoky.Fetch.IM.mem[20] = 32'h00208663; // beq x1,x2,+12
        caoky.Fetch.IM.mem[21] = 32'h00102023; // wrong-path store
        caoky.Fetch.IM.mem[22] = 32'hfff00613; // wrong-path register write
        caoky.Fetch.IM.mem[23] = 32'h00c006ef; // jal x13,+12 (link = 96)
        caoky.Fetch.IM.mem[24] = 32'h00102023; // wrong-path store
        caoky.Fetch.IM.mem[25] = 32'h06300613; // wrong-path register write
        caoky.Fetch.IM.mem[26] = 32'h00168713; // addi x14,x13,1
        caoky.Fetch.IM.mem[27] = 32'h800087b7; // lui x15,0x80008
        caoky.Fetch.IM.mem[28] = 32'h10008817; // auipc x16,0x10008 (PC=112)
        caoky.Fetch.IM.mem[29] = 32'h08100893; // addi x17,x0,129
        caoky.Fetch.IM.mem[30] = 32'h00488967; // jalr x18,4(x17) -> 132
        caoky.Fetch.IM.mem[31] = 32'h00102023; // wrong-path store
        caoky.Fetch.IM.mem[32] = 32'h06300613; // wrong-path register write
        caoky.Fetch.IM.mem[33] = 32'hfff90993; // addi x19,x18,-1
        caoky.Fetch.IM.mem[34] = 32'hf8000a13; // addi x20,x0,-128
        caoky.Fetch.IM.mem[35] = 32'h01400aa3; // sb x20,21(x0)
        caoky.Fetch.IM.mem[36] = 32'h01500a83; // lb x21,21(x0)
        caoky.Fetch.IM.mem[37] = 32'h01501b23; // sh x21,22(x0) (stall)
        caoky.Fetch.IM.mem[38] = 32'h01605b03; // lhu x22,22(x0)
        caoky.Fetch.IM.mem[39] = 32'h0000006f; // jal x0,0

        repeat (2) @(negedge clk);
        rst_n = 1;
        repeat (65) @(negedge clk);
        if (stalls !== 4) $fatal(1, "Expected 4 load stalls, got %0d", stalls);
        if (caoky.Decode.Register_File.register[3] !== 24 ||
            caoky.Decode.Register_File.register[6] !== 24 ||
            caoky.Memory.dmem.mem[4] !== 24)
            $fatal(1, "Load to ALU, store address or store data");
        if (caoky.Decode.Register_File.register[7] !== 6 ||
            caoky.Decode.Register_File.register[8] !== 0 ||
            caoky.Decode.Register_File.register[10] !== 16)
            $fatal(1, "Unused operand, x0 or forwarding priority");
        if (caoky.Decode.Register_File.register[11] !== 0 ||
            caoky.Decode.Register_File.register[12] !== 1 ||
            caoky.Memory.dmem.mem[0] !== 0)
            $fatal(1, "Loop or wrong-path side effect");
        if (caoky.Decode.Register_File.register[13] !== 96 ||
            caoky.Decode.Register_File.register[14] !== 97)
            $fatal(1, "JAL target or link");
        if (caoky.Decode.Register_File.register[15] !== 32'h80008000 ||
            caoky.Decode.Register_File.register[16] !== 32'h10008070)
            $fatal(1, "Upper immediate or AUIPC base");
        if (caoky.Decode.Register_File.register[18] !== 124 ||
            caoky.Decode.Register_File.register[19] !== 123)
            $fatal(1, "JALR target or link");
        if (caoky.Decode.Register_File.register[21] !== 32'hffffff80 ||
            caoky.Decode.Register_File.register[22] !== 32'h0000ff80 ||
            caoky.Memory.dmem.mem[5] !== 32'hff808000)
            $fatal(1, "Subword forwarding, sign extension or lane selection");
        // Assert reset between edges while a store waits in MEM. Neither
        // that store nor an older register write may leak through reset.
        rst_n = 0;
        caoky.Fetch.IM.mem[0] = 32'h00700093; // addi x1,x0,7
        caoky.Fetch.IM.mem[1] = 32'h00102023; // sw x1,0(x0)
        @(negedge clk);
        rst_n = 1;
        repeat (4) @(negedge clk);
        if (caoky.TraceMemWrite !== 1 || caoky.TraceRegWrite !== 1)
            $fatal(1, "Reset test did not reach simultaneous WB and MEM");
        #2 rst_n = 0;
        #1;
        if ({caoky.TraceMemWrite, caoky.TraceRegWrite, caoky.ValidD} !== 0)
            $fatal(1, "Asynchronous reset did not cancel pending writes");
        @(negedge clk);
        if (caoky.Memory.dmem.mem[0] !== 0 || caoky.Memory.dmem.mem[1] !== 12)
            $fatal(1, "Reset allowed a store or erased existing RAM data");

        // The load result feeds a taken branch and a JALR base. Both must
        // stall exactly once. An illegal wrong-path instruction must vanish.
        caoky.Fetch.IM.mem[0]  = 32'h00402083; // lw x1,4(x0) = 12
        caoky.Fetch.IM.mem[1]  = 32'h00009663; // bne x1,x0,+12
        caoky.Fetch.IM.mem[2]  = 32'hffffffff;
        caoky.Fetch.IM.mem[3]  = 32'h00102023;
        caoky.Fetch.IM.mem[4]  = 32'h00402103; // lw x2,4(x0) = 12
        caoky.Fetch.IM.mem[5]  = 32'h015101e7; // jalr x3,21(x2) -> 32
        caoky.Fetch.IM.mem[6]  = 32'hffffffff;
        caoky.Fetch.IM.mem[7]  = 32'h00102023;
        caoky.Fetch.IM.mem[8]  = 32'h00118213; // addi x4,x3,1
        caoky.Fetch.IM.mem[9]  = 32'h0000006f; // jal x0,0
        rst_n = 1;
        repeat (23) @(negedge clk);
        if (stalls !== 2 || caoky.Memory.dmem.mem[0] !== 0 ||
            caoky.Decode.Register_File.register[4] !== 25)
            $fatal(1, "Load-dependent branch or JALR");
        $display("PASS tb_pipeline");
        $finish;
    end
endmodule
