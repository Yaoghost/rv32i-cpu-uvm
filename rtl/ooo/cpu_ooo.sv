module cpu_ooo
    import riscv_pkg::*;
(
    input  logic  clk,
    input  logic  rst_n,

    input  word_t instruction0,
    input  word_t instruction1,
    output word_t imem_addr0,
    output word_t imem_addr1,

    input  word_t dmem_rdata,
    output word_t dmem_addr,
    output word_t dmem_wdata,
    output logic [3:0] dmem_wstrb,
    output logic dmem_we,
    output logic dmem_re,

    output logic  retire_valid0,
    output word_t retire_pc0,
    output word_t retire_instruction0,
    output logic  retire_rd_we0,
    output reg_addr_t retire_rd0,
    output word_t retire_rd_data0,
    output logic  retire_mem_we0,
    output word_t retire_mem_addr0,
    output word_t retire_mem_wdata0,
    output logic [3:0] retire_mem_wstrb0,

    output logic  retire_valid1,
    output word_t retire_pc1,
    output word_t retire_instruction1,
    output logic  retire_rd_we1,
    output reg_addr_t retire_rd1,
    output word_t retire_rd_data1,
    output logic  retire_mem_we1,
    output word_t retire_mem_addr1,
    output word_t retire_mem_wdata1,
    output logic [3:0] retire_mem_wstrb1,

    output logic  trap_valid,
    output word_t trap_pc,
    output logic [3:0] trap_cause
);

    localparam word_t TRAP_VECTOR = 32'h0000_0100;

    // ------------------------------------------------------------------
    // Frontend / decode
    // ------------------------------------------------------------------
    logic frontend_stall;
    logic redirect_valid;
    word_t redirect_pc;

    logic fetch_valid0, fetch_valid1;
    logic pred_taken0, pred_taken1;
    word_t pred_target0, pred_target1;

    logic predictor_update_valid;
    word_t predictor_update_pc;
    logic predictor_update_taken;
    word_t predictor_update_target;

    ooo_uop_t raw_uop0, raw_uop1;
    logic lane_valid0, lane_valid1;

    superscalar_frontend u_frontend (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .stall                   (frontend_stall),
        .redirect_valid          (redirect_valid),
        .redirect_pc             (redirect_pc),
        .fetch_pc0               (imem_addr0),
        .fetch_pc1               (imem_addr1),
        .fetch_valid0            (fetch_valid0),
        .fetch_valid1            (fetch_valid1),
        .predicted_taken0        (pred_taken0),
        .predicted_taken1        (pred_taken1),
        .predicted_target0       (pred_target0),
        .predicted_target1       (pred_target1),
        .predictor_update_valid  (predictor_update_valid),
        .predictor_update_pc     (predictor_update_pc),
        .predictor_update_taken  (predictor_update_taken),
        .predictor_update_target (predictor_update_target)
    );

    ooo_decode_lane u_decode0 (
        .valid            (fetch_valid0),
        .pc               (imem_addr0),
        .instruction      (instruction0),
        .predicted_taken  (pred_taken0),
        .predicted_target (pred_target0),
        .uop              (raw_uop0)
    );

    ooo_decode_lane u_decode1 (
        .valid            (fetch_valid1),
        .pc               (imem_addr1),
        .instruction      (instruction1),
        .predicted_taken  (pred_taken1),
        .predicted_target (pred_target1),
        .uop              (raw_uop1)
    );

    // Lane 1 is valid whenever the frontend did not predict lane 0 taken.
    // If lane 0 later mispredicts, lane 1 is younger and is removed by ROB,
    // IQ/LSQ, RAT, and checkpoint recovery.
    always_comb begin
        lane_valid0 = fetch_valid0;
        lane_valid1 = fetch_valid1;
    end

    // ------------------------------------------------------------------
    // Rename / free list
    // ------------------------------------------------------------------
    phys_reg_t alloc_prd0, alloc_prd1;
    logic alloc_gnt0, alloc_gnt1;
    logic alloc_req0, alloc_req1;
    logic alloc_accept;
    logic [PHYS_REG_COUNT-1:0] free_mask_state;
    logic [$clog2(PHYS_REG_COUNT+1)-1:0] free_count;

    phys_reg_t prs1_0, prs2_0, old_prd0;
    phys_reg_t prs1_1, prs2_1, old_prd1;
    phys_reg_t speculative_map [0:REG_COUNT-1];
    phys_reg_t committed_map   [0:REG_COUNT-1];

    phys_reg_t recover_map_sel [0:REG_COUNT-1];
    logic [PHYS_REG_COUNT-1:0] recover_free_mask_sel;

    logic dispatch0, dispatch1;
    logic rename_write0, rename_write1;

    ooo_uop_t renamed_uop0, renamed_uop1;

    // Declared here because rename/free-list logic consumes retirement and
    // recovery state before the ROB/recovery instances appear textually.
    logic commit_valid0, commit_valid1;
    ooo_uop_t commit_uop0, commit_uop1;
    logic redirect_recover;
    cdb_result_t cdb0, cdb1;

    logic prf_ready [0:PHYS_REG_COUNT-1];
    word_t prf_data [0:PHYS_REG_COUNT-1];

    assign alloc_req0 = lane_valid0 && raw_uop0.reg_write &&
                        (raw_uop0.rd != 5'd0);
    assign alloc_req1 = lane_valid1 && raw_uop1.reg_write &&
                        (raw_uop1.rd != 5'd0);

    free_list u_free_list (
        .clk               (clk),
        .rst_n             (rst_n),
        .alloc_req0        (alloc_req0),
        .alloc_req1        (alloc_req1),
        .alloc_accept      (alloc_accept),
        .alloc_gnt0        (alloc_gnt0),
        .alloc_gnt1        (alloc_gnt1),
        .alloc_prd0        (alloc_prd0),
        .alloc_prd1        (alloc_prd1),
        .free_valid0       (retire_valid0 && retire_rd_we0),
        .free_prd0         (commit_uop0.old_prd),
        .free_valid1       (retire_valid1 && retire_rd_we1),
        .free_prd1         (commit_uop1.old_prd),
        .recover           (redirect_recover),
        .recover_free_mask (recover_free_mask_sel),
        .free_count        (free_count),
        .free_mask_state   (free_mask_state)
    );

    rename_table u_rename_table (
        .clk           (clk),
        .rst_n         (rst_n),

        .rs1_0         (raw_uop0.rs1),
        .rs2_0         (raw_uop0.rs2),
        .rd_0          (raw_uop0.rd),
        .rename_valid0 (dispatch0),
        .rename_write0 (rename_write0),
        .new_prd0      (alloc_prd0),
        .prs1_0        (prs1_0),
        .prs2_0        (prs2_0),
        .old_prd0      (old_prd0),

        .rs1_1         (raw_uop1.rs1),
        .rs2_1         (raw_uop1.rs2),
        .rd_1          (raw_uop1.rd),
        .rename_valid1 (dispatch1),
        .rename_write1 (rename_write1),
        .new_prd1      (alloc_prd1),
        .prs1_1        (prs1_1),
        .prs2_1        (prs2_1),
        .old_prd1      (old_prd1),

        .commit_valid0 (retire_valid0 && retire_rd_we0),
        .commit_rd0    (commit_uop0.rd),
        .commit_prd0   (commit_uop0.prd),
        .commit_valid1 (retire_valid1 && retire_rd_we1),
        .commit_rd1    (commit_uop1.rd),
        .commit_prd1   (commit_uop1.prd),

        .recover       (redirect_recover),
        .recover_map   (recover_map_sel),

        .current_map   (speculative_map),
        .committed_map (committed_map)
    );

    function automatic logic uses_rs1(input opcode_t opcode);
        case (opcode)
            OPCODE_OP,
            OPCODE_OP_IMM,
            OPCODE_LOAD,
            OPCODE_STORE,
            OPCODE_BRANCH,
            OPCODE_JALR: return 1'b1;
            default:     return 1'b0;
        endcase
    endfunction

    function automatic logic uses_rs2(input opcode_t opcode);
        case (opcode)
            OPCODE_OP,
            OPCODE_STORE,
            OPCODE_BRANCH: return 1'b1;
            default:       return 1'b0;
        endcase
    endfunction

    function automatic logic phys_ready_now(input phys_reg_t tag);
        return (tag == '0) ||
               prf_ready[tag] ||
               (cdb0.valid && (cdb0.prd == tag)) ||
               (cdb1.valid && (cdb1.prd == tag));
    endfunction

    // ------------------------------------------------------------------
    // ROB / dispatch resource check
    // ------------------------------------------------------------------
    logic rob_alloc_ready;
    rob_idx_t rob_alloc_idx0, rob_alloc_idx1;
    rob_idx_t rob_head, rob_tail;
    logic [$clog2(ROB_ENTRIES+1)-1:0] rob_occupancy;

    logic iq_dispatch_ready;
    logic lsq_dispatch_ready;

    logic resources_ready;
    logic destination_ready;

    assign destination_ready =
        (!alloc_req0 || alloc_gnt0) &&
        (!alloc_req1 || alloc_gnt1);

    assign resources_ready =
        rob_alloc_ready &&
        iq_dispatch_ready &&
        lsq_dispatch_ready &&
        destination_ready &&
        !redirect_recover;

    assign dispatch0 = lane_valid0 && resources_ready;
    assign dispatch1 = lane_valid1 && resources_ready;
    assign alloc_accept = dispatch0;

    assign rename_write0 = dispatch0 && raw_uop0.reg_write &&
                           (raw_uop0.rd != 5'd0);
    assign rename_write1 = dispatch1 && raw_uop1.reg_write &&
                           (raw_uop1.rd != 5'd0);

    assign frontend_stall = lane_valid0 && !resources_ready;

    always_comb begin
        renamed_uop0 = raw_uop0;
        renamed_uop1 = raw_uop1;

        renamed_uop0.valid   = dispatch0;
        renamed_uop0.prs1    = prs1_0;
        renamed_uop0.prs2    = prs2_0;
        renamed_uop0.prd     = rename_write0 ? alloc_prd0 : '0;
        renamed_uop0.old_prd = rename_write0 ? old_prd0 : '0;
        renamed_uop0.rob_idx = rob_alloc_idx0;

        renamed_uop0.src1_ready =
            !uses_rs1(raw_uop0.opcode) || phys_ready_now(prs1_0);
        renamed_uop0.src2_ready =
            !uses_rs2(raw_uop0.opcode) || phys_ready_now(prs2_0);

        renamed_uop1.valid   = dispatch1;
        renamed_uop1.prs1    = prs1_1;
        renamed_uop1.prs2    = prs2_1;
        renamed_uop1.prd     = rename_write1 ? alloc_prd1 : '0;
        renamed_uop1.old_prd = rename_write1 ? old_prd1 : '0;
        renamed_uop1.rob_idx = rob_alloc_idx1;

        renamed_uop1.src1_ready =
            !uses_rs1(raw_uop1.opcode) ||
            (phys_ready_now(prs1_1) &&
             !(rename_write0 && (prs1_1 == alloc_prd0)));

        renamed_uop1.src2_ready =
            !uses_rs2(raw_uop1.opcode) ||
            (phys_ready_now(prs2_1) &&
             !(rename_write0 && (prs2_1 == alloc_prd0)));
    end

    // ------------------------------------------------------------------
    // ROB
    // ------------------------------------------------------------------
    logic rob_head_exception;
    ooo_uop_t rob_exception_uop;
    logic [3:0] rob_exception_cause;

    logic branch_recover_valid;
    rob_idx_t branch_recover_rob_idx;
    logic full_flush;

    reorder_buffer u_rob (
        .clk                  (clk),
        .rst_n                (rst_n),
        .dispatch_valid0      (dispatch0),
        .dispatch_uop0        (renamed_uop0),
        .dispatch_valid1      (dispatch1),
        .dispatch_uop1        (renamed_uop1),
        .alloc_ready          (rob_alloc_ready),
        .alloc_rob_idx0       (rob_alloc_idx0),
        .alloc_rob_idx1       (rob_alloc_idx1),
        .wb0                  (cdb0),
        .wb1                  (cdb1),
        .recover_valid        (branch_recover_valid),
        .recover_rob_idx      (branch_recover_rob_idx),
        .flush_all            (full_flush),
        .commit_valid0        (commit_valid0),
        .commit_uop0          (commit_uop0),
        .commit_valid1        (commit_valid1),
        .commit_uop1          (commit_uop1),
        .head_exception_valid (rob_head_exception),
        .head_exception_uop   (rob_exception_uop),
        .head_exception_cause (rob_exception_cause),
        .occupancy            (rob_occupancy),
        .head_idx             (rob_head),
        .tail_idx             (rob_tail)
    );

    // ------------------------------------------------------------------
    // Dispatch compaction into IQ / LSQ
    // ------------------------------------------------------------------
    logic iq_dispatch_valid0, iq_dispatch_valid1;
    ooo_uop_t iq_dispatch_uop0, iq_dispatch_uop1;
    logic lsq_dispatch_valid0, lsq_dispatch_valid1;
    ooo_uop_t lsq_dispatch_uop0, lsq_dispatch_uop1;

    always_comb begin
        iq_dispatch_valid0  = 1'b0;
        iq_dispatch_valid1  = 1'b0;
        iq_dispatch_uop0    = '0;
        iq_dispatch_uop1    = '0;
        lsq_dispatch_valid0 = 1'b0;
        lsq_dispatch_valid1 = 1'b0;
        lsq_dispatch_uop0   = '0;
        lsq_dispatch_uop1   = '0;

        if (dispatch0) begin
            if (renamed_uop0.mem_read || renamed_uop0.mem_write) begin
                lsq_dispatch_valid0 = 1'b1;
                lsq_dispatch_uop0   = renamed_uop0;
            end else begin
                iq_dispatch_valid0 = 1'b1;
                iq_dispatch_uop0   = renamed_uop0;
            end
        end

        if (dispatch1) begin
            if (renamed_uop1.mem_read || renamed_uop1.mem_write) begin
                if (!lsq_dispatch_valid0) begin
                    lsq_dispatch_valid0 = 1'b1;
                    lsq_dispatch_uop0   = renamed_uop1;
                end else begin
                    lsq_dispatch_valid1 = 1'b1;
                    lsq_dispatch_uop1   = renamed_uop1;
                end
            end else begin
                if (!iq_dispatch_valid0) begin
                    iq_dispatch_valid0 = 1'b1;
                    iq_dispatch_uop0   = renamed_uop1;
                end else begin
                    iq_dispatch_valid1 = 1'b1;
                    iq_dispatch_uop1   = renamed_uop1;
                end
            end
        end
    end

    // ------------------------------------------------------------------
    // Branch checkpoints
    // ------------------------------------------------------------------
    phys_reg_t checkpoint_map_lane0 [0:REG_COUNT-1];
    phys_reg_t checkpoint_map_lane1 [0:REG_COUNT-1];
    logic [PHYS_REG_COUNT-1:0] checkpoint_free_lane0;
    logic [PHYS_REG_COUNT-1:0] checkpoint_free_lane1;
    logic checkpoint_valid0, checkpoint_valid1;
    rob_idx_t checkpoint_rob_idx0, checkpoint_rob_idx1;

    logic checkpoint_release_valid;
    rob_idx_t checkpoint_release_idx;

    logic checkpoint_recover_req;
    logic checkpoint_recover_hit;
    phys_reg_t checkpoint_recover_map [0:REG_COUNT-1];
    logic [PHYS_REG_COUNT-1:0] checkpoint_recover_free_mask;

    always_comb begin
        // Base state includes any same-cycle older commits.
        checkpoint_free_lane0 = free_mask_state;

        if (commit_valid0 && commit_uop0.reg_write &&
            (commit_uop0.old_prd >= REG_COUNT))
            checkpoint_free_lane0[commit_uop0.old_prd] = 1'b1;

        if (commit_valid1 && commit_uop1.reg_write &&
            (commit_uop1.old_prd >= REG_COUNT))
            checkpoint_free_lane0[commit_uop1.old_prd] = 1'b1;

        for (int r = 0; r < REG_COUNT; r++)
            checkpoint_map_lane0[r] = speculative_map[r];

        // Lane-0 checkpoint represents state immediately after lane 0.
        if (rename_write0) begin
            checkpoint_map_lane0[raw_uop0.rd] = alloc_prd0;
            checkpoint_free_lane0[alloc_prd0] = 1'b0;
        end
        checkpoint_map_lane0[0] = '0;

        // Lane-1 checkpoint represents state after both lanes.
        for (int r = 0; r < REG_COUNT; r++)
            checkpoint_map_lane1[r] = checkpoint_map_lane0[r];

        checkpoint_free_lane1 = checkpoint_free_lane0;

        if (rename_write1) begin
            checkpoint_map_lane1[raw_uop1.rd] = alloc_prd1;
            checkpoint_free_lane1[alloc_prd1] = 1'b0;
        end
        checkpoint_map_lane1[0] = '0;

        checkpoint_valid0   = dispatch0 &&
                              (renamed_uop0.branch || renamed_uop0.jump);
        checkpoint_rob_idx0 = renamed_uop0.rob_idx;

        checkpoint_valid1   = dispatch1 &&
                              (renamed_uop1.branch || renamed_uop1.jump);
        checkpoint_rob_idx1 = renamed_uop1.rob_idx;
    end

    rename_checkpoint_buffer u_checkpoints (
        .clk                  (clk),
        .rst_n                (rst_n),
        .checkpoint_valid0     (checkpoint_valid0),
        .checkpoint_rob_idx0   (checkpoint_rob_idx0),
        .checkpoint_map0       (checkpoint_map_lane0),
        .checkpoint_free_mask0 (checkpoint_free_lane0),
        .checkpoint_valid1     (checkpoint_valid1),
        .checkpoint_rob_idx1   (checkpoint_rob_idx1),
        .checkpoint_map1       (checkpoint_map_lane1),
        .checkpoint_free_mask1 (checkpoint_free_lane1),
        .release_valid        (checkpoint_release_valid),
        .release_rob_idx      (checkpoint_release_idx),
        .recover_valid        (checkpoint_recover_req),
        .recover_rob_idx      (branch_recover_rob_idx),
        .flush_all            (full_flush),
        .rob_head             (rob_head),
        .recover_hit          (checkpoint_recover_hit),
        .recover_map          (checkpoint_recover_map),
        .recover_free_mask    (checkpoint_recover_free_mask)
    );

    // ------------------------------------------------------------------
    // Issue queue
    // ------------------------------------------------------------------
    logic iq_issue_valid0, iq_issue_valid1;
    ooo_uop_t iq_issue_uop0, iq_issue_uop1;
    logic iq_issue_accept0, iq_issue_accept1;
    logic [$clog2(ISSUE_ENTRIES+1)-1:0] iq_occupancy;

    issue_queue u_issue_queue (
        .clk             (clk),
        .rst_n           (rst_n),
        .dispatch_valid0 (iq_dispatch_valid0),
        .dispatch_uop0   (iq_dispatch_uop0),
        .dispatch_valid1 (iq_dispatch_valid1),
        .dispatch_uop1   (iq_dispatch_uop1),
        .dispatch_ready  (iq_dispatch_ready),
        .wakeup0         (cdb0),
        .wakeup1         (cdb1),
        .rob_head        (rob_head),
        .issue_valid0    (iq_issue_valid0),
        .issue_uop0      (iq_issue_uop0),
        .issue_accept0   (iq_issue_accept0),
        .issue_valid1    (iq_issue_valid1),
        .issue_uop1      (iq_issue_uop1),
        .issue_accept1   (iq_issue_accept1),
        .recover_valid   (branch_recover_valid),
        .recover_rob_idx (branch_recover_rob_idx),
        .flush_all       (full_flush),
        .occupancy       (iq_occupancy)
    );

    // ------------------------------------------------------------------
    // LSQ and store commit
    // ------------------------------------------------------------------
    logic lsq_issue_valid;
    ooo_uop_t lsq_issue_uop;
    logic lsq_issue_accept;
    logic [$clog2(LSQ_ENTRIES+1)-1:0] lsq_occupancy;

    logic mem_complete_valid;
    logic mem_complete_pop;
    word_t mem_complete_addr;
    word_t mem_complete_wdata;
    logic [3:0] mem_complete_wstrb;

    logic commit_store_valid;
    rob_idx_t commit_store_rob_idx;

    logic store_commit_valid;
    word_t store_commit_addr;
    word_t store_commit_wdata;
    logic [3:0] store_commit_wstrb;

    always_comb begin
        commit_store_valid   = 1'b0;
        commit_store_rob_idx = '0;

        if (commit_valid0 && commit_uop0.mem_write) begin
            commit_store_valid   = 1'b1;
            commit_store_rob_idx = commit_uop0.rob_idx;
        end else if (commit_valid1 && commit_uop1.mem_write) begin
            commit_store_valid   = 1'b1;
            commit_store_rob_idx = commit_uop1.rob_idx;
        end
    end

    load_store_queue u_lsq (
        .clk                  (clk),
        .rst_n                (rst_n),
        .dispatch_valid0      (lsq_dispatch_valid0),
        .dispatch_uop0        (lsq_dispatch_uop0),
        .dispatch_valid1      (lsq_dispatch_valid1),
        .dispatch_uop1        (lsq_dispatch_uop1),
        .dispatch_ready       (lsq_dispatch_ready),
        .wakeup0              (cdb0),
        .wakeup1              (cdb1),
        .issue_valid          (lsq_issue_valid),
        .issue_uop            (lsq_issue_uop),
        .issue_accept         (lsq_issue_accept),
        .mem_complete_valid   (mem_complete_valid),
        .mem_complete_pop     (mem_complete_pop),
        .mem_complete_addr    (mem_complete_addr),
        .mem_complete_wdata   (mem_complete_wdata),
        .mem_complete_wstrb   (mem_complete_wstrb),
        .commit_store_valid   (commit_store_valid),
        .commit_store_rob_idx (commit_store_rob_idx),
        .store_commit_valid   (store_commit_valid),
        .store_commit_addr    (store_commit_addr),
        .store_commit_wdata   (store_commit_wdata),
        .store_commit_wstrb   (store_commit_wstrb),
        .recover_valid        (branch_recover_valid),
        .recover_rob_idx      (branch_recover_rob_idx),
        .flush_all            (full_flush),
        .rob_head             (rob_head),
        .occupancy            (lsq_occupancy)
    );

    // ------------------------------------------------------------------
    // PRF
    // ------------------------------------------------------------------
    word_t unused_rdata0, unused_rdata1, unused_rdata2, unused_rdata3;
    logic unused_ready0, unused_ready1, unused_ready2, unused_ready3;

    physical_register_file u_prf (
        .clk          (clk),
        .rst_n        (rst_n),
        .raddr0       (iq_issue_uop0.prs1),
        .raddr1       (iq_issue_uop0.prs2),
        .raddr2       (iq_issue_uop1.prs1),
        .raddr3       (iq_issue_uop1.prs2),
        .rdata0       (unused_rdata0),
        .rdata1       (unused_rdata1),
        .rdata2       (unused_rdata2),
        .rdata3       (unused_rdata3),
        .rready0      (unused_ready0),
        .rready1      (unused_ready1),
        .rready2      (unused_ready2),
        .rready3      (unused_ready3),
        .alloc_valid0 (rename_write0),
        .alloc_prd0   (alloc_prd0),
        .alloc_valid1 (rename_write1),
        .alloc_prd1   (alloc_prd1),
        .wb_valid0    (cdb0.valid),
        .wb_prd0      (cdb0.prd),
        .wb_data0     (cdb0.value),
        .wb_valid1    (cdb1.valid),
        .wb_prd1      (cdb1.prd),
        .wb_data1     (cdb1.value),
        .ready_state  (prf_ready),
        .data_state   (prf_data)
    );

    // ------------------------------------------------------------------
    // ALU/control execution
    // ------------------------------------------------------------------
    cdb_result_t alu_result0, alu_result1;

    logic branch_resolve_valid0, branch_resolve_valid1;
    rob_idx_t branch_rob_idx0, branch_rob_idx1;
    logic branch_taken0, branch_taken1;
    word_t branch_target0, branch_target1;
    logic branch_mispredict0, branch_mispredict1;
    word_t recovery_pc0, recovery_pc1;

    ooo_alu_execution_unit u_exec0 (
        .valid                (iq_issue_accept0),
        .uop                  (iq_issue_uop0),
        .src1_value           (prf_data[iq_issue_uop0.prs1]),
        .src2_value           (prf_data[iq_issue_uop0.prs2]),
        .result               (alu_result0),
        .branch_resolve_valid (branch_resolve_valid0),
        .branch_rob_idx       (branch_rob_idx0),
        .branch_taken         (branch_taken0),
        .branch_target        (branch_target0),
        .branch_mispredict    (branch_mispredict0),
        .recovery_pc          (recovery_pc0)
    );

    ooo_alu_execution_unit u_exec1 (
        .valid                (iq_issue_accept1),
        .uop                  (iq_issue_uop1),
        .src1_value           (prf_data[iq_issue_uop1.prs1]),
        .src2_value           (prf_data[iq_issue_uop1.prs2]),
        .result               (alu_result1),
        .branch_resolve_valid (branch_resolve_valid1),
        .branch_rob_idx       (branch_rob_idx1),
        .branch_taken         (branch_taken1),
        .branch_target        (branch_target1),
        .branch_mispredict    (branch_mispredict1),
        .recovery_pc          (recovery_pc1)
    );

    // ------------------------------------------------------------------
    // Memory execution
    // ------------------------------------------------------------------
    cdb_result_t mem_result;
    word_t mem_exec_addr;
    logic mem_exec_re;

    assign lsq_issue_accept = lsq_issue_valid;

    ooo_memory_execution_unit u_mem_exec (
        .valid                (lsq_issue_accept),
        .uop                  (lsq_issue_uop),
        .src1_value           (prf_data[lsq_issue_uop.prs1]),
        .src2_value           (prf_data[lsq_issue_uop.prs2]),
        .dmem_rdata           (dmem_rdata),
        .dmem_re              (mem_exec_re),
        .dmem_addr            (mem_exec_addr),
        .result               (mem_result),
        .mem_complete_valid   (mem_complete_valid),
        .mem_complete_pop     (mem_complete_pop),
        .mem_complete_addr    (mem_complete_addr),
        .mem_complete_wdata   (mem_complete_wdata),
        .mem_complete_wstrb   (mem_complete_wstrb)
    );

    // One memory completion consumes one of the two CDB slots.
    always_comb begin
        iq_issue_accept0 = iq_issue_valid0;
        iq_issue_accept1 = iq_issue_valid1 &&
                           !lsq_issue_valid &&
                           !(iq_issue_uop0.branch || iq_issue_uop0.jump);

        if (lsq_issue_valid) begin
            cdb0 = mem_result;
            cdb1 = iq_issue_accept0 ? alu_result0 : '0;
        end else begin
            cdb0 = iq_issue_accept0 ? alu_result0 : '0;
            cdb1 = iq_issue_accept1 ? alu_result1 : '0;
        end
    end

    // ------------------------------------------------------------------
    // Predictor training / branch recovery
    // ------------------------------------------------------------------
    logic selected_branch_valid;
    rob_idx_t selected_branch_idx;
    logic selected_branch_taken;
    word_t selected_branch_target;
    logic selected_branch_mispredict;
    word_t selected_recovery_pc;

    always_comb begin
        selected_branch_valid      = 1'b0;
        selected_branch_idx        = '0;
        selected_branch_taken      = 1'b0;
        selected_branch_target     = '0;
        selected_branch_mispredict = 1'b0;
        selected_recovery_pc       = '0;

        if (branch_resolve_valid0) begin
            selected_branch_valid      = 1'b1;
            selected_branch_idx        = branch_rob_idx0;
            selected_branch_taken      = branch_taken0;
            selected_branch_target     = branch_target0;
            selected_branch_mispredict = branch_mispredict0;
            selected_recovery_pc       = recovery_pc0;
        end else if (branch_resolve_valid1) begin
            selected_branch_valid      = 1'b1;
            selected_branch_idx        = branch_rob_idx1;
            selected_branch_taken      = branch_taken1;
            selected_branch_target     = branch_target1;
            selected_branch_mispredict = branch_mispredict1;
            selected_recovery_pc       = recovery_pc1;
        end
    end

    assign predictor_update_valid  = selected_branch_valid && !trap_valid;
    assign predictor_update_pc     =
        branch_resolve_valid0 ? iq_issue_uop0.pc : iq_issue_uop1.pc;
    assign predictor_update_taken  = selected_branch_taken;
    assign predictor_update_target = selected_branch_target;

    assign checkpoint_release_valid = selected_branch_valid && !trap_valid;
    assign checkpoint_release_idx   = selected_branch_idx;

    assign checkpoint_recover_req = selected_branch_valid &&
                                    selected_branch_mispredict &&
                                    !trap_valid;

    assign branch_recover_rob_idx = selected_branch_idx;
    assign branch_recover_valid   = checkpoint_recover_req &&
                                    checkpoint_recover_hit;

    // ------------------------------------------------------------------
    // Precise recovery: branch checkpoint vs committed map on exception
    // ------------------------------------------------------------------
    logic [PHYS_REG_COUNT-1:0] committed_free_mask;

    always_comb begin
        committed_free_mask = '0;
        for (int p = REG_COUNT; p < PHYS_REG_COUNT; p++)
            committed_free_mask[p] = 1'b1;

        for (int r = 0; r < REG_COUNT; r++) begin
            if (committed_map[r] >= REG_COUNT)
                committed_free_mask[committed_map[r]] = 1'b0;
        end

        for (int r = 0; r < REG_COUNT; r++) begin
            if (trap_valid)
                recover_map_sel[r] = committed_map[r];
            else
                recover_map_sel[r] = checkpoint_recover_map[r];
        end

        if (trap_valid) begin
            recover_free_mask_sel = committed_free_mask;
        end else begin
            recover_free_mask_sel = checkpoint_recover_free_mask;

            // Physical registers reclaimed by older commits after the branch
            // checkpoint remain safe to free after recovery.
            if (commit_valid0 && commit_uop0.reg_write &&
                (commit_uop0.old_prd >= REG_COUNT))
                recover_free_mask_sel[commit_uop0.old_prd] = 1'b1;

            if (commit_valid1 && commit_uop1.reg_write &&
                (commit_uop1.old_prd >= REG_COUNT))
                recover_free_mask_sel[commit_uop1.old_prd] = 1'b1;
        end
    end

    assign trap_valid = rob_head_exception;
    assign trap_pc    = rob_exception_uop.pc;
    assign trap_cause = rob_exception_cause;

    assign full_flush      = trap_valid;
    assign redirect_recover = trap_valid || branch_recover_valid;

    assign redirect_valid = redirect_recover;
    assign redirect_pc    = trap_valid ? TRAP_VECTOR : selected_recovery_pc;

    // ------------------------------------------------------------------
    // Architectural data-memory port
    // ------------------------------------------------------------------
    assign dmem_re    = mem_exec_re;
    assign dmem_addr  = store_commit_valid ? store_commit_addr : mem_exec_addr;
    assign dmem_we    = store_commit_valid;
    assign dmem_wdata = store_commit_wdata;
    assign dmem_wstrb = store_commit_wstrb;

    // ------------------------------------------------------------------
    // Retirement observation
    // ------------------------------------------------------------------
    assign retire_valid0       = commit_valid0;
    assign retire_pc0          = commit_uop0.pc;
    assign retire_instruction0 = commit_uop0.instruction;
    assign retire_rd_we0       = commit_valid0 &&
                                 commit_uop0.reg_write &&
                                 (commit_uop0.rd != 5'd0);
    assign retire_rd0          = commit_uop0.rd;
    assign retire_rd_data0     = prf_data[commit_uop0.prd];

    assign retire_mem_we0      = commit_valid0 &&
                                 commit_uop0.mem_write &&
                                 store_commit_valid &&
                                 (commit_store_rob_idx == commit_uop0.rob_idx);
    assign retire_mem_addr0    = retire_mem_we0 ? store_commit_addr : '0;
    assign retire_mem_wdata0   = retire_mem_we0 ? store_commit_wdata : '0;
    assign retire_mem_wstrb0   = retire_mem_we0 ? store_commit_wstrb : '0;

    assign retire_valid1       = commit_valid1;
    assign retire_pc1          = commit_uop1.pc;
    assign retire_instruction1 = commit_uop1.instruction;
    assign retire_rd_we1       = commit_valid1 &&
                                 commit_uop1.reg_write &&
                                 (commit_uop1.rd != 5'd0);
    assign retire_rd1          = commit_uop1.rd;
    assign retire_rd_data1     = prf_data[commit_uop1.prd];

    assign retire_mem_we1      = commit_valid1 &&
                                 commit_uop1.mem_write &&
                                 store_commit_valid &&
                                 (commit_store_rob_idx == commit_uop1.rob_idx);
    assign retire_mem_addr1    = retire_mem_we1 ? store_commit_addr : '0;
    assign retire_mem_wdata1   = retire_mem_we1 ? store_commit_wdata : '0;
    assign retire_mem_wstrb1   = retire_mem_we1 ? store_commit_wstrb : '0;

endmodule
