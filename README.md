# Five-stage RISC-V CPU

A 32-bit in-order Verilog processor with a five-stage pipeline, forwarding, load-use interlocks and two synchronous block memories. The integrated top is `RISC_V_CPU`. It runs the supplied program starting at address zero.

## Run the tests

Install Python 3.8 or later and Icarus Verilog. From the repository root, with `iverilog` and `vvp` on PATH, run

```sh
python tests/run.py
```

The runner builds in a temporary directory and returns a nonzero exit code on a mismatch. It runs eight self-checking testbenches, 18 branch cases, 16 call/return programs and 48 deterministic programs of 225 instructions. The Python reference compares register destinations, writeback PCs, values, store addresses, source data and store widths.

| Test | Main checks |
|---|---|
| `tb_RISC_V_CPU` | Full program, all 32 nonzero register writes and two stores via the public ports |
| `tb_pipeline` | Bypass priority, load dependencies, redirects, wrong-path operations and reset during pending writes |
| `tb_traps` | 17 fault and ordering cases, including faults on squashed paths |
| `tb_instruction_*` | Five individual stage tests |

The example writes 5 to byte addresses 0 and 4, counts down from 3, jumps forward and finishes in a `jal x0,0` loop. At that point `x1 = 0xDEADC000`, `x2 = 0xBEEF0000` and `x31 = 20`.

## Datapath

```mermaid
flowchart LR
    IF["IF · PC and instruction ROM"] --> ID["ID · decode and register file"]
    ID --> EX["EX · ALU and branch resolution"]
    EX --> MEM["MEM · data RAM"]
    MEM --> WB["WB · result selection"]
    MEM -. "ALU result" .-> EX
    WB -. "writeback" .-> EX
    WB -. "same-cycle bypass" .-> ID
    EX -. "redirect" .-> IF
```

- `instruction_fetch.v` keeps the PC and the registered output of `instruction_rom.v` aligned. A stall holds both. A redirect invalidates the younger instruction.
- `instruction_decode.v` selects only registers actually read by the instruction. Writes to `x0` are ignored. A simultaneous read of the WB destination receives the new value.
- `instruction_execute.v` resolves branches on forwarded operands. `hazard_unit.v` gives the newest MEM ALU result priority over WB. A dependent instruction after a load stalls for one cycle. A taken transfer clears both younger pipeline slots.
- `instruction_memory.v` captures the metadata for the synchronous read in `data_memory.v`. The return word, byte lane, signedness and register destination reach WB together.
- `instruction_writeback.v` selects the ALU result, load data or link address. `trap_unit.v` preserves the first synchronous fault and prevents younger side effects.

### Instructions

| Group | Operations |
|---|---|
| Register ALU | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| Immediate ALU | ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI |
| Loads and stores | LB, LH, LW, LBU, LHU, SB, SH, SW |
| Branches | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jumps and upper immediates | JAL, JALR, LUI, AUIPC |
| Ordering and environment | FENCE, ECALL, EBREAK |

The instruction encodings follow [RV32I](https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html). FENCE has no extra work in this single-core, in-order local-memory system. ECALL and EBREAK stop the core through the trap interface below. The project has no privileged trap handler, CSR file, interrupt controller, compressed instructions or M extension. These regressions do not constitute formal ISA certification.

### Clock, reset and memories

`clk` is sampled on its rising edge. Asserting `rst_n` low resets the PC, pipeline state, register file and trap outputs. Release reset synchronously with the clock. Data RAM is initialized to zero at configuration and retains its contents across CPU resets.

The ROM and little-endian RAM have separate byte-addressed ranges of 0–1023, each holding 256 words. Instructions require four-byte alignment. Data accesses require natural alignment. Unmapped addresses never wrap to a low memory location.

To change the program, edit `RISC-V_CPU.srcs/sources_1/new/memfile.mem`. Use eight hexadecimal digits per instruction. The optional `@ff` directive selects word 255. Unused locations are initialized to NOP. Replace the expected trace in `tb_RISC_V_CPU.v` when replacing the demo. Generated tests use private copies.

