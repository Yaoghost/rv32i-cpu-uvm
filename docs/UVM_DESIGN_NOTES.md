# UVM Environment Design Notes

## Why agents are organized around interfaces

The UVM environment is organized around externally visible DUT interfaces rather than around internal RTL modules.

For this CPU, the major external transaction boundaries are:

1. Instruction memory (IMEM)
   - DUT outputs a fetch address.
   - Environment returns an instruction.
   - This is naturally modeled as an active memory agent.

2. Data memory (DMEM)
   - DUT outputs address, write data, strobes, and read/write controls.
   - Environment returns read data.
   - This is naturally modeled as another active memory agent.

Internal units such as the ALU, decoder, forwarding unit, hazard detector, and pipeline registers are not separate UVM agents in the CPU-level environment because they are implementation details rather than independent external protocols.

## Why IMEM is the first agent

IMEM is the simplest complete CPU-facing protocol in the current design. It lets the environment control the program being executed while also observing the instruction fetch stream.

Starting with IMEM establishes the fundamental UVM flow:

sequence -> sequencer -> driver -> interface -> DUT
                                      |
DUT -> interface -> monitor -> analysis port

The same structural ideas will be reused for DMEM and later verification components.

## IMEM agent responsibilities

### Sequence item

Represents an instruction-memory entry:
- address
- instruction

The sequence describes the program image at transaction level rather than driving pins directly.

### Sequencer

Coordinates sequence items and provides them to the driver. It separates stimulus generation policy from signal-level driving.

### Driver

Owns active control of the environment side of the IMEM interface. Sequence items populate an address-indexed memory image. The driver responds to the address requested by the CPU and returns the instruction stored at that address.

This address-indexed behavior is required because the CPU, not the sequence, determines fetch order. Branches, jumps, stalls, and flushes can cause non-sequential or repeated fetch addresses.

### Monitor

Passively samples the fetch address and returned instruction and publishes observed transactions through an analysis port. It never drives the DUT.

The monitor output will later feed:
- functional coverage
- debug/logging
- reference-model or scoreboard infrastructure

### Agent

Packages the IMEM sequencer, driver, and monitor. In active mode it contains all three. In passive mode only the monitor is needed.

## UVM design rule for this project

Before adding a UVM component, answer:

1. What verification problem does this component solve?
2. What DUT interface or transaction does it represent?
3. Is it active stimulus, passive observation, prediction, checking, or coverage?
4. What information should enter and leave the component?
5. Could the same responsibility be handled more cleanly by an existing component?

The goal is to build a reusable verification architecture rather than mechanically creating UVM classes.


## DMEM modeling decisions

The DMEM agent is active because the environment must drive the DUT's read-data input. It is reactive: the CPU initiates memory requests, while the driver responds.

The internal memory model is byte-addressed. This matches the DUT's four write strobes and naturally supports byte, halfword, and word stores. A store updates only the selected byte lanes. A load returns the aligned 32-bit word; the DUT load/store unit is responsible for lane selection and sign/zero extension.

The DMEM monitor samples address, write data, read data, strobes, and read/write controls. It publishes a complete memory transaction but does not determine whether the transaction is architecturally correct. Checking belongs in the scoreboard/reference-model layer.

The initial memory smoke program performs a store followed by a load and then immediately consumes the load result. This exercises the DMEM responder together with the existing pipeline load-use hazard handling.


## Retirement monitoring

Retirement is not modeled as an agent because it is not an external protocol and requires no stimulus. A standalone passive monitor is sufficient.

The pipeline carries PC, instruction, register-write information, and store side-effect metadata to WB so one coherent architectural event can be observed per retired instruction. This avoids checking speculative or wrong-path instructions that may appear in IF, ID, or EX but never become architecturally visible.

The retire transaction contains:
- PC
- instruction
- register-write enable, destination register, and writeback data
- store enable, address, data, and write strobes

This transaction is the DUT-side input that the future scoreboard will compare against the independent architectural reference model.


## Architectural reference model

