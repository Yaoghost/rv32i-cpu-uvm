interface imem_if(input logic clk);
    import riscv_pkg::*;

    logic  rst_n;
    word_t addr;
    word_t instruction;

endinterface
