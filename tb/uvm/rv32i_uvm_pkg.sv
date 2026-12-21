package rv32i_uvm_pkg;

    import uvm_pkg::*;
    import riscv_pkg::*;

    `include "uvm_macros.svh"

    `uvm_analysis_imp_decl(_retire)
    `uvm_analysis_imp_decl(_program)

    `include "imem_item.sv"
    `include "imem_sequencer.sv"
    `include "imem_driver.sv"
    `include "imem_monitor.sv"
    `include "imem_agent.sv"
    `include "ooo_imem_driver.sv"
    `include "ooo_imem_monitor.sv"
    `include "ooo_imem_agent.sv"

    `include "dmem_item.sv"
    `include "dmem_sequencer.sv"
    `include "dmem_driver.sv"
    `include "dmem_monitor.sv"
    `include "dmem_agent.sv"

    `include "retire_item.sv"
    `include "retire_monitor.sv"
    `include "ooo_retire_monitor.sv"

    `include "rv32i_ref_model.sv"
    `include "rv32i_scoreboard.sv"
    `include "rv32i_coverage.sv"
    `include "rv32i_microarch_coverage.sv"
    `include "rv32i_ooo_microarch_coverage.sv"

    `include "rv32i_env.sv"
    `include "rv32i_ooo_env.sv"
    `include "imem_smoke_sequence.sv"
    `include "memory_smoke_sequence.sv"
    `include "arithmetic_sequence.sv"
    `include "forwarding_sequence.sv"
    `include "branch_sequence.sv"
    `include "jump_sequence.sv"
    `include "random_alu_sequence.sv"
    `include "coverage_closure_sequence.sv"
    `include "microarch_closure_sequence.sv"
    `include "ooo_stress_sequence.sv"
    `include "rv32i_base_test.sv"
    `include "rv32i_ooo_base_test.sv"
    `include "rv32i_imem_smoke_test.sv"
    `include "rv32i_memory_smoke_test.sv"
    `include "rv32i_arithmetic_test.sv"
    `include "rv32i_forwarding_test.sv"
    `include "rv32i_branch_test.sv"
    `include "rv32i_jump_test.sv"
    `include "rv32i_random_alu_test.sv"
    `include "rv32i_coverage_closure_test.sv"
    `include "rv32i_microarch_closure_test.sv"
    `include "rv32i_ooo_regression_tests.sv"
    `include "rv32i_ooo_stress_test.sv"

endpackage
