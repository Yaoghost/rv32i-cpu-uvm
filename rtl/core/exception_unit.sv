module exception_unit
    import riscv_pkg::*;
(
    input  logic             illegal_instr,
    input  logic             misaligned_access,
    input  logic             is_load,
    input  logic             is_store,
    input  logic             instr_addr_misaligned,
    input  logic             ecall,
    input  logic             ebreak,

    output logic             trap_taken,
    output exception_cause_t trap_cause
);

    always_comb begin
        trap_taken = 1'b0;
        trap_cause = EXC_ILLEGAL_INSTR;

        if (illegal_instr) begin
            trap_taken = 1'b1;
            trap_cause = EXC_ILLEGAL_INSTR;
        end
        else if (instr_addr_misaligned) begin
            trap_taken = 1'b1;
            trap_cause = EXC_INSTR_ADDR_MISALIGNED;
        end
        else if (ebreak) begin
            trap_taken = 1'b1;
            trap_cause = EXC_BREAKPOINT;
        end
        else if (ecall) begin
            trap_taken = 1'b1;
            trap_cause = EXC_ECALL_MMODE;
        end
        else if (misaligned_access && is_load) begin
            trap_taken = 1'b1;
            trap_cause = EXC_LOAD_ADDR_MISALIGNED;
        end
        else if (misaligned_access && is_store) begin
            trap_taken = 1'b1;
            trap_cause = EXC_STORE_ADDR_MISALIGNED;
        end
    end

endmodule
