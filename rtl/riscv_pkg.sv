package riscv_pkg;

    parameter int XLEN = 32;
    parameter int REG_COUNT = 32;

    typedef logic [XLEN-1:0] word_t;
    typedef logic [4:0]      reg_addr_t;

    typedef enum logic [3:0] {
        ALU_ADD,
        ALU_SUB,
        ALU_AND,
        ALU_OR,
        ALU_XOR,
        ALU_SLL,
        ALU_SRL,
        ALU_SRA,
        ALU_SLT,
        ALU_SLTU
    } alu_op_t;

    typedef enum logic [2:0] {
        IMM_I,
        IMM_S,
        IMM_B,
        IMM_U,
        IMM_J
    } imm_type_t;

    typedef enum logic [6:0] {
        OPCODE_LOAD     = 7'b0000011,
        OPCODE_MISC_MEM = 7'b0001111,
        OPCODE_OP_IMM   = 7'b0010011,
        OPCODE_AUIPC  = 7'b0010111,
        OPCODE_STORE  = 7'b0100011,
        OPCODE_OP     = 7'b0110011,
        OPCODE_LUI    = 7'b0110111,
        OPCODE_BRANCH = 7'b1100011,
        OPCODE_JALR   = 7'b1100111,
        OPCODE_JAL    = 7'b1101111,
        OPCODE_SYSTEM = 7'b1110011
    } opcode_t;

    typedef enum logic [1:0] {
        OP_A_RS1,
        OP_A_PC,
        OP_A_ZERO
    } op_a_sel_t;

    typedef enum logic {
        OP_B_RS2,
        OP_B_IMM
    } op_b_sel_t;

    typedef enum logic [1:0] {
        WB_ALU,
        WB_MEM,
        WB_PC4
    } wb_sel_t;

    typedef enum logic [2:0] {
        BR_EQ,
        BR_NE,
        BR_LT,
        BR_GE,
        BR_LTU,
        BR_GEU
    } branch_op_t;

    typedef enum logic [3:0] {
        EXC_INSTR_ADDR_MISALIGNED = 4'd0,
        EXC_ILLEGAL_INSTR         = 4'd2,
        EXC_BREAKPOINT            = 4'd3,
        EXC_LOAD_ADDR_MISALIGNED  = 4'd4,
        EXC_STORE_ADDR_MISALIGNED = 4'd6,
        EXC_ECALL_MMODE           = 4'd11
    } exception_cause_t;

endpackage
