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

Implemented unit-level testbenches:
- ALU
- Register file

Planned next:
- Branch comparison unit
- PC / next-PC logic
- Immediate-generator, decoder, and control-unit unit tests
- Load/store unit
- Single-cycle CPU integration
- 5-stage pipeline
- Forwarding and hazard handling
- Assertions
- UVM agents, sequences, reference model, scoreboard, and functional coverage

## Architecture target

The first complete core will be a single-cycle RV32I processor. The design will then be converted into a classic 5-stage pipeline:

IF -> ID -> EX -> MEM -> WB

## Major build path

ALU -> Register File -> Immediate Generator -> Decoder -> Control -> Branch/PC Logic -> Single-Cycle CPU -> Load/Store -> Full RV32I -> 5-Stage Pipeline -> Forwarding/Hazards -> Assertions -> UVM -> Reference Model -> Scoreboard -> Coverage -> Regression

## Simulation

Xcelium targets are included in the Makefile for environments with Cadence tools available.

`make alu`

`make regfile`