The reference model represents architectural RV32I behavior rather than the DUT pipeline microarchitecture. It owns an independent register file and byte-addressed memory model and computes expected architectural side effects from instruction semantics.

The retire monitor provides the PC and instruction used to identify the instruction being modeled. The reference model does not use DUT ALU results, DUT register-file contents, or DUT writeback data to compute expected register and memory effects.

The first implementation covers the main integer ALU operations, immediate ALU operations, LUI, AUIPC, JAL/JALR link writes, loads, and stores. Branches currently have no register/memory side effect in the expected transaction; independent next-PC checking will be added separately.

Current limitation: instruction identity is still synchronized from the DUT retire transaction. A later strengthening step should give the model an independent program image / expected-PC stream so the environment can also detect corruption of the instruction carried through the DUT pipeline.


## Scoreboard architecture

The scoreboard consumes two ordered retirement streams:
- actual retire transactions from the DUT retire monitor
- expected retire transactions from the architectural reference model

Two `uvm_tlm_analysis_fifo` instances decouple arrival timing and allow the scoreboard run phase to block until one transaction from each stream is available. The scoreboard compares transactions in retirement order.

The comparison always checks the side-effect enables first. Register destination/data are compared only when a register write is expected. Store address/data/strobes are compared only when a store is expected. This avoids treating don't-care payload fields as architectural mismatches.

The scoreboard does not predict behavior. Prediction belongs to the reference model; checking belongs to the scoreboard.

PC and instruction are currently compared primarily for alignment/debug because the reference model still receives instruction identity from the DUT retire stream. Independent expected-PC/program-image prediction remains a future strengthening step.


## Functional coverage

Functional coverage is sampled from retired instructions rather than fetched instructions. This prevents wrong-path or flushed instructions from being counted as architecturally exercised.

The coverage component is a `uvm_subscriber #(retire_item)`. The retire monitor broadcasts committed transactions to the coverage subscriber, which decodes instruction fields and samples a covergroup.

Initial coverage points include:
- major RV32I opcode classes
- register-register ALU operation encodings
- immediate ALU operation encodings
- load widths and signed/unsigned variants
- store widths
- branch condition types
- architectural source/destination register usage
- register-write and memory-write side-effect activity

Coverage does not determine correctness. The scoreboard remains responsible for comparing expected and actual behavior.

Taken/not-taken branch coverage and other control-flow outcome coverage are intentionally deferred until the retirement/trace information can represent those outcomes cleanly.


## Base test pattern

All specialized tests inherit from `rv32i_base_test`. The base test owns construction of the shared `rv32i_env`, while each derived test is responsible for choosing and starting its stimulus sequence.

This keeps the verification infrastructure reusable:

- the environment defines agents, monitoring, prediction, checking, and coverage
- the base test creates that environment once
- derived tests select the scenario
- sequences describe the program stimulus

The smoke tests no longer duplicate environment construction code.


## Regression test selection

The shared UVM top is test-agnostic and calls `run_test()` with no hardcoded class name. Individual tests are selected using `+UVM_TESTNAME`, allowing the same compiled verification architecture to run different derived tests.

Initial directed regression tests are:
- memory smoke
- arithmetic
- forwarding dependency chains

The Makefile exposes a generic `uvm-test` target plus named wrappers and a `uvm-regression` target that executes the directed tests sequentially.

Branch/control-flow tests are intentionally not claimed as fully self-checking yet because the current reference model still receives retired PC/instruction identity from the DUT. Independent expected-PC/program-image prediction is required before a branch-path regression can reliably detect wrong control-flow decisions.


## Independent instruction-stream prediction

The reference model now owns its own instruction-stream state instead of deriving the expected PC/instruction from DUT retirement.

The IMEM driver publishes each stimulus-side program-load transaction through an analysis port. The reference model receives those transactions through a named program analysis implementation and stores them in a model-owned `program_image`.

The reference model also owns `expected_pc`, initialized to the architectural reset PC. On each retirement trigger it:
1. fetches the expected instruction from `program_image[expected_pc]`
2. predicts the architectural side effects from model-owned register/memory state
3. predicts the next PC for sequential flow, branches, JAL, and JALR
4. publishes the independently generated expected retirement transaction
5. advances `expected_pc`

