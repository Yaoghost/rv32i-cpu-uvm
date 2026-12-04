# Architecture

## Near-term CPU

The first complete processor is a single-cycle RV32I core.

The next implementation is a classic 5-stage in-order pipeline:

IF -> ID -> EX -> MEM -> WB

Core blocks:
- PC / next-PC logic
- Instruction-memory interface
- Decoder
- Control unit
- Immediate generator
- Register file
- ALU
- Branch comparator
- Load/store unit
- Data-memory interface
- Writeback mux
- Pipeline registers
- Hazard detection
- Forwarding

## Verification architecture

- IMEM agent
- DMEM agent
- Architectural RV32I reference model
- Scoreboard
- Functional coverage
- Assertions
- Directed tests
- Constrained-random regression

## Long-term out-of-order target

After the in-order core and verification environment are stable, the microarchitecture will be extended toward an out-of-order RV32I CPU with:

- Register renaming
- Physical register file
- Free list
- Dispatch
- Issue queue / reservation stations
- Reorder buffer
- Multiple execution units
- Load/store queue
- Branch prediction
- Speculative execution
- In-order architectural commit
- Misprediction recovery

The architectural behavior remains RV32I while the internal execution becomes increasingly decoupled from program order.
