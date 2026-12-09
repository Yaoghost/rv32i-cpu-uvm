interface retire_if(input logic clk);
    import riscv_pkg::*;

    logic       rst_n;
    logic       valid;
    word_t      pc;
    word_t      instruction;

    logic       rd_we;
    reg_addr_t  rd;
    word_t      rd_data;

    logic       mem_we;
    word_t      mem_addr;
    word_t      mem_wdata;
    logic [3:0] mem_wstrb;

endinterface
