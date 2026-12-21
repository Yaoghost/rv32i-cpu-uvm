module ooo_assertions
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input logic dispatch0,
    input logic dispatch1,

    input logic commit_valid0,
    input logic commit_valid1,
    input ooo_uop_t commit_uop0,
    input ooo_uop_t commit_uop1,

    input logic [$clog2(ROB_ENTRIES+1)-1:0] rob_occupancy,
    input logic [$clog2(PHYS_REG_COUNT+1)-1:0] free_count,

    input logic dmem_we,
    input logic dmem_re,

    input logic retire_rd_we0,
    input reg_addr_t retire_rd0,
    input logic retire_rd_we1,
    input reg_addr_t retire_rd1,

    input logic checkpoint_recover_req,
    input logic checkpoint_recover_hit,
    input logic branch_recover_valid,

    input cdb_result_t cdb0,
    input cdb_result_t cdb1,

    input logic store_commit_valid,

    input logic trap_valid,
    input logic redirect_valid,
    input word_t redirect_pc
);

    property p_lane1_dispatch_requires_lane0;
        @(posedge clk) disable iff (!rst_n)
            dispatch1 |-> dispatch0;
    endproperty

    a_lane1_dispatch_requires_lane0:
        assert property (p_lane1_dispatch_requires_lane0)
        else $error("OOO ASSERT: lane1 dispatched without lane0");

    property p_lane1_commit_requires_lane0;
        @(posedge clk) disable iff (!rst_n)
            commit_valid1 |-> commit_valid0;
    endproperty

    a_lane1_commit_requires_lane0:
        assert property (p_lane1_commit_requires_lane0)
        else $error("OOO ASSERT: lane1 committed without lane0");

    property p_dual_commit_is_consecutive;
        @(posedge clk) disable iff (!rst_n)
            commit_valid1 |->
                (commit_uop1.rob_idx == rob_idx_t'(commit_uop0.rob_idx + 1'b1));
    endproperty

    a_dual_commit_is_consecutive:
        assert property (p_dual_commit_is_consecutive)
        else $error("OOO ASSERT: dual retirement was not consecutive in ROB order");

    property p_single_store_commit_bandwidth;
        @(posedge clk) disable iff (!rst_n)
            !(commit_valid0 && commit_uop0.mem_write &&
              commit_valid1 && commit_uop1.mem_write);
    endproperty

    a_single_store_commit_bandwidth:
        assert property (p_single_store_commit_bandwidth)
        else $error("OOO ASSERT: two stores retired with one store port");

    property p_retire_never_writes_x0_lane0;
        @(posedge clk) disable iff (!rst_n)
            retire_rd_we0 |-> (retire_rd0 != 5'd0);
    endproperty

    property p_retire_never_writes_x0_lane1;
        @(posedge clk) disable iff (!rst_n)
            retire_rd_we1 |-> (retire_rd1 != 5'd0);
    endproperty

    a_retire_never_writes_x0_lane0:
        assert property (p_retire_never_writes_x0_lane0);

    a_retire_never_writes_x0_lane1:
        assert property (p_retire_never_writes_x0_lane1);

    property p_recovery_has_checkpoint;
        @(posedge clk) disable iff (!rst_n)
            checkpoint_recover_req |-> checkpoint_recover_hit;
    endproperty

    a_recovery_has_checkpoint:
        assert property (p_recovery_has_checkpoint)
        else $error("OOO ASSERT: branch recovery requested without checkpoint");

    property p_branch_recover_implies_request;
        @(posedge clk) disable iff (!rst_n)
            branch_recover_valid |-> checkpoint_recover_req;
    endproperty

    a_branch_recover_implies_request:
        assert property (p_branch_recover_implies_request);

    property p_no_simultaneous_memory_read_write;
        @(posedge clk) disable iff (!rst_n)
            !(dmem_we && dmem_re);
    endproperty

    a_no_simultaneous_memory_read_write:
        assert property (p_no_simultaneous_memory_read_write)
        else $error("OOO ASSERT: single memory port read and wrote simultaneously");

    property p_cdb_destinations_unique;
        @(posedge clk) disable iff (!rst_n)
            (cdb0.valid && cdb1.valid &&
             (cdb0.prd != '0) && (cdb1.prd != '0))
            |-> (cdb0.prd != cdb1.prd);
    endproperty

    a_cdb_destinations_unique:
        assert property (p_cdb_destinations_unique)
        else $error("OOO ASSERT: two CDB results targeted same physical register");

    property p_rob_capacity;
        @(posedge clk) disable iff (!rst_n)
            rob_occupancy <= ROB_ENTRIES;
    endproperty

    a_rob_capacity:
        assert property (p_rob_capacity);

    property p_free_list_capacity;
        @(posedge clk) disable iff (!rst_n)
            free_count <= (PHYS_REG_COUNT - REG_COUNT);
    endproperty

    a_free_list_capacity:
        assert property (p_free_list_capacity);

    property p_store_retirement_has_side_effect;
        @(posedge clk) disable iff (!rst_n)
            ((commit_valid0 && commit_uop0.mem_write) ||
             (commit_valid1 && commit_uop1.mem_write))
            |-> store_commit_valid;
    endproperty

    a_store_retirement_has_side_effect:
        assert property (p_store_retirement_has_side_effect)
        else $error("OOO ASSERT: retiring store missing LSQ commit side effect");

    property p_trap_redirects_to_vector;
        @(posedge clk) disable iff (!rst_n)
            trap_valid |-> (redirect_valid && (redirect_pc == 32'h0000_0100));
    endproperty

    a_trap_redirects_to_vector:
        assert property (p_trap_redirects_to_vector)
        else $error("OOO ASSERT: precise trap did not redirect to trap vector");

endmodule

bind cpu_ooo ooo_assertions u_ooo_assertions (
    .clk                    (clk),
    .rst_n                  (rst_n),
    .dispatch0              (dispatch0),
    .dispatch1              (dispatch1),
    .commit_valid0          (commit_valid0),
    .commit_valid1          (commit_valid1),
    .commit_uop0            (commit_uop0),
    .commit_uop1            (commit_uop1),
    .rob_occupancy          (rob_occupancy),
    .free_count             (free_count),
    .dmem_we                (dmem_we),
    .dmem_re                (dmem_re),
    .retire_rd_we0          (retire_rd_we0),
    .retire_rd0             (retire_rd0),
    .retire_rd_we1          (retire_rd_we1),
    .retire_rd1             (retire_rd1),
    .checkpoint_recover_req (checkpoint_recover_req),
    .checkpoint_recover_hit (checkpoint_recover_hit),
    .branch_recover_valid   (branch_recover_valid),
    .cdb0                   (cdb0),
    .cdb1                   (cdb1),
    .store_commit_valid     (store_commit_valid),
    .trap_valid             (trap_valid),
    .redirect_valid         (redirect_valid),
    .redirect_pc            (redirect_pc)
);
