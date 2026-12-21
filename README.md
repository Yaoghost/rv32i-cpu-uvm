# RV32I RISC-V CPU + UVM Verification

SystemVerilog implementation and verification of an RV32I processor developed through three microarchitectural stages:

1. single-cycle RV32I core
2. classic 5-stage in-order pipeline
3. 2-wide speculative out-of-order core

The project is designed as both a CPU-microarchitecture implementation and a design-verification portfolio project. Verification uses Cadence Xcelium/UVM, an independent architectural reference model, retirement-level scoreboarding, SystemVerilog Assertions, directed regression, constrained-random stimulus, and functional coverage.

## Implemented CPU architectures

### Single-cycle RV32I

Implements the RV32I integer datapath including:

- register-register and immediate ALU operations
- byte/halfword/word loads and stores
- signed and unsigned loads
- all six conditional branch types
- LUI / AUIPC
- JAL / JALR
- misalignment detection
- FENCE
- ECALL / EBREAK
- architectural trap handling

The single-cycle regression has observed Xcelium PASS results across the main RV32I integer instruction groups.

### 5-stage in-order pipeline

Pipeline stages:

```text
IF -> ID -> EX -> MEM -> WB
```

Implemented mechanisms include:

- IF/ID, ID/EX, EX/MEM, and MEM/WB pipeline registers
- EX/MEM and MEM/WB forwarding
- store-data forwarding
- explicit prevention of forwarding a load address as load data
- load-use hazard detection
- frontend stall and ID/EX bubble insertion
- EX-stage branch/jump resolution
- wrong-path flush
- retirement-level architectural observation
- pipeline SVA
- ISA and microarchitectural functional coverage

## 2-wide out-of-order core

The OoO implementation is a speculative superscalar RV32I backend with:

- 2-wide instruction fetch
- 64-entry branch predictor / BTB with 2-bit saturating counters
- 2-wide decode and rename
- speculative rename table
- committed rename table
- 64-entry physical register file
- readiness tracking
- physical-register free list
- branch rename/free-list checkpoints
- 16-entry reorder buffer
- 16-entry issue queue
- oldest-ready wakeup/select
- 2 ALU/control execution lanes
- 2 completion/CDB slots
- 16-entry load/store queue
- conservative in-order memory scheduling
- store-at-commit memory semantics
- up to 2-wide in-order retirement
- precise exceptions
- branch-misprediction recovery
- precise trap recovery

Detailed architecture documentation is in:

`docs/OOO_ARCHITECTURE.md`

### OoO datapath

```text
           2-wide Fetch + Branch Prediction
                         |
                     Decode x2
                         |
                 Register Rename
                  RAT + Free List
                         |
                  ROB Allocation
                         |
               +---------+---------+
               |                   |
          Issue Queue              LSQ
               |                   |
        ALU/Control x2          Memory EX
               |                   |
               +-------- CDB -------+
                         |
              Physical Register File
                         |
                  ROB Completion
                         |
                In-Order Commit x2
                         |
                Architectural State
```

Instructions can complete out of order, but architectural state changes only through ROB-ordered retirement.

## Register renaming and speculation

The core removes WAR/WAW name dependencies by mapping architectural registers to physical registers.

Each destination allocation records:

- new physical destination
- previous physical mapping
- ROB index

RAW dependencies are represented by physical source tags. CDB broadcasts wake waiting operands in the issue queue and LSQ.

The core keeps both:

- a speculative RAT
- a committed RAT

Branch checkpoints preserve the speculative RAT and free-list state. On branch misprediction, all younger ROB/IQ/LSQ work is discarded and rename/free-list state is restored from the branch checkpoint.

The checkpoint design supports two control instructions entering in one dispatch bundle. A lane-0 checkpoint represents state immediately after lane 0; a lane-1 checkpoint represents state after both lanes.

## Memory ordering

The current LSQ intentionally uses conservative memory scheduling.

Loads and stores execute in program order inside the LSQ while non-memory instructions may execute out of order around them.

Stores do not modify architectural memory when they execute. They buffer address/data/strobes and update memory only when the matching ROB entry commits.

This guarantees wrong-path stores cannot modify memory.

## Precise exceptions

Execution units report exceptions to the ROB rather than redirecting immediately.

Implemented precise causes include:

- illegal instruction
- instruction-address misalignment
- load-address misalignment
- store-address misalignment
- ECALL
- EBREAK

When a fault reaches the completed ROB head:

- the faulting instruction does not retire
- all younger speculative state is flushed
- speculative RAT is restored from the committed RAT
- the free list is reconstructed from committed mappings
- frontend redirects to `0x00000100`

## UVM verification architecture

