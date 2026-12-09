interface dmem_if(input logic clk);
    import riscv_pkg::*;

    logic       rst_n;
    word_t      addr;
    word_t      wdata;
    word_t      rdata;
    logic [3:0] wstrb;
    logic       we;
    logic       re;

endinterface
