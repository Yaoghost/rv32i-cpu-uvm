module forwarding_unit
    import riscv_pkg::*;
(
    input  reg_addr_t id_ex_rs1,
    input  reg_addr_t id_ex_rs2,

    input  logic      ex_mem_reg_write,
    input  logic      ex_mem_mem_read,
    input  reg_addr_t ex_mem_rd,

    input  logic      mem_wb_reg_write,
    input  reg_addr_t mem_wb_rd,

    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);

    always_comb begin
        forward_a = 2'b00;
        forward_b = 2'b00;

        // EX/MEM has priority because it contains the newer result.
        if (ex_mem_reg_write &&
            !ex_mem_mem_read &&
            (ex_mem_rd != 5'd0) &&
            (ex_mem_rd == id_ex_rs1))
            forward_a = 2'b10;
        else if (mem_wb_reg_write &&
                 (mem_wb_rd != 5'd0) &&
                 (mem_wb_rd == id_ex_rs1))
            forward_a = 2'b01;

        if (ex_mem_reg_write &&
            !ex_mem_mem_read &&
            (ex_mem_rd != 5'd0) &&
            (ex_mem_rd == id_ex_rs2))
            forward_b = 2'b10;
        else if (mem_wb_reg_write &&
                 (mem_wb_rd != 5'd0) &&
                 (mem_wb_rd == id_ex_rs2))
            forward_b = 2'b01;
    end

endmodule