The in-order and OoO cores share the same architectural checking strategy.

### In-order environment

```text
rv32i_env
├── IMEM agent
├── DMEM agent
├── retire monitor
├── independent reference model
├── scoreboard
├── ISA coverage
└── pipeline microarchitectural coverage
```

### OoO environment

```text
rv32i_ooo_env
├── dual-port IMEM agent
├── DMEM agent
├── dual-retirement monitor
├── independent reference model
├── scoreboard
├── ISA retirement coverage
└── OoO microarchitectural coverage
```

The OoO retirement monitor serializes same-cycle retirement as lane 0 then lane 1. The reference model therefore sees the architectural instruction stream in order even though DUT execution can occur out of order.

The reference model owns its own:

- program image
- expected PC
- architectural register state
- byte-addressed data memory

It does **not** reproduce the DUT's RAT, PRF, ROB, IQ, LSQ, predictor, or execution timing.

This makes the checker architecturally independent from the implementation it verifies.

## Scoreboard

The scoreboard compares expected and actual retirement events in order.

Compared architectural state includes:

- retired PC
- retired instruction
- register-write enable
- architectural destination register
- writeback value
- store enable
- store address
- store data
- byte strobes

An earlier Xcelium UVM memory smoke test produced 13/13 retirement matches with zero mismatches and zero UVM errors.

## Functional coverage

### ISA retirement coverage

Coverage sampled only at architectural retirement includes:

- major RV32I opcode classes
- all integer ALU operations
- immediate ALU classes
- LB/LH/LW/LBU/LHU
- SB/SH/SW
- all six branch types
- architectural register usage
- register and memory side effects

### In-order microarchitectural coverage

Includes:

- load-use stalls
- control flushes
- branch taken/not-taken
- branch vs jump flush
- EX/MEM forwarding
- MEM/WB forwarding
- operand-A/B forwarding combinations

### OoO microarchitectural coverage

Includes:

- dispatch width
- issue width
- commit width
- ROB occupancy
- issue-queue occupancy
- LSQ occupancy
- free-list pressure
- correct predictions
- branch mispredictions
- recovery events
- dispatch/issue/commit width cross coverage

Three-wide issue is explicitly illegal because the backend has two CDB slots.

## Assertions

Pipeline SVA checks include:

- frontend hold on load-use hazard
- bubble insertion
- wrong-path flush
- no simultaneous memory read/write

OoO SVA checks include:

- valid dispatch/commit lane ordering
- consecutive dual retirement
- one-store retirement bandwidth
- x0 protection
- valid branch checkpoint on recovery
- unique simultaneous CDB destinations
- ROB/free-list capacity invariants
- committed store has matching LSQ side effect
- precise trap redirect

## Directed and random tests

The regression suite includes:

- memory smoke
- arithmetic
- forwarding dependencies
- all branch types
- JAL/JALR
- constrained-random ALU programs
- deterministic ISA coverage closure
- pipeline microarchitecture closure
- OoO WAW/WAR/RAW stress
- store/load ordering
- branch misprediction recovery
- JAL/JALR recovery
- precise OoO trap smoke

## Xcelium commands

Run the in-order UVM regression:

```bash
make uvm-regression
```

Run the dedicated OoO stress test:

```bash
make ooo-uvm
```

Run the OoO precise-trap test:

```bash
make ooo-trap
```

Run the full OoO UVM regression:

```bash
make ooo-regression
```

Run the complete project validation flow:

```bash
make full-regression
```

Run an individual OoO UVM test:

```bash
make ooo-uvm-test TEST=rv32i_ooo_branch_test
```

## Validation status

The RTL/UVM/SVA/coverage source implementation for the complete roadmap is present in the repository.

Earlier single-cycle and in-order milestones have observed Xcelium PASS results recorded in `PROJECT_ROADMAP.txt`.

The newly integrated OoO core and the latest coverage/assertion additions are currently **implementation complete but awaiting the full Xcelium validation run**. They should not be described as simulation-verified until that regression has been executed successfully.

## Repository structure

```text
rtl/
├── core/       # single-cycle + in-order building blocks
├── ooo/        # superscalar out-of-order microarchitecture
└── riscv_pkg.sv

tb/
├── assertions/
├── unit/
└── uvm/
    ├── imem/
    ├── ooo_imem/
    ├── dmem/
    ├── retire/
    ├── ooo_retire/
    ├── interfaces/
    ├── refmodel/
    ├── scoreboard/
    ├── coverage/
    ├── env/
    ├── sequences/
    ├── tests/
    └── top/

docs/
├── UVM_DESIGN_NOTES.md
└── OOO_ARCHITECTURE.md
```
