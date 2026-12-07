module hazard_detection_unit
    import riscv_pkg::*;
(
    input  logic      id_ex_valid,
    input  logic      id_ex_mem_read,
    input  reg_addr_t id_ex_rd,

    input  logic      if_id_valid,
    input  reg_addr_t if_id_rs1,
    input  reg_addr_t if_id_rs2,
    input  logic      if_id_uses_rs1,
    input  logic      if_id_uses_rs2,

    output logic      load_use_stall
);

    always_comb begin
        load_use_stall = 1'b0;

        if (id_ex_valid &&
            id_ex_mem_read &&
            (id_ex_rd != 5'd0) &&
            if_id_valid &&
            ((if_id_uses_rs1 && (id_ex_rd == if_id_rs1)) ||
             (if_id_uses_rs2 && (id_ex_rd == if_id_rs2)))) begin
            load_use_stall = 1'b1;
        end
    end

endmodule
