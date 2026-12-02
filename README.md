# Single-Cycle RV32 Core

A single-cycle RISC-V processor written in SystemVerilog for the Nexys A7 (Artix-7) board. The included program finds the greatest common divisor of two numbers.

## Supported instructions

| Type | Instructions |
|---|---|
| R | `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` |
| I | `addi`, `slli`, `slti`, `sltiu`, `xori`, `srli`, `srai`, `ori`, `andi`, `lw`, `jalr` |
| S | `sw` |
| B | `beq`, `bne` |
| J | `jal` |

## Limitations

- Instruction and data memories hold 32 words each.
- Loads and stores are whole, aligned words. There is no `lb`, `lh`, `sb` or `sh`.
- No `lui`, `auipc`, `blt`, `bge`, `bltu`, `bgeu`, `fence`, `ecall` or `ebreak`.
- The board shows one decimal digit; values above 9 leave it blank.

## Test

Needs Verilator 5.

```
make test
```

`TB.sv` runs the core in lockstep with a reference model and compares the PC, registers and data memory after every instruction, using the GCD program and 2000 random programs. It also checks the seven segment digits, and fails if any supported instruction or branch outcome is never exercised. GitHub Actions runs it on every push.

## Files

- `RiscV_SS_Processor.sv`: top level
- `DataPath.sv`, `Controller.sv`: datapath and control
- `SevenSegDecoder.sv`: board display
- `IM_Data.mem`, `DM_Data.mem`: program and data (`AssemblyLanguageCode.txt` is the program source)
- `TB.sv`: testbench

## Author

Aziz Haider
