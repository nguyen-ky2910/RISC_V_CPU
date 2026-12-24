`timescale 1ns / 1ps

module tb_pipeline;
    reg clk, rst_n;
    integer i, stalls;
    RISC_V_CPU caoky(.clk(clk), .rst_n(rst_n));

    initial clk = 0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!rst_n)
            stalls <= 0;
        else if (caoky.StallF)
            stalls <= stalls + 1;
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

        repeat (2) @(negedge clk);
        rst_n = 1;
        repeat (27) @(negedge clk);
        if (stalls !== 3) $fatal(1, "Expected 3 load stalls, got %0d", stalls);
        if (caoky.Decode.Resgister_File.register[3] !== 24 ||
            caoky.Decode.Resgister_File.register[6] !== 24 ||
            caoky.Memory.dmem.mem[4] !== 24)
            $fatal(1, "Load to ALU, store address or store data");
        if (caoky.Decode.Resgister_File.register[7] !== 6 ||
            caoky.Decode.Resgister_File.register[8] !== 0 ||
            caoky.Decode.Resgister_File.register[10] !== 16)
            $fatal(1, "Unused operand, x0 or forwarding priority");
        $display("PASS tb_pipeline");
        $finish;
    end
endmodule
