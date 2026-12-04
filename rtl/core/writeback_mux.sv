module writeback_mux
    import riscv_pkg::*;
(
    input  wb_sel_t wb_sel,
    input  word_t   alu_result,
    input  word_t   load_data,
    input  word_t   pc_plus4,
    output word_t   wb_data
);

    always_comb begin
        case (wb_sel)
            WB_ALU: wb_data = alu_result;
            WB_MEM: wb_data = load_data;
            WB_PC4: wb_data = pc_plus4;
            default: wb_data = '0;
        endcase
    end

endmodule
