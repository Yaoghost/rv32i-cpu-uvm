module load_store_queue
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input  logic     dispatch_valid0,
    input  ooo_uop_t dispatch_uop0,
    input  logic     dispatch_valid1,
    input  ooo_uop_t dispatch_uop1,
    output logic     dispatch_ready,

    input cdb_result_t wakeup0,
    input cdb_result_t wakeup1,

    output logic     issue_valid,
    output ooo_uop_t issue_uop,
    input  logic     issue_accept,

    input logic     mem_complete_valid,
    input logic     mem_complete_pop,
    input word_t    mem_complete_addr,
    input word_t    mem_complete_wdata,
    input logic [3:0] mem_complete_wstrb,

    input logic     commit_store_valid,
    input rob_idx_t commit_store_rob_idx,
    output logic    store_commit_valid,
    output word_t   store_commit_addr,
    output word_t   store_commit_wdata,
    output logic [3:0] store_commit_wstrb,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,
    input logic     flush_all,
    input rob_idx_t rob_head,

    output logic [$clog2(LSQ_ENTRIES+1)-1:0] occupancy
);

    ooo_uop_t entries [0:LSQ_ENTRIES-1];
    logic valid       [0:LSQ_ENTRIES-1];
    logic executed    [0:LSQ_ENTRIES-1];
    word_t store_addr [0:LSQ_ENTRIES-1];
    word_t store_data [0:LSQ_ENTRIES-1];
    logic [3:0] store_strb [0:LSQ_ENTRIES-1];

    lsq_idx_t head;
    lsq_idx_t tail;
    logic [$clog2(LSQ_ENTRIES+1)-1:0] count;

    function automatic int unsigned rob_age(input rob_idx_t idx);
        if (idx >= rob_head)
            return idx - rob_head;
        else
            return ROB_ENTRIES - rob_head + idx;
    endfunction

    assign occupancy      = count;
    assign dispatch_ready = (count <= LSQ_ENTRIES-2);

    always_comb begin
        issue_valid = 1'b0;
        issue_uop   = '0;

        if ((count != 0) && valid[head] && !executed[head] &&
            entries[head].src1_ready && entries[head].src2_ready) begin
            issue_valid = 1'b1;
            issue_uop   = entries[head];
        end

        store_commit_valid = 1'b0;
        store_commit_addr  = '0;
        store_commit_wdata = '0;
        store_commit_wstrb = '0;

        if ((count != 0) && valid[head] && executed[head] &&
            entries[head].mem_write &&
            commit_store_valid &&
            (entries[head].rob_idx == commit_store_rob_idx)) begin
            store_commit_valid = 1'b1;
            store_commit_addr  = store_addr[head];
            store_commit_wdata = store_data[head];
            store_commit_wstrb = store_strb[head];
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            head  <= '0;
            tail  <= '0;
            count <= '0;

            for (int i = 0; i < LSQ_ENTRIES; i++) begin
                entries[i]   <= '0;
                valid[i]     <= 1'b0;
                executed[i]  <= 1'b0;
                store_addr[i] <= '0;
                store_data[i] <= '0;
                store_strb[i] <= '0;
            end
        end else if (flush_all) begin
            head  <= '0;
            tail  <= '0;
            count <= '0;
            for (int i = 0; i < LSQ_ENTRIES; i++) begin
                valid[i]    <= 1'b0;
                executed[i] <= 1'b0;
            end
        end else if (recover_valid) begin
            int unsigned survivors;
            survivors = 0;

            for (int i = 0; i < LSQ_ENTRIES; i++) begin
                if (valid[i] &&
                    (rob_age(entries[i].rob_idx) > rob_age(recover_rob_idx))) begin
                    valid[i]    <= 1'b0;
                    executed[i] <= 1'b0;
                end else if (valid[i]) begin
                    survivors++;
                end
            end

            count <= survivors[$clog2(LSQ_ENTRIES+1)-1:0];
            tail  <= lsq_idx_t'(head + survivors);
        end else begin
            int signed delta;
            logic pop_head;
            delta    = 0;
            pop_head = 1'b0;

            for (int i = 0; i < LSQ_ENTRIES; i++) begin
                if (valid[i]) begin
                    if (wakeup0.valid) begin
                        if (!entries[i].src1_ready && (entries[i].prs1 == wakeup0.prd))
                            entries[i].src1_ready <= 1'b1;
                        if (!entries[i].src2_ready && (entries[i].prs2 == wakeup0.prd))
                            entries[i].src2_ready <= 1'b1;
                    end

                    if (wakeup1.valid) begin
                        if (!entries[i].src1_ready && (entries[i].prs1 == wakeup1.prd))
                            entries[i].src1_ready <= 1'b1;
                        if (!entries[i].src2_ready && (entries[i].prs2 == wakeup1.prd))
                            entries[i].src2_ready <= 1'b1;
                    end
                end
            end

            if (issue_valid && issue_accept && mem_complete_valid) begin
                if (mem_complete_pop) begin
                    pop_head = 1'b1;
                end else begin
                    executed[head]   <= 1'b1;
                    store_addr[head] <= mem_complete_addr;
                    store_data[head] <= mem_complete_wdata;
                    store_strb[head] <= mem_complete_wstrb;
                end
            end

            if (store_commit_valid)
                pop_head = 1'b1;

            if (pop_head) begin
                valid[head]    <= 1'b0;
                executed[head] <= 1'b0;
                head           <= lsq_idx_t'(head + 1'b1);
                delta--;
            end

            if (dispatch_ready && dispatch_valid0) begin
                entries[tail]   <= dispatch_uop0;
                valid[tail]     <= 1'b1;
                executed[tail]  <= 1'b0;
                delta++;
            end

            if (dispatch_ready && dispatch_valid0 && dispatch_valid1) begin
                lsq_idx_t tail1;
                tail1 = lsq_idx_t'(tail + 1'b1);
                entries[tail1]  <= dispatch_uop1;
                valid[tail1]    <= 1'b1;
                executed[tail1] <= 1'b0;
                delta++;
            end

            tail  <= lsq_idx_t'(tail +
                    ((dispatch_ready && dispatch_valid0) ? 1 : 0) +
                    ((dispatch_ready && dispatch_valid0 && dispatch_valid1) ? 1 : 0));
            count <= count + delta;
        end
    end

endmodule