Two named analysis implementations are used because the model has two different incoming transaction types/callbacks:
- `write_program(imem_item)`
- `write_retire(retire_item)`

This makes PC/instruction comparison in the scoreboard capable of detecting wrong-path retirement and control-flow errors. Xcelium validation is still required before marking this stage PASS.


## Branch regression

The branch regression uses the reference model's independent `program_image` and `expected_pc` state. It exercises all six RV32I conditional branch types and includes both taken and not-taken outcomes.

Taken branches deliberately place recognizable register-writing instructions on the fall-through path. Those instructions must be flushed and must never retire. Not-taken branches place required instructions on the fall-through path. A wrong branch decision, wrong target, or failed flush therefore changes the retirement PC/instruction stream and is detected by the scoreboard.

The current branch program exercises:
- BEQ taken
- BNE not taken
- BLT taken using a negative signed operand
- BGE taken
- BLTU not taken for the same bit pattern interpreted unsigned
- BGEU taken

This simultaneously checks signed versus unsigned branch comparison semantics.


## Constrained-random ALU regression

A first constrained-random program generator exercises valid RV32I OP and OP-IMM instructions while keeping the program linear and architecturally coherent.

The sequence first initializes a subset of registers with non-zero ADDI values. It then generates randomized arithmetic/logic instructions with legal encodings, randomized destination/source registers, immediates, and shift amounts.

Every other generated instruction consumes the previous instruction's destination register as rs1. This deliberately creates frequent RAW dependencies so the random test stresses forwarding as well as ALU correctness.

The first random generator intentionally excludes random control flow and memory operations. This keeps failures reproducible and diagnosable while the verification environment matures. Random branches/jumps require a program generator that guarantees reachable targets and bounded execution.

The coverage subscriber now reports its instance coverage percentage and number of sampled retired instructions during report_phase.


## Deterministic coverage closure

Coverage closure is not left entirely to constrained random stimulus. A dedicated directed sequence explicitly exercises bins that are not guaranteed by the earlier smoke/regression tests.

The closure sequence covers:
- all RV32I register-register ALU operations, including SRA
- all OP-IMM funct3 classes plus separate SRLI/SRAI cases
- LUI and AUIPC
- SB, SH, and SW
- LB, LH, LW, LBU, and LHU

The memory portion writes a known all-ones value and reloads it with signed and unsigned byte/halfword operations, allowing the scoreboard/reference model to validate both memory semantics and sign/zero extension while the coverage model closes the corresponding bins.

The sequence uses explicit instruction encoder helper functions rather than opaque hexadecimal literals so the relationship between ISA fields and generated machine code remains visible.


## Microarchitectural coverage

ISA retirement coverage and pipeline microarchitectural coverage are intentionally separated.

The retirement coverage subscriber samples committed instructions and measures ISA-visible behavior. A separate `rv32i_microarch_coverage` component observes internal pipeline events through a dedicated observation-only virtual interface.

Initial microarchitectural coverage includes:
- load-use stall asserted/deasserted
- control flush asserted/deasserted
- branch taken vs not taken
- branch-triggered vs jump-triggered flush
- forwarding source for operand A: register file, EX/MEM, or MEM/WB
- forwarding source for operand B: register file, EX/MEM, or MEM/WB
- cross coverage of operand-A and operand-B forwarding selections

Reserved forwarding encoding `2'b11` and simultaneous branch/jump flush classification are illegal bins. The component also reports event counts for load-use stalls and control flushes.

The interface is observation-only and does not drive DUT behavior. This preserves the independence of the architectural reference model and keeps microarchitectural implementation coverage separate from ISA correctness checking.


## Out-of-order verification architecture

The out-of-order core intentionally reuses the architectural verification model rather than creating a second predictor that mirrors the ROB, RAT, PRF, issue queue, or scheduler.

The verification boundary remains architectural retirement.

The OoO DUT may:
- fetch speculatively
- rename architectural registers
- issue independent uops out of program order
- complete results out of order
- execute wrong-path instructions internally

