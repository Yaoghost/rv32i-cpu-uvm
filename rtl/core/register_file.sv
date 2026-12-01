module register_file import riscv_pkg::*; (
    input logic clk,
    input logic rst_n,
    input reg_addr_t rs1_addr,
    input reg_addr_t rs2_addr,
    output word_t rs1_data,
    output word_t rs2_data,
    input logic rd_we,
    input reg_addr_t rd_addr,
    input word_t rd_data
);
    word_t registers [0:REG_COUNT-1];
    integer i;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < REG_COUNT; i++)
                registers[i] <= '0;
        end else if (rd_we && (rd_addr != 5'd0)) begin
            registers[rd_addr] <= rd_data;
        end
    end

    always_comb begin
        rs1_data = (rs1_addr == 5'd0) ? '0 : registers[rs1_addr];
        rs2_data = (rs2_addr == 5'd0) ? '0 : registers[rs2_addr];
    end
endmodule
