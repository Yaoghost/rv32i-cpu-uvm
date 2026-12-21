interface ooo_microarch_if(input logic clk);
    import riscv_pkg::*;

    logic rst_n;

    logic dispatch0;
    logic dispatch1;

    logic alu_issue0;
    logic alu_issue1;
    logic mem_issue;

    logic commit0;
    logic commit1;

    logic branch_resolve;
    logic branch_mispredict;
    logic branch_recover;

    logic [$clog2(ROB_ENTRIES+1)-1:0] rob_occupancy;
    logic [$clog2(ISSUE_ENTRIES+1)-1:0] iq_occupancy;
    logic [$clog2(LSQ_ENTRIES+1)-1:0] lsq_occupancy;
    logic [$clog2(PHYS_REG_COUNT+1)-1:0] free_count;
endinterface
