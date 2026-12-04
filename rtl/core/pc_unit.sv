module pc_unit
    import riscv_pkg::*;
(
    input  logic  clk,
    input  logic  rst_n,
    input  word_t next_pc,
    output word_t pc
);

    always_ff @(posedge clk) begin
        if (!rst_n)
            pc <= '0;
        else
            pc <= next_pc;
    end

endmodule
