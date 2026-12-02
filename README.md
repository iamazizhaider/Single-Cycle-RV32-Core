# Single-Cycle RV32 Core

A single-cycle RISC-V processor written in SystemVerilog for the Nexys A7 (Artix-7) board. The included program finds the greatest common divisor of two numbers.

## Supported instructions

| Type | Instructions |
|---|---|
| R | `add`, `sub`, `sltu`, `xor`, `or`, `and` |
| I | `addi`, `sltiu`, `xori`, `ori`, `andi`, `lw` |
| S | `sw` |
| B | `beq`, `bne` |

## Limitations

- Data memory is addressed by word: an address of 1 means the second word. This differs from the byte addressing in the RISC-V specification.
- Instruction and data memories hold 32 words each.
- No shifts, `slt`, `slti`, jumps, upper-immediate instructions or other branch conditions.
- The seven segment decoder shows digits 4 to 9 incorrectly.

## Test

Needs Verilator 5.

```
make test
```

`TB.sv` runs the core in lockstep with a reference model and compares the PC, registers and data memory after every instruction, using the GCD program and 500 random programs. It fails if any supported instruction or branch outcome is never exercised. GitHub Actions runs it on every push.

## Files

- `RiscV_SS_Processor.sv`: top level
- `DataPath.sv`, `Controller.sv`: datapath and control
- `IM_Data.mem`, `DM_Data.mem`: program and data (`AssemblyLanguageCode.txt` is the program source)
- `TB.sv`: testbench

## Author

Aziz Haider
