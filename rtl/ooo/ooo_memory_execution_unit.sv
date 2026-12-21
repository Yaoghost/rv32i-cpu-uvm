module ooo_memory_execution_unit
    import riscv_pkg::*;
(
    input  logic     valid,
    input  ooo_uop_t uop,
    input  word_t    src1_value,
    input  word_t    src2_value,

    input  word_t    dmem_rdata,
    output logic     dmem_re,
    output word_t    dmem_addr,

    output cdb_result_t result,

    output logic      mem_complete_valid,
    output logic      mem_complete_pop,
    output word_t     mem_complete_addr,
    output word_t     mem_complete_wdata,
    output logic [3:0] mem_complete_wstrb
);

    word_t effective_addr;
    word_t load_data;
    word_t store_data;
    logic [3:0] store_strb;
    logic illegal_mem_op;
    logic misaligned_access;

    assign effective_addr = src1_value + uop.immediate;
    assign dmem_addr      = effective_addr;

    load_store_unit u_lsu (
        .is_load           (valid && uop.mem_read),
        .is_store          (valid && uop.mem_write),
        .funct3            (uop.funct3),
        .addr_offset       (effective_addr[1:0]),
        .rs2_data          (src2_value),
        .mem_rdata         (dmem_rdata),
        .load_data         (load_data),
        .mem_wdata         (store_data),
        .mem_wstrb         (store_strb),
        .illegal_mem_op    (illegal_mem_op),
        .misaligned_access (misaligned_access)
    );

    assign dmem_re = valid && uop.mem_read &&
                     !illegal_mem_op && !misaligned_access;

    always_comb begin
        result                   = '0;
        result.valid             = valid;
        result.rob_idx           = uop.rob_idx;
        result.prd               = uop.prd;
        result.value             = uop.mem_read ? load_data : '0;
        result.exception         = valid && (illegal_mem_op || misaligned_access);
        result.exception_cause   = '0;
        result.branch_mispredict = 1'b0;
        result.recovery_pc       = '0;

        if (valid && illegal_mem_op)
            result.exception_cause = EXC_ILLEGAL_INSTR;
        else if (valid && misaligned_access && uop.mem_read)
            result.exception_cause = EXC_LOAD_ADDR_MISALIGNED;
        else if (valid && misaligned_access && uop.mem_write)
            result.exception_cause = EXC_STORE_ADDR_MISALIGNED;

        mem_complete_valid = valid;
        // Loads leave the LSQ after completion. Faulting stores also leave;
        // legal stores remain buffered until their ROB entry commits.
        mem_complete_pop   = valid && (uop.mem_read ||
                                      illegal_mem_op ||
                                      misaligned_access);
        mem_complete_addr  = effective_addr;
        mem_complete_wdata = store_data;
        mem_complete_wstrb = store_strb;
    end

endmodule