## Top-level outputs

Sample each trace channel at the rising edge. Payloads are meaningful only when the corresponding enable is high. When both channels fire, WB is the older instruction.

| Enable | Payload |
|---|---|
| `TraceRegWrite` | `TracePC` is the address of the instruction writing `TraceResult` to nonzero register `TraceRD` |
| `TraceMemWrite` | `TraceAddress` is the byte address, `TraceData` is the unshifted source value and `TraceSize` is 0, 1 or 2 for byte, halfword or word |

### Synchronous faults

`Trap` stays high until reset. `TrapPC`, `TrapCause` and `TrapValue` stay stable. Older instructions can finish. The faulting instruction and younger instructions cannot write a register or RAM. A misaligned taken target faults at the control transfer. An aligned, unmapped target faults on fetch, allowing the older jump to save its link.

The four-bit cause numbers use the [RISC-V exception code assignments](https://docs.riscv.org/reference/isa/v20260120/priv/machine.html). This design uses code 11 for ECALL and reports the event externally. Reset restarts at zero.

| Cause | Event | TrapValue |
|---|---|---|
| 0 | Taken target is misaligned | Target address |
| 1 | Fetch outside ROM | Fetch address |
| 2 | Unsupported instruction | Instruction bits |
| 3 | EBREAK | 0 |
| 4 / 5 | Misaligned / unmapped load | Effective address |
| 6 / 7 | Misaligned / unmapped store | Effective address |
| 11 | ECALL | 0 |

## Vivado

Open `RISC-V_CPU.xpr`, choose `tb_RISC_V_CPU` in Simulation Sources and run behavioral simulation to completion. The demo finishes at 680 ns including the startup reset. For a different simulation top, use a fresh waveform layout. The project file was created in Vivado 2018.3. Tests below were run with Vivado 2022.2.

The automated check works on a temporary copy so that project upgrades cannot change the original. When Vivado is on PATH, use

```sh
python tests/vivado_check.py --mode all --reports reports
```

Use `--vivado "D:/path/to/Vivado/2022.2/bin/vivado.bat"` if needed. The optional reports directory must be new. `--mode rtl` runs all eight XSim benches. `--mode fpga` synthesizes the CPU, checks block RAM inference and latches, places and routes the core, checks internal setup and hold slack, then simulates the synthesized functional netlist with the same demo scoreboard.

### Verified implementation

Vivado 2022.2 produced the following results after routing the core with a 10 ns clock and `BUFGCTRL_X0Y0` as the modeled input clock source.

| Metric | Result |
|---|---:|
| Slice LUTs | 1,603 |
| Slice registers | 1,595 |
| RAMB18E1 | 2 |
| DSPs | 0 |
| Routed nets | 2,758 of 2,758 |
| Routing errors | 0 |
| Worst setup slack | +0.179 ns |
| Worst hold slack | +0.132 ns |

Both RTL and post-synthesis functional simulation passed the program scoreboard. Results may vary with device, clock source, tool version and implementation strategy.

This is an out-of-context check on `xc7k70tfbv676-1`. It covers internal synchronous paths with a 10 ns clock. Physical I/O, asynchronous reset release, board-specific constraints, bitstream generation and hardware operation require separate integration and validation.

## Contributing

Bug reports, verification improvements, and RTL enhancements are welcome.

For substantial changes, open an issue first and describe the intended behavior. Please keep changes modular and include a focused testbench or reproducible simulation procedure whenever possible.

## Author

Developed by [nguyen-ky2910](https://github.com/nguyen-ky2910) as an educational project in RISC-V architecture, pipelined processor design, and Verilog RTL development.

## License

No license file is currently included in this repository

Unless a license is added, copyright remains with the repository owner and reuse is not automatically granted. If the project is intended for open-source reuse, consider adding a standard license such as:

- MIT License
- BSD 2-Clause License
- Apache License 2.0
