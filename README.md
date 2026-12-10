# 64-bit Pipelined ARM CPU

A five-stage, 64-bit ARM-style CPU developed in SystemVerilog for a computer architecture course. The processor extends a single-cycle design to support pipelined instruction execution, data forwarding, branching, and memory operations.

## Architecture

```text
IF -> IF/ID -> ID -> ID/EX -> EX -> EX/MEM -> MEM -> MEM/WB -> WB
```

- 64-bit ALU and program counter, with 32-bit instructions.
- 32 architectural registers, with X31 hardwired to zero.
- Four condition flags: Negative, Zero, Overflow, and Carry.
- EX/MEM and MEM/WB forwarding, with priority given to the newest available result.
- Writeback-to-Decode bypassing.
- One load delay slot and one branch delay slot.
- Branch resolution in Execute with valid-bit-based flushing.
- Structural gate-level datapath using D flip-flops and 50 ps gate delays, with a maximum of four inputs per gate.

## Instruction Set

| Instruction | Description |
| --- | --- |
| `ADDI` | Add immediate |
| `ADDS` | Add and set flags |
| `SUBS` | Subtract and set flags |
| `B` | Unconditional branch |
| `B.LT` | Branch if signed less than |
| `BL` | Branch and link (X30 = PC + 4) |
| `BR` | Branch to register address |
| `CBZ` | Branch if register is zero |
| `LDUR` | Load from memory |
| `STUR` | Store to memory |

The instruction encodings and delay slots follow the course-specific (EE469) ARM/LEGv8 ISA subset.

## Simulation and Testing

Select a benchmark in `instructmem.sv` and run the following command in ModelSim:

```tcl
do runlab.do
```

Benchmarks cover arithmetic, memory operations, forwarding, branching, recursive Fibonacci, and bubble sort. Waveforms display register contents, the program counter, flags, data memory, and pipeline signals.

## Tools

SystemVerilog, ModelSim, and Tcl.
