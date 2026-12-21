# Out-of-Order RV32I Architecture

## Scope

The repository contains three architectural stages of the same RV32I processor:

1. single-cycle RV32I core
2. five-stage in-order pipeline
3. two-wide speculative out-of-order RV32I core

The out-of-order implementation is a correctness-first educational microarchitecture. It demonstrates the structures used by modern superscalar CPUs while keeping memory ordering and execution bandwidth constrained enough to reason about and verify.

## Configuration

- XLEN: 32
- Architectural registers: 32
- Fetch / dispatch / retirement width: up to 2 instructions per cycle
- Physical registers: 64
- ROB entries: 16
- Issue queue entries: 16
- LSQ entries: 16
- Branch predictor entries: 64
- Completion buses: 2
- ALU/control execution lanes: 2
- Memory execution lanes: 1
- Architectural store commit ports: 1

Physical registers 0-31 provide the reset architectural mappings. Registers 32-63 form the conservative allocation pool used by the free list.

## High-level flow

```text
2-wide Fetch + Branch Prediction
              |
          Decode x2
              |
      Register Renaming
       RAT + Free List
              |
         ROB Allocation
              |
       +------+------+
       |             |
   Issue Queue       LSQ
       |             |
  ALU/Control x2   Memory EX
       |             |
       +------CDB----+
              |
      Physical Register File
              |
        ROB Completion
              |
      In-Order Commit x2
              |
       Architectural State
```

Execution may finish out of program order. Architectural state changes only through ROB-ordered retirement.

## Branch prediction and frontend

The frontend fetches two sequential instruction addresses per cycle. A 64-entry BTB/BHT predicts control flow using two-bit saturating counters.

The next fetch PC is selected in this order:

1. recovery or trap redirect
2. frontend stall
3. lane-0 predicted taken target
4. lane-1 predicted taken target
5. sequential PC + 8

Lane 1 is suppressed when lane 0 is predicted taken. If lane 0 is predicted not taken, lane 1 may enter the machine speculatively and is later removed if lane 0 mispredicts.

## Register renaming

The rename table maps each architectural register to its youngest physical-register version.

For a destination register:

1. the free list supplies a new physical register
2. the uop records the old physical mapping
3. the speculative RAT points the architectural register to the new physical register
4. the old physical mapping remains live until the newer instruction commits
5. at commit, the old physical register is returned to the free list

This removes WAR and WAW name dependencies. RAW dependencies remain real data dependencies and are represented by physical source tags.

Lane 1 observes lane 0's same-cycle rename, allowing dependencies inside a two-instruction dispatch bundle.

The design also maintains a committed RAT. This is the non-speculative rename state used for precise exception recovery.

## Physical register file

The PRF contains data and a ready bit per physical register.

Allocation clears a destination's ready bit. CDB writeback stores the completed value and marks the physical destination ready.

Issue-queue and LSQ entries carry physical source tags plus source-ready state. Completion broadcasts wake dependent entries. Dispatch also includes same-cycle CDB readiness bypass so a newly inserted consumer cannot miss a completion occurring in the same cycle.

## Dispatch

Up to two decoded instructions are accepted together when required resources are available:

- ROB space
- issue-queue capacity
- LSQ capacity
- physical-register availability

The bundle is compacted by instruction type:

- ALU/control uops enter the issue queue
- loads/stores enter the LSQ

The current resource policy is conservative: dispatch requires both IQ and LSQ headroom even if the current bundle only uses one structure. This can reduce performance but avoids resource-overcommit complexity and does not change architectural correctness.

## Issue queue

The issue queue holds non-memory uops until both physical sources are ready.

Each cycle it selects the two oldest ready uops according to ROB age. Completion results on either CDB wake matching physical source tags.

The backend has two CDB slots. When the memory unit completes an operation, one CDB slot is reserved for that completion, reducing ALU completion bandwidth to one for that cycle.

At most one control-flow uop is accepted for execution in a cycle so branch-predictor update and recovery arbitration remain unambiguous.

## Reorder buffer

The ROB is the ordering authority for the machine.

Each dispatched instruction receives a ROB index. Execution completion may arrive in any order, but commit only examines completed entries at the head.

The ROB supports:

