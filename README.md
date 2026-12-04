# RV32I RISC-V CPU + UVM Verification

A SystemVerilog implementation of an RV32I RISC-V processor with a verification environment that will grow from directed unit tests into a full UVM-based flow.

## Current status

Implemented RTL:
- Common RISC-V package and type definitions
- ALU
- Register file
- Immediate generator
- Instruction field decoder
- Main control unit
- Branch comparison unit
- Program counter register
- Next-PC selection logic
- Load/store unit

Implemented unit-level testbenches:
- ALU
- Register file
- Immediate generator
- Decoder
- Control unit

Current milestone:
- Single-cycle CPU integration

Planned after single-cycle integration:
- Full RV32I instruction testing
- 5-stage pipeline
- Forwarding and hazard handling
- Assertions
- UVM agents and sequences
- Architectural reference model
- Scoreboard
- Functional coverage
- Regression

## Architecture target

The first complete core is a single-cycle RV32I processor. The design will then be converted into a classic 5-stage in-order pipeline:

IF -> ID -> EX -> MEM -> WB

## Major build path

ALU -> Register File -> Immediate Generator -> Decoder -> Control -> Branch/PC Logic -> Load/Store -> Single-Cycle CPU -> Full RV32I -> 5-Stage Pipeline -> Forwarding/Hazards -> Assertions -> UVM -> Reference Model -> Scoreboard -> Coverage -> Regression

## Simulation

Xcelium targets are included in the Makefile for environments with Cadence tools available.

`make alu`

`make regfile`
