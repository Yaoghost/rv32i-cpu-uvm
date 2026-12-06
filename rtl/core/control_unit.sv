module control_unit
    import riscv_pkg::*;
(
    input opcode_t    opcode,
    input logic [2:0] funct3,
    input logic [6:0] funct7,

    output logic      reg_write,
    output logic      mem_read,
    output logic      mem_write,
    output logic      branch,
    output logic      jump,
    output logic      jalr,

    output alu_op_t   alu_op,
    output imm_type_t imm_type,
    output op_a_sel_t op_a_sel,
    output op_b_sel_t op_b_sel,
    output wb_sel_t   wb_sel,
    output branch_op_t branch_op,

    output logic      illegal_instr
);

    always_comb begin
        reg_write     = 1'b0;
        mem_read      = 1'b0;
        mem_write     = 1'b0;
        branch        = 1'b0;
        jump          = 1'b0;
        jalr          = 1'b0;
        alu_op        = ALU_ADD;
        imm_type      = IMM_I;
        op_a_sel      = OP_A_RS1;
        op_b_sel      = OP_B_RS2;
        wb_sel        = WB_ALU;
        branch_op     = BR_EQ;
        illegal_instr = 1'b0;

        case (opcode)

            OPCODE_OP: begin
                reg_write = 1'b1;

                case (funct3)
                    3'b000: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_ADD;
                            7'b0100000: alu_op = ALU_SUB;
                            default:    illegal_instr = 1'b1;
                        endcase
                    end

                    3'b001:
                        if (funct7 == 7'b0000000) alu_op = ALU_SLL;
                        else illegal_instr = 1'b1;

                    3'b010:
                        if (funct7 == 7'b0000000) alu_op = ALU_SLT;
                        else illegal_instr = 1'b1;

                    3'b011:
                        if (funct7 == 7'b0000000) alu_op = ALU_SLTU;
                        else illegal_instr = 1'b1;

                    3'b100:
                        if (funct7 == 7'b0000000) alu_op = ALU_XOR;
                        else illegal_instr = 1'b1;

                    3'b101: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_SRL;
                            7'b0100000: alu_op = ALU_SRA;
                            default:    illegal_instr = 1'b1;
                        endcase
                    end

                    3'b110:
                        if (funct7 == 7'b0000000) alu_op = ALU_OR;
                        else illegal_instr = 1'b1;

                    3'b111:
                        if (funct7 == 7'b0000000) alu_op = ALU_AND;
                        else illegal_instr = 1'b1;

                    default:
                        illegal_instr = 1'b1;
                endcase
            end

            OPCODE_OP_IMM: begin
                reg_write = 1'b1;
                op_b_sel  = OP_B_IMM;
                imm_type  = IMM_I;

                case (funct3)
                    3'b000: alu_op = ALU_ADD;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;

                    3'b001:
                        if (funct7 == 7'b0000000) alu_op = ALU_SLL;
                        else illegal_instr = 1'b1;

                    3'b101: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_SRL;
                            7'b0100000: alu_op = ALU_SRA;
                            default:    illegal_instr = 1'b1;
                        endcase
                    end

                    default:
                        illegal_instr = 1'b1;
                endcase
            end

            // FENCE orders memory operations. This simple single-cycle core
            // completes memory operations in program order, so FENCE has no
            // additional datapath side effect.
            OPCODE_MISC_MEM: begin
                if (funct3 != 3'b000)
                    illegal_instr = 1'b1;
            end

            OPCODE_LOAD: begin
                mem_read  = 1'b1;
                reg_write = 1'b1;
                op_b_sel  = OP_B_IMM;
                alu_op    = ALU_ADD;
                imm_type  = IMM_I;
                wb_sel    = WB_MEM;
            end

            OPCODE_STORE: begin
                mem_write = 1'b1;
                op_b_sel  = OP_B_IMM;
                alu_op    = ALU_ADD;
                imm_type  = IMM_S;
            end

            OPCODE_BRANCH: begin
                branch   = 1'b1;
                imm_type = IMM_B;

                case (funct3)
                    3'b000: branch_op = BR_EQ;
                    3'b001: branch_op = BR_NE;
                    3'b100: branch_op = BR_LT;
                    3'b101: branch_op = BR_GE;
                    3'b110: branch_op = BR_LTU;
                    3'b111: branch_op = BR_GEU;
                    default: illegal_instr = 1'b1;
                endcase
            end

            OPCODE_LUI: begin
                reg_write = 1'b1;
                op_a_sel  = OP_A_ZERO;
                op_b_sel  = OP_B_IMM;
                alu_op    = ALU_ADD;
                imm_type  = IMM_U;
            end

            OPCODE_AUIPC: begin
                reg_write = 1'b1;
                op_a_sel  = OP_A_PC;
                op_b_sel  = OP_B_IMM;
                alu_op    = ALU_ADD;
                imm_type  = IMM_U;
            end

            OPCODE_JAL: begin
                reg_write = 1'b1;
                jump      = 1'b1;
                imm_type  = IMM_J;
                wb_sel    = WB_PC4;
            end

            OPCODE_SYSTEM: begin
                // Exact ECALL/EBREAK decoding is handled in the exception
                // path. Other SYSTEM encodings are rejected there.
                if (funct3 != 3'b000)
                    illegal_instr = 1'b1;
            end

            OPCODE_JALR: begin
                if (funct3 == 3'b000) begin
                    reg_write = 1'b1;
                    jump      = 1'b1;
                    jalr      = 1'b1;
                    op_b_sel  = OP_B_IMM;
                    alu_op    = ALU_ADD;
                    imm_type  = IMM_I;
                    wb_sel    = WB_PC4;
                end
                else begin
                    illegal_instr = 1'b1;
                end
            end

            default: begin
                illegal_instr = 1'b1;
            end
        endcase
    end

endmodule
