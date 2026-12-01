# RV32I RISC-V CPU + UVM Verification

Goal: build a complete RV32I CPU in SystemVerilog, progress from unit-level RTL to a working single-cycle core, convert it into a 5-stage pipeline, and verify it with UVM.

## Current status
Implemented:
- RISC-V package
- ALU
- ALU unit test
- Register file
- Register-file unit test

Everything else is intentionally a TODO placeholder for us to implement together.

## Major build path
ALU -> Register File -> Immediate Generator -> Decoder/Control -> Branch/PC Logic -> Single-Cycle CPU -> Load/Store -> Full RV32I -> 5-Stage Pipeline -> Forwarding/Hazards -> Assertions -> UVM -> Reference Model -> Scoreboard -> Coverage -> Regression

## Run current Xcelium tests
`make alu`
`make regfile`
