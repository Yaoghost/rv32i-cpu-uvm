interface ooo_imem_if(input logic clk);
    import riscv_pkg::*;

    logic  rst_n;
    word_t addr0;
    word_t addr1;
    word_t instruction0;
    word_t instruction1;
endinterface