None of those events are considered architectural until the ROB commits them.

The dual-retirement monitor therefore serializes same-cycle retirement in architectural order:

```text
retire lane 0 -> retire lane 1
```

Both events are converted into the existing `retire_item` transaction and sent through the same reference-model and scoreboard flow used by the in-order core.

This is a major verification advantage: the checker does not need to know *when* an instruction executed. It only needs to know whether the sequence of committed architectural effects is correct.

### Independent program stream

The dual-port IMEM driver still publishes program-load transactions from the stimulus side to the reference model.

The model therefore independently owns:
- `program_image`
- `expected_pc`
- architectural registers
- architectural memory

A wrong-path instruction that incorrectly commits causes a PC/instruction mismatch immediately even if its internal speculative execution looked otherwise valid.

### Why the scoreboard does not model OoO timing

The DUT contains:
- speculative RAT
- committed RAT
- free list
- physical register file
- issue queue
- ROB
- LSQ
- CDBs
- branch predictor
- checkpoint/recovery state

The reference model contains none of those structures.

That is deliberate. Re-implementing the same microarchitecture in the predictor would create common-mode bugs: the DUT and checker could make the same mistake.

Instead, the model behaves like an ISA interpreter and predicts only architectural state.

### OoO microarchitectural coverage

Architectural retirement coverage answers:

> Which ISA-visible behaviors committed?

OoO microarchitectural coverage separately answers:

> Which internal scheduling/speculation mechanisms were exercised?

Coverage includes:
- 0/1/2-wide dispatch
- 0/1/2-wide issue
- 0/1/2-wide commit
- ROB occupancy bands
- issue-queue occupancy bands
- LSQ occupancy bands
- physical-register free-list pressure
- correct branch prediction
- branch misprediction
- branch recovery
- dispatch/issue/commit width combinations

A three-wide issue event is an illegal coverage bin because this backend has two CDB completion slots.

### OoO assertions

The bound assertion layer checks invariants that are difficult to express through architectural retirement alone.

Examples include:
- lane-1 dispatch requires lane 0
- lane-1 retirement requires lane 0
- dual retirement uses consecutive ROB positions
- one-store-per-cycle commit bandwidth
- no architectural write to x0
- recovery requests require a valid branch checkpoint
- simultaneous CDB results cannot target the same nonzero physical register
- ROB and free-list occupancies stay within configured capacities
- an architectural store retirement has a matching LSQ side effect
- precise traps redirect to the trap vector

These assertions complement the scoreboard rather than replace it.

### OoO stress regression

The dedicated OoO stress sequence intentionally combines several dependency classes:

- RAW dependencies for wakeup/select
- WAW dependencies to exercise register renaming
- older-read / younger-write patterns that would be WAR hazards without renaming
- independent arithmetic to permit out-of-order issue
- store followed by load
- load-dependent arithmetic
- cold taken branch misprediction
- JAL recovery
- JALR recovery
- deliberate wrong-path register writes

The architectural scoreboard should observe only the correct in-order committed stream.

### Precise exception test

Precise exceptions are tested separately from the normal retirement scoreboard because a faulting instruction is specifically required **not to retire**.

The `cpu_ooo_trap_tb` smoke test places:
1. an older legal instruction
2. an unsupported SYSTEM instruction
3. a younger register-writing instruction

The expected behavior is:
- the older instruction may retire
- the faulting instruction never retires
- the younger instruction never retires
- the ROB reports an illegal-instruction trap at the fault PC
- the frontend redirects to `0x00000100`

This validates the architectural property that a precise exception occurs between the older committed prefix and all younger speculative work.

## Final validation policy

Repository status distinguishes **implementation complete** from **simulation verified**.

The full source roadmap is implemented. Earlier milestones have observed Xcelium PASS results. The integrated OoO core and latest regression/coverage/assertion work remain validation-pending until the complete Xcelium flow is executed.

The final validation command is:

```bash
make full-regression
```

No OoO PASS or coverage percentage should be claimed on a resume or README until those results have actually been observed.