- two allocations per cycle
- two completion updates per cycle
- up to two commits per cycle
- one-store-per-cycle retirement bandwidth
- precise exception state
- branch recovery by truncating all younger entries
- complete flush on precise trap

A completion records that the instruction has finished; it does not make the result architecturally visible. The instruction becomes architectural only when it reaches the ROB head and commits.

## Load/store queue

The LSQ is intentionally conservative.

Memory instructions execute in program order within the LSQ. This avoids speculative load bypass and memory-dependence prediction while still allowing independent non-memory uops to execute out of order around memory operations.

Loads:
- execute at the LSQ head once operands are ready
- return data through the CDB
- leave the LSQ after completion

Stores:
- compute address/data before retirement
- remain buffered in the LSQ
- update external architectural memory only when the matching ROB entry commits

This store-at-commit rule prevents wrong-path stores from modifying memory.

## Branch checkpoints and recovery

Control-flow instructions receive rename/free-list checkpoints indexed by ROB entry.

The checkpoint contains:

- speculative RAT state
- free-list state

The design supports two checkpoint writes in the same dispatch cycle.

For a lane-0 control instruction, the checkpoint represents state immediately after lane 0. Therefore a lane-0 misprediction correctly removes a younger lane-1 instruction from the same bundle.

For a lane-1 control instruction, its checkpoint represents state after both dispatched instructions.

On misprediction:

1. the actual control target is computed
2. frontend PC redirects to the correct target
3. ROB removes younger instructions
4. issue queue removes younger uops
5. LSQ removes younger memory operations
6. speculative RAT restores the branch checkpoint
7. free list restores the checkpoint mask
8. recovering and younger control checkpoints are invalidated

Older unresolved branch checkpoints remain intact.

## Precise exceptions

Execution units report exception metadata into the ROB rather than immediately redirecting the machine.

Supported precise causes include:

- illegal instruction
- instruction-address misalignment
- load-address misalignment
- store-address misalignment
- EBREAK
- ECALL

When a faulting instruction becomes the completed ROB head:

1. normal retirement is suppressed
2. younger speculative state is completely flushed
3. speculative RAT restores the committed RAT
4. the free list is reconstructed from committed physical mappings
5. frontend redirects to trap vector 0x00000100

This preserves precise architectural state: every older instruction has committed and no younger instruction has committed.

## Retirement

The core exposes two retirement lanes. Lane 0 is always older than lane 1.

Retirement reports:

- PC
- instruction
- architectural register write
- architectural destination register and value
- committed store address/data/strobes

This retirement interface is the architectural verification boundary. It intentionally hides internal execution order.

## Verification philosophy

The same architectural reference model used for the in-order core checks the OoO core.

The UVM dual-retirement monitor serializes same-cycle commits as:

```text
lane 0 -> lane 1
```

The independent reference model therefore sees the architectural instruction stream in program order even though the DUT may execute instructions in a different order.

The reference model owns:

- program image
- expected PC
- architectural register state
- architectural memory state

It does not model:

- RAT
- PRF
- issue queue
- ROB timing
- CDB timing
- branch-predictor state

This separation is essential: the scoreboard checks architectural correctness without duplicating the DUT's microarchitecture.

## Coverage

Architectural retirement coverage measures ISA-visible behavior.

OoO microarchitectural coverage separately measures:

- dispatch width
- issue width
- commit width
- ROB occupancy
- issue-queue occupancy
- LSQ occupancy
- free-list pressure
- correct branch predictions
- branch mispredictions
- recovery events
- width cross coverage

Three-wide issue is an illegal bin because the implementation has two completion buses.

## Assertions

OoO SVA verifies invariants including:

- lane-1 dispatch requires lane 0
- lane-1 commit requires lane 0
- dual retirement uses consecutive ROB entries
- no two stores retire in one cycle
- retirement never writes x0
- a recovery request has a valid checkpoint
- memory read/write are not asserted simultaneously
- simultaneous CDB results do not write the same nonzero physical register
- ROB and free-list capacity bounds
- a retiring store has a matching LSQ side effect
- precise traps redirect to 0x00000100

## Validation status

The source implementation and verification plumbing are complete.

Earlier single-cycle and in-order milestones have observed Xcelium PASS results as recorded in the project roadmap. The newly integrated OoO core and latest coverage/assertion additions still require the full Xcelium regression before they should be described as simulation-verified.
