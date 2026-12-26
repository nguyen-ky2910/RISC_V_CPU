# 32-bit Pipelined RISC-V CPU

[![HDL](https://img.shields.io/badge/HDL-Verilog-1f425f.svg)](https://en.wikipedia.org/wiki/Verilog)
[![ISA](https://img.shields.io/badge/ISA-RISC--V%20RV32I-283272.svg)](https://riscv.org/)
[![Tool](https://img.shields.io/badge/Xilinx%20Vivado-2018.3-E01F27.svg)](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado.html)
[![Status](https://img.shields.io/badge/status-educational%20RTL-blue.svg)](#project-status)

A 32-bit educational RISC-V processor with a five-stage Verilog pipeline, forwarding, load-use stalls, and branch recovery. The integrated design is `RISC_V_CPU.v`. Its inputs are `clk` and active-low `rst_n`. Two independent output channels expose accepted register and memory writes for simulation and hardware debugging.

## Quick check

Install Python 3.8+ and Icarus Verilog with `iverilog` and `vvp` available on PATH. From the repository root run

```bash
python tests/run.py
```

The runner builds in a temporary directory. It checks the five pipeline stages, the bundled program, and a directed pipeline test. It checks 18 branch cases and compares 48 deterministic programs of 225 instructions each against a sequential Python model. The generated cases mix register operations, immediate operations, and aligned memory accesses. They check register destinations, values, writeback PCs, store addresses, and store data. Branches and jumps are covered by the directed tests.

A successful run prints seven testbench `PASS` lines, a branch result, and a summary for 10,800 generated instructions. A mismatch stops the run and reports the failing case.

## Architecture

```mermaid
flowchart LR
    IF["IF<br/>Instruction Fetch"] --> ID["ID<br/>Decode & Register Read"]
    ID --> EX["EX<br/>ALU & Branch"]
    EX --> MEM["MEM<br/>Data Memory"]
    MEM --> WB["WB<br/>Write Back"]
    MEM -. "forward" .-> EX
    WB -. "forward" .-> EX
```

### Pipeline Stages

| Stage | Main responsibilities | RTL module |
|---|---|---|
| IF | Program-counter update, instruction fetch, and `PC + 4` generation | `instruction_fetch.v` |
| ID | Instruction decode, register-file access, immediate generation, and ID/EX pipeline registers | `instruction_decode.v` |
| EX | Operand forwarding, ALU operation, branch-target calculation, and EX/MEM pipeline registers | `instruction_execute.v` |
| MEM | Data-memory access and MEM/WB pipeline registers | `instruction_memory.v` |
| WB | Selection of ALU, memory, or `PC + 4` result for register write-back | `instruction_writeback.v` |

The primary integration module is `RISC_V_CPU.v`.

## Instruction scope

| Group | Instructions |
|---|---|
| Register ALU | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| Immediate ALU | ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI |
| Loads | LB, LH, LW, LBU, LHU |
| Stores | SB, SH, SW |
| Branches | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jumps | JAL, JALR |
| Upper immediate | LUI, AUIPC |

## Pipeline behavior

- The register file bypasses WB data on a simultaneous read and write. Register `x0` always reads zero.
- `hazard_unit.v` prioritizes the MEM ALU result over WB. A dependent instruction following a load holds the PC and IF/ID for one cycle. `FlushE` inserts a bubble so the consumer can use the loaded value from WB.
- The EX stage compares forwarded operands. A taken branch or jump redirects the PC and flushes both younger instructions. JAL and JALR save PC + 4. JALR uses forwarded rs1 plus the signed offset and clears bit 0.
- Instruction and data memories each have 256 words and use byte addresses 0 through 1023. Both reads are combinational. Data writes occur at the rising edge. The data memory is little-endian, initialized to zero, and retained across reset.
- The model requires naturally aligned memory accesses and word-aligned instruction addresses. Misaligned or out-of-range data accesses suppress the load writeback or store. Invalid fetch addresses return a NOP. The processor has no trap handler.

## Repository Structure

```text
RISC_V_CPU/
├── RISC-V_CPU.xpr
├── RISC-V_CPU.srcs/
│   ├── sources_1/new/
│   │   ├── RISC_V_CPU.v              # Primary top-level CPU
│   │   ├── instruction_fetch.v       # IF stage
│   │   ├── instruction_decode.v      # ID stage
│   │   ├── instruction_execute.v     # EX stage
│   │   ├── instruction_memory.v      # MEM stage
│   │   ├── instruction_writeback.v   # WB stage
│   │   ├── control_unit_top.v        # Decoder integration
│   │   ├── main_decoder.v            # Main control decoder
│   │   ├── ALU_decoder.v             # ALU control decoder
│   │   ├── hazard_unit.v             # Forwarding, stalls and flushes
│   │   ├── register_file.v
│   │   ├── data_memory.v
│   │   ├── instruction_memmory.v     # Instruction ROM used by IF
│   │   ├── extend.v                  # Immediate generator
│   │   ├── ALU.v
│   │   ├── pc_module.v
│   │   ├── pc_adder.v
│   │   ├── mux_2_1.v
│   │   ├── mux_3_1.v
│   │   └── memfile.mem               # Simulation instruction image
│   └── sim_1/new/
│       ├── tb_RISC_V_CPU.v
│       ├── tb_pipeline.v
│       ├── tb_instruction_fetch.v
│       ├── tb_instruction_decode.v
│       ├── tb_instruction_execute.v
│       ├── tb_instruction_memory.v
│       └── tb_instruction_writeback.v
├── tests/                          # Icarus runner, reference model and trace bench
└── simulation_tb_RISC_V_CPU_behav.wcfg
```

The repository also contains experimental or alternative RTL files. The module hierarchy instantiated by `RISC_V_CPU.v` is the reference implementation documented above.

## Vivado simulation

The project was created in Vivado 2018.3 for `xc7k70tfbv676-1`. Behavioral simulations were also exercised in XSim 2022.2. A newer Vivado release may upgrade the project file when opening it.

1. Open `RISC-V_CPU.xpr`.
2. In **Simulation Sources**, select `tb_RISC_V_CPU` as the simulation top.
3. Choose **Run Simulation → Run Behavioral Simulation**, then **Run All**.
4. Look for `PASS tb_RISC_V_CPU` at 580 ns. The test checks 32 register writes and two stores. The final state includes `x1 = 0xDEADC000`, `x2 = 0xBEEF0000`, `x31 = 20`, and the value 5 at addresses 0 and 4.

Use `tb_pipeline` for dependency, redirection, and byte-lane tests. It loads a separate program in simulation, checks four load stalls, and finishes at 670 ns. The saved waveform layout uses the hierarchy of `tb_RISC_V_CPU`. Select a fresh waveform when changing the simulation top.

The five `tb_instruction_*` benches cover IF, ID, EX, MEM, and WB individually. Testbenches use SystemVerilog system tasks. The design sources remain Verilog.

## Loading a different program

`RISC-V_CPU.srcs/sources_1/new/instruction_memmory.v` reads `memfile.mem` with `$readmemh`. Each eight-digit hexadecimal word represents one instruction. The address directive `@ff` selects the last **word** of the ROM. Unused locations are initialized to NOP. The example counts down from 3, takes a forward JAL, then finishes in a `jal x0,0` loop.

The integrated testbench checks the bundled image. If you change that image, update its expected write sequence or use a separate testbench. The test runner never writes to the project ROM file.

## Project status

This project implements the instruction subset above. System instructions, exceptions, interrupts, CSRs and the M extension are outside its scope. A board implementation needs a wrapper for the trace outputs and board-specific constraints. Behavioral test results do not establish FPGA timing or full ISA compliance.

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
