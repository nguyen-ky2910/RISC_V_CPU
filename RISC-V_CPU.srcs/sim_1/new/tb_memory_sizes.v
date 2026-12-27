`timescale 1ns / 1ps

// Use asymmetric memory sizes to catch swapped parameters and truncated indices.
module tb_memory_sizes;
    reg clk, rst_n;
    wire rom_trap, ram_trap;
    wire [3:0] rom_cause, ram_cause;
    wire [31:0] rom_pc, ram_pc, rom_value, ram_value;

    // Last ROM word at 2044. Last RAM word at 508.
    RISC_V_CPU #(.IMEM_ADDR_BITS(9), .DMEM_ADDR_BITS(7), .IMEM_FILE("")) wide_rom (
        .clk(clk), .rst_n(rst_n), .Trap(rom_trap),
        .TrapCause(rom_cause), .TrapPC(rom_pc), .TrapValue(rom_value)
    );

    // Last ROM word at 508. Last RAM word at 2044.
    RISC_V_CPU #(.IMEM_ADDR_BITS(7), .DMEM_ADDR_BITS(9), .IMEM_FILE("")) wide_ram (
        .clk(clk), .rst_n(rst_n), .Trap(ram_trap),
        .TrapCause(ram_cause), .TrapPC(ram_pc), .TrapValue(ram_value)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0;
        @(negedge clk);
        wide_rom.Fetch.IM.mem[0] = 32'h7fc0006f;   // jal x0,2044
        wide_rom.Fetch.IM.mem[511] = 32'h00b00093; // addi x1,x0,11

        wide_ram.Fetch.IM.mem[0] = 32'h01600093;   // addi x1,x0,22
        wide_ram.Fetch.IM.mem[1] = 32'h7e102e23;   // sw x1,2044(x0)
        wide_ram.Fetch.IM.mem[2] = 32'h7fc02103;   // lw x2,2044(x0)
        wide_ram.Fetch.IM.mem[3] = 32'h1f00006f;   // jal x0,496
        wide_ram.Fetch.IM.mem[127] = 32'h00110193; // addi x3,x2,1
        rst_n = 1;
        repeat (18) @(negedge clk);
        if ({rom_trap, rom_cause, rom_pc, rom_value} !== {1'b1, 4'd1, 32'd2048, 32'd2048} ||
            wide_rom.Decode.Register_File.register[1] !== 11)
            $fatal(1, "Wide ROM boundary or retirement");
        if ({ram_trap, ram_cause, ram_pc, ram_value} !== {1'b1, 4'd1, 32'd512, 32'd512} ||
            wide_ram.Decode.Register_File.register[3] !== 23 ||
            wide_ram.Memory.dmem.mem[511] !== 22 || wide_ram.Memory.dmem.mem[255] !== 0)
            $fatal(1, "Narrow ROM or wide RAM alias");

        rst_n = 0;
        @(negedge clk);
        wide_rom.Fetch.IM.mem[0] = 32'h20002003; // lw x0,512(x0)
        wide_ram.Fetch.IM.mem[0] = 32'h00100093; // addi x1,x0,1
        wide_ram.Fetch.IM.mem[1] = 32'h7ff0a003; // lw x0,2047(x1)
        rst_n = 1;
        repeat (10) @(negedge clk);
        if ({rom_trap, rom_cause, rom_pc, rom_value} !== {1'b1, 4'd5, 32'd0, 32'd512} ||
            {ram_trap, ram_cause, ram_pc, ram_value} !== {1'b1, 4'd5, 32'd4, 32'd2048})
            $fatal(1, "Out-of-range loads must not wrap");
        $display("PASS tb_memory_sizes");
        $finish;
    end
endmodule
