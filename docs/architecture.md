# Architecture

Final DUT:
IF -> IF/ID -> ID -> ID/EX -> EX -> EX/MEM -> MEM -> MEM/WB -> WB

Core blocks:
PC / next-PC logic, instruction-memory interface, decoder, control unit,
immediate generator, register file, ALU, branch unit, load/store unit,
writeback mux, pipeline registers, hazard detection, forwarding.

Verification:
IMEM agent, DMEM agent, monitor, architectural RV32I reference model,
scoreboard, functional coverage, assertions, directed tests, constrained-random regression.
