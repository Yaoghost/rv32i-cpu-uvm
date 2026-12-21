package riscv_pkg;

    parameter int XLEN = 32;
    parameter int REG_COUNT = 32;

    // Out-of-order core configuration.
    parameter int OOO_WIDTH          = 2;
    parameter int PHYS_REG_COUNT     = 64;
    parameter int ROB_ENTRIES        = 16;
    parameter int ISSUE_ENTRIES      = 16;
    parameter int LSQ_ENTRIES        = 16;
    parameter int BP_ENTRIES         = 64;

    typedef logic [XLEN-1:0] word_t;
    typedef logic [4:0]      reg_addr_t;
    typedef logic [$clog2(PHYS_REG_COUNT)-1:0] phys_reg_t;
    typedef logic [$clog2(ROB_ENTRIES)-1:0]    rob_idx_t;
    typedef logic [$clog2(ISSUE_ENTRIES)-1:0]  issue_idx_t;
    typedef logic [$clog2(LSQ_ENTRIES)-1:0]    lsq_idx_t;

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

    typedef struct packed {
        logic  valid;
        word_t pc;
        word_t instruction;
    } if_id_t;

    typedef struct packed {
        logic       valid;
        word_t      pc;
        word_t      instruction;
        word_t      rs1_data;
        word_t      rs2_data;
        word_t      immediate;
        reg_addr_t  rs1;
        reg_addr_t  rs2;
        reg_addr_t  rd;
        logic [2:0] funct3;
        alu_op_t    alu_op;
        op_a_sel_t  op_a_sel;
        op_b_sel_t  op_b_sel;
        wb_sel_t    wb_sel;
        branch_op_t branch_op;
        logic       reg_write;
        logic       mem_read;
        logic       mem_write;
        logic       branch;
        logic       jump;
        logic       jalr;
        logic       illegal_instr;
    } id_ex_t;

    typedef struct packed {
        logic      valid;
        word_t     pc;
        word_t     instruction;
        word_t     alu_result;
        word_t     rs2_data;
        word_t     pc_plus4;
        reg_addr_t rd;
        logic [2:0] funct3;
        wb_sel_t   wb_sel;
        logic      reg_write;
        logic      mem_read;
        logic      mem_write;
    } ex_mem_t;

    typedef struct packed {
        logic       valid;
        word_t      pc;
        word_t      instruction;
        word_t      alu_result;
        word_t      load_data;
        word_t      pc_plus4;
        reg_addr_t  rd;
        wb_sel_t    wb_sel;
        logic       reg_write;

        // Store side-effect information is carried to WB for
        // architectural retirement observation.
        logic       mem_write;
        word_t      mem_addr;
        word_t      mem_wdata;
        logic [3:0] mem_wstrb;
    } mem_wb_t;

    typedef struct packed {
        logic       valid;
        word_t      pc;
        word_t      instruction;
        opcode_t    opcode;
        logic [2:0] funct3;
        reg_addr_t  rs1;
        reg_addr_t  rs2;
        reg_addr_t  rd;
        phys_reg_t  prs1;
        phys_reg_t  prs2;
        phys_reg_t  prd;
        phys_reg_t  old_prd;
        rob_idx_t   rob_idx;
        word_t      immediate;
        alu_op_t    alu_op;
        op_a_sel_t  op_a_sel;
        op_b_sel_t  op_b_sel;
        wb_sel_t    wb_sel;
        branch_op_t branch_op;
        logic       src1_ready;
        logic       src2_ready;
        logic       reg_write;
        logic       mem_read;
        logic       mem_write;
        logic       branch;
        logic       jump;
        logic       jalr;
        logic       illegal_instr;
        logic       predicted_taken;
        word_t      predicted_target;
    } ooo_uop_t;

    typedef struct packed {
        logic      valid;
        rob_idx_t  rob_idx;
        phys_reg_t prd;
        word_t     value;
        logic      exception;
        logic [3:0] exception_cause;
        logic      branch_mispredict;
        word_t     recovery_pc;
    } cdb_result_t;

    typedef enum logic [3:0] {
        EXC_INSTR_ADDR_MISALIGNED = 4'd0,
        EXC_ILLEGAL_INSTR         = 4'd2,
        EXC_BREAKPOINT            = 4'd3,
        EXC_LOAD_ADDR_MISALIGNED  = 4'd4,
        EXC_STORE_ADDR_MISALIGNED = 4'd6,
        EXC_ECALL_MMODE           = 4'd11
    } exception_cause_t;

endpackage
