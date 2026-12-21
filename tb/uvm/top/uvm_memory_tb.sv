`timescale 1ns/1ps

module uvm_memory_tb;

    import uvm_pkg::*;
    import riscv_pkg::*;
    import rv32i_uvm_pkg::*;

    logic clk = 1'b0;
    logic rst_n = 1'b0;

    word_t instruction;
    word_t imem_addr;

    word_t dmem_rdata;
    word_t dmem_addr;
    word_t dmem_wdata;
    logic [3:0] dmem_wstrb;
    logic dmem_we;
    logic dmem_re;

    imem_if   imem_vif(clk);
    dmem_if   dmem_vif(clk);
    retire_if    retire_vif(clk);
    microarch_if microarch_vif(clk);

    cpu_pipeline dut (
        .clk         (clk),
        .rst_n       (rst_n),
        .instruction (instruction),
        .imem_addr   (imem_addr),
        .dmem_rdata  (dmem_rdata),
        .dmem_addr   (dmem_addr),
        .dmem_wdata  (dmem_wdata),
        .dmem_wstrb  (dmem_wstrb),
        .dmem_we     (dmem_we),
        .dmem_re     (dmem_re)
    );

    always #5 clk = ~clk;

    assign imem_vif.rst_n = rst_n;
    assign imem_vif.addr  = imem_addr;
    assign instruction    = imem_vif.instruction;

    assign dmem_vif.rst_n = rst_n;
    assign dmem_vif.addr  = dmem_addr;
    assign dmem_vif.wdata = dmem_wdata;
    assign dmem_vif.wstrb = dmem_wstrb;
    assign dmem_vif.we    = dmem_we;
    assign dmem_vif.re    = dmem_re;
    assign dmem_rdata     = dmem_vif.rdata;

    // Retirement observation is taken from the instruction currently
    // committing at WB. These are observation-only connections.
    assign retire_vif.rst_n       = rst_n;
    assign retire_vif.valid       = dut.mem_wb_q.valid;
    assign retire_vif.pc          = dut.mem_wb_q.pc;
    assign retire_vif.instruction = dut.mem_wb_q.instruction;
    assign retire_vif.rd_we       = dut.mem_wb_q.reg_write && (dut.mem_wb_q.rd != 5'd0);
    assign retire_vif.rd          = dut.mem_wb_q.rd;
    assign retire_vif.rd_data     = dut.wb_data;
    assign retire_vif.mem_we      = dut.mem_wb_q.mem_write;
    assign retire_vif.mem_addr    = dut.mem_wb_q.mem_addr;
    assign retire_vif.mem_wdata   = dut.mem_wb_q.mem_wdata;
    assign retire_vif.mem_wstrb   = dut.mem_wb_q.mem_wstrb;

    // Observation-only microarchitectural signals for coverage.
    assign microarch_vif.rst_n          = rst_n;
    assign microarch_vif.id_ex_valid    = dut.id_ex_q.valid;
    assign microarch_vif.load_use_stall = dut.load_use_stall;
    assign microarch_vif.control_flush  = dut.control_flush;
    assign microarch_vif.branch_valid_ex = dut.id_ex_q.valid && dut.id_ex_q.branch;
    assign microarch_vif.branch_taken_ex = dut.branch_taken_ex;
    assign microarch_vif.take_branch_ex  = dut.take_branch_ex;
    assign microarch_vif.take_jump_ex   = dut.take_jump_ex;
    assign microarch_vif.forward_a_ex   = dut.forward_a_ex;
    assign microarch_vif.forward_b_ex   = dut.forward_b_ex;

    initial begin
        uvm_config_db#(virtual imem_if)::set(
            null, "uvm_test_top.env.imem.*", "vif", imem_vif
        );

        uvm_config_db#(virtual dmem_if)::set(
            null, "uvm_test_top.env.dmem.*", "vif", dmem_vif
        );

        uvm_config_db#(virtual retire_if)::set(
            null, "uvm_test_top.env.retire_mon", "vif", retire_vif
        );

        uvm_config_db#(virtual microarch_if)::set(
            null, "uvm_test_top.env.microarch_coverage", "vif", microarch_vif
        );

        run_test();
    end

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
    end

endmodule
