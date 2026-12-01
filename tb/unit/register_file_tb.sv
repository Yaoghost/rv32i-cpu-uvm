`timescale 1ns/1ps
module register_file_tb;
    import riscv_pkg::*;
    logic clk=0, rst_n=0, rd_we;
    reg_addr_t rs1_addr, rs2_addr, rd_addr;
    word_t rs1_data, rs2_data, rd_data;

    register_file dut(.*);
    always #5 clk=~clk;

    task automatic write_reg(input reg_addr_t a,input word_t d);
        @(negedge clk); rd_we=1; rd_addr=a; rd_data=d;
        @(posedge clk); #1; rd_we=0;
    endtask

    initial begin
        rs1_addr=0; rs2_addr=0; rd_we=0; rd_addr=0; rd_data=0;
        repeat(2) @(posedge clk); rst_n=1;

        write_reg(5'd5,32'h1234_5678);
        rs1_addr=5; #1; assert(rs1_data===32'h1234_5678);

        write_reg(5'd10,32'hDEAD_BEEF);
        rs2_addr=10; #1; assert(rs2_data===32'hDEAD_BEEF);

        write_reg(5'd0,32'hFFFF_FFFF);
        rs1_addr=0; #1; assert(rs1_data===32'h0);

        $display("REGISTER FILE TEST COMPLETE");
        $finish;
    end
endmodule
