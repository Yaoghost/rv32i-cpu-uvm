`timescale 1ns/1ps

module control_unit_tb;

    import riscv_pkg::*;

    opcode_t opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    logic reg_write;
    logic mem_write;
    logic branch;
    logic jump;
    logic jalr;
    alu_op_t alu_op;
    imm_type_t imm_type;
    op_a_sel_t op_a_sel;
    op_b_sel_t op_b_sel;
    wb_sel_t wb_sel;
    logic illegal_instr;

    control_unit dut (
        .opcode        (opcode),
        .funct3        (funct3),
        .funct7        (funct7),
        .reg_write     (reg_write),
        .mem_write     (mem_write),
        .branch        (branch),
        .jump          (jump),
        .jalr          (jalr),
        .alu_op        (alu_op),
        .imm_type      (imm_type),
        .op_a_sel      (op_a_sel),
        .op_b_sel      (op_b_sel),
        .wb_sel        (wb_sel),
        .illegal_instr (illegal_instr)
    );

    initial begin
        opcode = OPCODE_OP;
        funct3 = 3'b000;
        funct7 = 7'b0000000;
        #1;
        assert(reg_write == 1);
        assert(alu_op == ALU_ADD);
        assert(op_b_sel == OP_B_RS2);

        funct7 = 7'b0100000;
        #1;
        assert(alu_op == ALU_SUB);

        opcode = OPCODE_OP_IMM;
        funct3 = 3'b000;
        funct7 = 7'b0000000;
        #1;
        assert(reg_write == 1);
        assert(op_b_sel == OP_B_IMM);
        assert(imm_type == IMM_I);

        opcode = OPCODE_LOAD;
        funct3 = 3'b010;
        #1;
        assert(reg_write == 1);
        assert(wb_sel == WB_MEM);

        opcode = OPCODE_STORE;
        #1;
        assert(reg_write == 0);
        assert(mem_write == 1);
        assert(imm_type == IMM_S);

        opcode = OPCODE_BRANCH;
        #1;
        assert(branch == 1);
        assert(imm_type == IMM_B);

        opcode = OPCODE_JAL;
        #1;
        assert(jump == 1);
        assert(jalr == 0);
        assert(reg_write == 1);
        assert(wb_sel == WB_PC4);

        opcode = OPCODE_JALR;
        #1;
        assert(jump == 1);
        assert(jalr == 1);

        $finish;
    end

endmodule
