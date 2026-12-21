module ooo_alu_execution_unit
    import riscv_pkg::*;
(
    input  logic     valid,
    input  ooo_uop_t uop,
    input  word_t    src1_value,
    input  word_t    src2_value,

    output cdb_result_t result,

    output logic     branch_resolve_valid,
    output rob_idx_t branch_rob_idx,
    output logic     branch_taken,
    output word_t    branch_target,
    output logic     branch_mispredict,
    output word_t    recovery_pc,

    input  logic     predicted_taken,
    input  word_t    predicted_target
);

    word_t operand_a;
    word_t operand_b;
    word_t alu_result;
    logic  actual_taken;
    word_t actual_target;

    always_comb begin
        case (uop.op_a_sel)
            OP_A_RS1:  operand_a = src1_value;
            OP_A_PC:   operand_a = uop.pc;
            default:   operand_a = '0;
        endcase

        case (uop.op_b_sel)
            OP_B_RS2: operand_b = src2_value;
            OP_B_IMM: operand_b = uop.immediate;
            default:  operand_b = '0;
        endcase

        case (uop.alu_op)
            ALU_ADD:  alu_result = operand_a + operand_b;
            ALU_SUB:  alu_result = operand_a - operand_b;
            ALU_AND:  alu_result = operand_a & operand_b;
            ALU_OR:   alu_result = operand_a | operand_b;
            ALU_XOR:  alu_result = operand_a ^ operand_b;
            ALU_SLL:  alu_result = operand_a << operand_b[4:0];
            ALU_SRL:  alu_result = operand_a >> operand_b[4:0];
            ALU_SRA:  alu_result = $signed(operand_a) >>> operand_b[4:0];
            ALU_SLT:  alu_result = ($signed(operand_a) < $signed(operand_b)) ? 32'd1 : 32'd0;
            ALU_SLTU: alu_result = (operand_a < operand_b) ? 32'd1 : 32'd0;
            default:  alu_result = '0;
        endcase

        actual_taken  = 1'b0;
        actual_target = uop.pc + 32'd4;

        if (uop.branch) begin
            case (uop.branch_op)
                BR_EQ:  actual_taken = (src1_value == src2_value);
                BR_NE:  actual_taken = (src1_value != src2_value);
                BR_LT:  actual_taken = ($signed(src1_value) < $signed(src2_value));
                BR_GE:  actual_taken = ($signed(src1_value) >= $signed(src2_value));
                BR_LTU: actual_taken = (src1_value < src2_value);
                BR_GEU: actual_taken = (src1_value >= src2_value);
                default: actual_taken = 1'b0;
            endcase

            if (actual_taken)
                actual_target = uop.pc + uop.immediate;
        end else if (uop.jump) begin
            actual_taken = 1'b1;
            actual_target = uop.jalr
                          ? ((src1_value + uop.immediate) & 32'hFFFF_FFFE)
                          : (uop.pc + uop.immediate);
        end

        result                   = '0;
        result.valid             = valid;
        result.rob_idx           = uop.rob_idx;
        result.prd               = uop.prd;
        result.exception         = valid && uop.illegal_instr;
        result.branch_mispredict = 1'b0;
        result.recovery_pc       = '0;

        case (uop.wb_sel)
            WB_PC4: result.value = uop.pc + 32'd4;
            default: result.value = alu_result;
        endcase

        branch_resolve_valid = valid && (uop.branch || uop.jump);
        branch_rob_idx       = uop.rob_idx;
        branch_taken         = actual_taken;
        branch_target        = actual_target;

        branch_mispredict = branch_resolve_valid &&
                            ((predicted_taken != actual_taken) ||
                             (actual_taken && predicted_taken &&
                              (predicted_target != actual_target)));

        recovery_pc = actual_target;

        result.branch_mispredict = branch_mispredict;
        result.recovery_pc       = recovery_pc;
    end

endmodule
