module branch_unit
    import riscv_pkg::*;
(
    input  word_t      rs1_data,
    input  word_t      rs2_data,
    input  branch_op_t branch_op,
    output logic       branch_taken
);

    always_comb begin
        branch_taken = 1'b0;

        case (branch_op)
            BR_EQ:  branch_taken = (rs1_data == rs2_data);
            BR_NE:  branch_taken = (rs1_data != rs2_data);
            BR_LT:  branch_taken = ($signed(rs1_data) <  $signed(rs2_data));
            BR_GE:  branch_taken = ($signed(rs1_data) >= $signed(rs2_data));
            BR_LTU: branch_taken = (rs1_data <  rs2_data);
            BR_GEU: branch_taken = (rs1_data >= rs2_data);
            default: branch_taken = 1'b0;
        endcase
    end

endmodule
