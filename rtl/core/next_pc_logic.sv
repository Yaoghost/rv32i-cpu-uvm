module next_pc_logic
    import riscv_pkg::*;
(
    input  word_t pc,
    input  word_t immediate,
    input  word_t rs1_data,

    input  logic branch,
    input  logic branch_taken,
    input  logic jump,
    input  logic jalr,

    input  logic trap_taken,
    input  word_t trap_vector,

    output word_t pc_plus4,
    output word_t branch_jump_target,
    output word_t next_pc
);

    always_comb begin
        pc_plus4           = pc + 32'd4;
        branch_jump_target = pc + immediate;
        next_pc            = pc_plus4;

        if (branch && branch_taken)
            next_pc = branch_jump_target;

        if (jump && !jalr)
            next_pc = branch_jump_target;

        if (jump && jalr)
            next_pc = (rs1_data + immediate) & 32'hFFFF_FFFE;

        // Exceptions have highest next-PC priority.
        if (trap_taken)
            next_pc = trap_vector;
    end

endmodule
