module ooo_decode_lane
    import riscv_pkg::*;
(
    input  logic  valid,
    input  word_t pc,
    input  word_t instruction,
    input  logic  predicted_taken,
    input  word_t predicted_target,
    output ooo_uop_t uop
);

    opcode_t   opcode;
    reg_addr_t rd;
    reg_addr_t rs1;
    reg_addr_t rs2;
    logic [2:0] funct3;
    logic [6:0] funct7;

    logic reg_write;
    logic mem_read;
    logic mem_write;
    logic branch;
    logic jump;
    logic jalr;
    logic illegal_instr;

    alu_op_t    alu_op;
    imm_type_t  imm_type;
    op_a_sel_t  op_a_sel;
    op_b_sel_t  op_b_sel;
    wb_sel_t    wb_sel;
    branch_op_t branch_op;
    word_t      immediate;

    decoder u_decoder (
        .instruction (instruction),
        .opcode      (opcode),
        .rd          (rd),
        .funct3      (funct3),
        .rs1         (rs1),
        .rs2         (rs2),
        .funct7      (funct7)
    );

    control_unit u_control (
        .opcode        (opcode),
        .funct3        (funct3),
        .funct7        (funct7),
        .reg_write     (reg_write),
        .mem_read      (mem_read),
        .mem_write     (mem_write),
        .branch        (branch),
        .jump          (jump),
        .jalr          (jalr),
        .alu_op        (alu_op),
        .imm_type      (imm_type),
        .op_a_sel      (op_a_sel),
        .op_b_sel      (op_b_sel),
        .wb_sel        (wb_sel),
        .branch_op     (branch_op),
        .illegal_instr (illegal_instr)
    );

    immediate_gen u_immediate (
        .instruction (instruction),
        .imm_type    (imm_type),
        .immediate   (immediate)
    );

    always_comb begin
        uop                  = '0;
        uop.valid            = valid;
        uop.pc               = pc;
        uop.instruction      = instruction;
        uop.opcode           = opcode;
        uop.funct3           = funct3;
        uop.rs1              = rs1;
        uop.rs2              = rs2;
        uop.rd               = rd;
        uop.immediate        = immediate;
        uop.alu_op           = alu_op;
        uop.op_a_sel         = op_a_sel;
        uop.op_b_sel         = op_b_sel;
        uop.wb_sel           = wb_sel;
        uop.branch_op        = branch_op;
        uop.reg_write        = reg_write;
        uop.mem_read         = mem_read;
        uop.mem_write        = mem_write;
        uop.branch           = branch;
        uop.jump             = jump;
        uop.jalr             = jalr;
        uop.illegal_instr    = illegal_instr;
        uop.predicted_taken  = predicted_taken;
        uop.predicted_target = predicted_target;
    end

endmodule
