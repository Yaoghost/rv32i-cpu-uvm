package riscv_pkg;
    parameter int XLEN = 32;
    parameter int REG_COUNT = 32;
    typedef logic [XLEN-1:0] word_t;
    typedef logic [4:0] reg_addr_t;

    typedef enum logic [3:0] {
        ALU_ADD, ALU_SUB, ALU_AND, ALU_OR, ALU_XOR,
        ALU_SLL, ALU_SRL, ALU_SRA, ALU_SLT, ALU_SLTU
    } alu_op_t;
endpackage
