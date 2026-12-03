module immediate_gen
    import riscv_pkg::*;
(
    input  word_t     instruction,
    input  imm_type_t imm_type,
    output word_t     immediate
);

    always_comb begin
        immediate = '0;

        case (imm_type)
            IMM_I: begin
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:20]
                };
            end

            IMM_S: begin
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:25],
                    instruction[11:7]
                };
            end

            IMM_B: begin
                immediate = {
                    {19{instruction[31]}},
                    instruction[31],
                    instruction[7],
                    instruction[30:25],
                    instruction[11:8],
                    1'b0
                };
            end

            IMM_U: begin
                immediate = {
                    instruction[31:12],
                    12'b0
                };
            end

            IMM_J: begin
                immediate = {
                    {11{instruction[31]}},
                    instruction[31],
                    instruction[19:12],
                    instruction[20],
                    instruction[30:21],
                    1'b0
                };
            end

            default: immediate = '0;
        endcase
    end

endmodule
