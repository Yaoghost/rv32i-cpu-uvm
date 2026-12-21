interface ooo_retire_if(input logic clk);
    import riscv_pkg::*;

    logic rst_n;

    logic  valid0;
    word_t pc0;
    word_t instruction0;
    logic  rd_we0;
    reg_addr_t rd0;
    word_t rd_data0;
    logic  mem_we0;
    word_t mem_addr0;
    word_t mem_wdata0;
    logic [3:0] mem_wstrb0;

    logic  valid1;
    word_t pc1;
    word_t instruction1;
    logic  rd_we1;
    reg_addr_t rd1;
    word_t rd_data1;
    logic  mem_we1;
    word_t mem_addr1;
    word_t mem_wdata1;
    logic [3:0] mem_wstrb1;
endinterface
