`timescale 1ns/1ps

module uvm_ooo_tb;

    import uvm_pkg::*;
    import riscv_pkg::*;
    import rv32i_uvm_pkg::*;

    logic clk = 1'b0;
    logic rst_n = 1'b0;

    word_t instruction0;
    word_t instruction1;
    word_t imem_addr0;
    word_t imem_addr1;

    word_t dmem_rdata;
    word_t dmem_addr;
    word_t dmem_wdata;
    logic [3:0] dmem_wstrb;
    logic dmem_we;
    logic dmem_re;

    logic retire_valid0;
    word_t retire_pc0;
    word_t retire_instruction0;
    logic retire_rd_we0;
    reg_addr_t retire_rd0;
    word_t retire_rd_data0;
    logic retire_mem_we0;
    word_t retire_mem_addr0;
    word_t retire_mem_wdata0;
    logic [3:0] retire_mem_wstrb0;

    logic retire_valid1;
    word_t retire_pc1;
    word_t retire_instruction1;
    logic retire_rd_we1;
    reg_addr_t retire_rd1;
    word_t retire_rd_data1;
    logic retire_mem_we1;
    word_t retire_mem_addr1;
    word_t retire_mem_wdata1;
    logic [3:0] retire_mem_wstrb1;

    logic trap_valid;
    word_t trap_pc;
    logic [3:0] trap_cause;

    ooo_imem_if      imem_vif(clk);
    dmem_if          dmem_vif(clk);
    ooo_retire_if    retire_vif(clk);
    ooo_microarch_if microarch_vif(clk);

    cpu_ooo dut (
        .clk                  (clk),
        .rst_n                (rst_n),
        .instruction0         (instruction0),
        .instruction1         (instruction1),
        .imem_addr0           (imem_addr0),
        .imem_addr1           (imem_addr1),
        .dmem_rdata           (dmem_rdata),
        .dmem_addr            (dmem_addr),
        .dmem_wdata           (dmem_wdata),
        .dmem_wstrb           (dmem_wstrb),
        .dmem_we              (dmem_we),
        .dmem_re              (dmem_re),

        .retire_valid0        (retire_valid0),
        .retire_pc0           (retire_pc0),
        .retire_instruction0  (retire_instruction0),
        .retire_rd_we0        (retire_rd_we0),
        .retire_rd0           (retire_rd0),
        .retire_rd_data0      (retire_rd_data0),
        .retire_mem_we0       (retire_mem_we0),
        .retire_mem_addr0     (retire_mem_addr0),
        .retire_mem_wdata0    (retire_mem_wdata0),
        .retire_mem_wstrb0    (retire_mem_wstrb0),

        .retire_valid1        (retire_valid1),
        .retire_pc1           (retire_pc1),
        .retire_instruction1  (retire_instruction1),
        .retire_rd_we1        (retire_rd_we1),
        .retire_rd1           (retire_rd1),
        .retire_rd_data1      (retire_rd_data1),
        .retire_mem_we1       (retire_mem_we1),
        .retire_mem_addr1     (retire_mem_addr1),
        .retire_mem_wdata1    (retire_mem_wdata1),
        .retire_mem_wstrb1    (retire_mem_wstrb1),

        .trap_valid           (trap_valid),
        .trap_pc              (trap_pc),
        .trap_cause           (trap_cause)
    );

    always #5 clk = ~clk;

    assign imem_vif.rst_n        = rst_n;
    assign imem_vif.addr0        = imem_addr0;
    assign imem_vif.addr1        = imem_addr1;
    assign instruction0          = imem_vif.instruction0;
    assign instruction1          = imem_vif.instruction1;

    assign dmem_vif.rst_n = rst_n;
    assign dmem_vif.addr  = dmem_addr;
    assign dmem_vif.wdata = dmem_wdata;
    assign dmem_vif.wstrb = dmem_wstrb;
    assign dmem_vif.we    = dmem_we;
    assign dmem_vif.re    = dmem_re;
    assign dmem_rdata     = dmem_vif.rdata;

    assign retire_vif.rst_n        = rst_n;

    assign retire_vif.valid0       = retire_valid0;
    assign retire_vif.pc0          = retire_pc0;
    assign retire_vif.instruction0 = retire_instruction0;
    assign retire_vif.rd_we0       = retire_rd_we0;
    assign retire_vif.rd0          = retire_rd0;
    assign retire_vif.rd_data0     = retire_rd_data0;
    assign retire_vif.mem_we0      = retire_mem_we0;
    assign retire_vif.mem_addr0    = retire_mem_addr0;
    assign retire_vif.mem_wdata0   = retire_mem_wdata0;
    assign retire_vif.mem_wstrb0   = retire_mem_wstrb0;

    assign retire_vif.valid1       = retire_valid1;
    assign retire_vif.pc1          = retire_pc1;
    assign retire_vif.instruction1 = retire_instruction1;
    assign retire_vif.rd_we1       = retire_rd_we1;
    assign retire_vif.rd1          = retire_rd1;
    assign retire_vif.rd_data1     = retire_rd_data1;
    assign retire_vif.mem_we1      = retire_mem_we1;
    assign retire_vif.mem_addr1    = retire_mem_addr1;
    assign retire_vif.mem_wdata1   = retire_mem_wdata1;
    assign retire_vif.mem_wstrb1   = retire_mem_wstrb1;

    assign microarch_vif.rst_n             = rst_n;
    assign microarch_vif.dispatch0         = dut.dispatch0;
    assign microarch_vif.dispatch1         = dut.dispatch1;
    assign microarch_vif.alu_issue0        = dut.iq_issue_accept0;
    assign microarch_vif.alu_issue1        = dut.iq_issue_accept1;
    assign microarch_vif.mem_issue         = dut.lsq_issue_accept;
    assign microarch_vif.commit0           = dut.commit_valid0;
    assign microarch_vif.commit1           = dut.commit_valid1;
    assign microarch_vif.branch_resolve    = dut.selected_branch_valid;
    assign microarch_vif.branch_mispredict = dut.selected_branch_mispredict;
    assign microarch_vif.branch_recover    = dut.branch_recover_valid;
    assign microarch_vif.rob_occupancy     = dut.rob_occupancy;
    assign microarch_vif.iq_occupancy      = dut.iq_occupancy;
    assign microarch_vif.lsq_occupancy     = dut.lsq_occupancy;
    assign microarch_vif.free_count        = dut.free_count;

    initial begin
        uvm_config_db#(virtual ooo_imem_if)::set(
            null, "uvm_test_top.env.imem.*", "vif", imem_vif
        );

        uvm_config_db#(virtual dmem_if)::set(
            null, "uvm_test_top.env.dmem.*", "vif", dmem_vif
        );

        uvm_config_db#(virtual ooo_retire_if)::set(
            null, "uvm_test_top.env.retire_mon", "vif", retire_vif
        );

        uvm_config_db#(virtual ooo_microarch_if)::set(
            null, "uvm_test_top.env.ooo_coverage", "vif", microarch_vif
        );

        run_test();
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
    end

endmodule
