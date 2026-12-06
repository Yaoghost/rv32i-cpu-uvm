module id_ex_reg
    import riscv_pkg::*;
(
    input  logic   clk,
    input  logic   rst_n,
    input  logic   stall,
    input  logic   flush,
    input  id_ex_t d,
    output id_ex_t q
);

    always_ff @(posedge clk) begin
        if (!rst_n)
            q <= '0;
        else if (flush)
            q <= '0;
        else if (!stall)
            q <= d;
    end

endmodule
