# RV32I RISC-V CPU + UVM Verification

A SystemVerilog implementation of an RV32I RISC-V processor with a verification environment that will grow from directed unit tests into a full UVM-based flow.

## Project goal

The project is intentionally staged from a simple architectural implementation toward a high-performance out-of-order CPU:

1. Complete a working single-cycle RV32I core
2. Convert the design into a classic 5-stage in-order pipeline
3. Add forwarding, hazard handling, branch flushing, and assertions
4. Build a UVM verification environment with agents, sequences, an architectural reference model, a scoreboard, functional coverage, and regressions
5. Extend the microarchitecture toward a superscalar out-of-order design

The long-term OoO architecture target includes:
- Register renaming
- Physical register file
- Free list
- Dispatch
- Issue queue / reservation stations
- Reorder buffer (ROB)
- Multiple execution units
- Load/store queue
- In-order retirement / commit
- Branch prediction and speculative execution
- Recovery on branch misprediction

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
- Single-cycle CPU integration complete
- End-to-end Xcelium smoke test PASS (`ADDI`, `ADD`, `SW`, `LW`, taken `BEQ`)

## Architecture progression

Single-Cycle RV32I
-> 5-Stage In-Order Pipeline
-> Forwarding / Hazards / Branch Handling
-> UVM Verification
-> Superscalar / Out-of-Order RV32I

## Simulation

Xcelium targets are included in the Makefile for environments with Cadence tools available.

`make alu`

`make regfile`
