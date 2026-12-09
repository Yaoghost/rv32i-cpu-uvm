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
- Trap / exception control with `mepc`, `mcause`, and fixed trap vector
- Pipeline stage payload types and IF/ID, ID/EX, EX/MEM, MEM/WB registers
- Basic five-stage in-order datapath
- EX-stage forwarding from EX/MEM and MEM/WB
- One-cycle load-use hazard detection using PC/IF-ID hold plus ID/EX bubble insertion
- EX-stage branch/jump resolution with PC redirect and IF/ID + ID/EX wrong-path flushing

Implemented unit-level testbenches:
- ALU
- Register file
- Immediate generator
- Decoder
- Control unit

Current milestone:
- Single-cycle CPU integration complete and verified in Xcelium
- End-to-end single-cycle smoke test PASS (`ADDI`, `ADD`, `SW`, `LW`, taken `BEQ`)
- RV32I integer execution regression PASS across register-register ALU, immediate ALU, loads, stores, all six conditional branches, `LUI`, `AUIPC`, `JAL`, and `JALR`
- Immediate generator, decoder, control unit, branch unit, PC/next-PC logic, LSU, misalignment handling, traps, FENCE/ECALL/EBREAK, and control-flow alignment verified in Xcelium
- Pipeline registers and the basic five-stage in-order datapath verified in Xcelium
- EX/MEM + MEM/WB forwarding, store-data forwarding, and one-cycle load-use hazard handling verified in Xcelium
- Branch/jump control-hazard flush logic verified in Xcelium
- Pipeline assertions implemented for load-use stall behavior, control flushing, and memory-interface mutual exclusion
- Next milestone: run assertion regression, then begin UVM agents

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


## Verification status

The current single-cycle core has passed an Xcelium directed regression covering the main RV32I integer execution datapath.

Verified instruction groups:
- R-type integer ALU operations
- I-type integer ALU operations
- LB, LH, LW, LBU, LHU
- SB, SH, SW
- BEQ, BNE, BLT, BGE, BLTU, BGEU
- LUI and AUIPC
- JAL and JALR

Verified single-cycle completeness work:
- Misaligned load/store detection and side-effect suppression verified in Xcelium
- Architectural trap redirection/cause capture verified in Xcelium (`mepc`, `mcause`, side-effect suppression, redirect to `0x100`)
- FENCE handling verified as an in-order no-op in the current core
- ECALL / EBREAK trap behavior verified in Xcelium
- Control-flow target alignment and JALR legality verified in Xcelium


Final single-cycle audit additions:
- JALR requires funct3 = 000
- Taken branch/JAL/JALR targets are checked for 4-byte instruction alignment in RV32I
- Misaligned control-flow targets raise instruction-address-misaligned exception cause 0


## Verification notes

- The control-unit test passes, but Xcelium currently reports two unconnected output-port warnings for `mem_read` and `branch_op` in `control_unit_tb.sv`. This is a testbench cleanup item, not an RTL failure.


## Assertions

Pipeline SVA checks are kept in `tb/assertions/pipeline_assertions.sv` and bound onto `cpu_pipeline`. The current checks verify frontend hold + ID/EX bubble insertion on load-use stalls, wrong-path clearing after taken control transfers, and that the simple data-memory interface never asserts read and write together.


## UVM environment

The UVM environment now contains active IMEM and DMEM agents plus a passive retire monitor. The IMEM agent supplies an address-indexed program image and monitors fetches. The DMEM agent models byte-addressed state, applies DUT write strobes on stores, returns zero-wait-state read data on loads, and publishes observed memory transactions through an analysis port. Agents are responsible for protocol stimulus/response and observation; architectural correctness checking is intentionally deferred to the reference model and scoreboard.


### UVM design rationale

The CPU-level UVM environment is organized around external transaction boundaries rather than internal RTL blocks. IMEM and DMEM are modeled as agents because they are independently driven/monitored interfaces. Internal blocks such as the ALU, decoder, forwarding logic, and pipeline registers remain implementation details at this verification level. Detailed design reasoning is captured in `docs/UVM_DESIGN_NOTES.md`.


### Retirement observation

A passive retire monitor observes the instruction that reaches WB and publishes one architectural transaction containing PC, instruction, register-write information, and store side-effect information. Retirement is modeled as a standalone monitor rather than an agent because it is observation-only and has no driver or sequencer responsibility.
