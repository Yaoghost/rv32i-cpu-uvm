module ex_mem_reg
    import riscv_pkg::*;
(
    input  logic    clk,
    input  logic    rst_n,
    input  logic    stall,
    input  logic    flush,
    input  ex_mem_t d,
    output ex_mem_t q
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
