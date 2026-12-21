module issue_queue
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

    input rob_idx_t rob_head,

    output logic     issue_valid0,
    output ooo_uop_t issue_uop0,
    input  logic     issue_accept0,

    output logic     issue_valid1,
    output ooo_uop_t issue_uop1,
    input  logic     issue_accept1,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,
    input logic     flush_all,

    output logic [$clog2(ISSUE_ENTRIES+1)-1:0] occupancy
);

    ooo_uop_t entries [0:ISSUE_ENTRIES-1];
    logic     valid   [0:ISSUE_ENTRIES-1];

    logic [$clog2(ISSUE_ENTRIES+1)-1:0] count;

    issue_idx_t sel0, sel1;
    logic found0, found1;

    issue_idx_t insert0, insert1;
    logic insert_found0, insert_found1;

    function automatic int unsigned rob_age(input rob_idx_t idx);
        if (idx >= rob_head)
            return idx - rob_head;
        else
            return ROB_ENTRIES - rob_head + idx;
    endfunction

    function automatic logic younger_than_recovery(input rob_idx_t idx);
        return rob_age(idx) > rob_age(recover_rob_idx);
    endfunction

    assign occupancy      = count;
    assign dispatch_ready = (count <= ISSUE_ENTRIES-2);

    always_comb begin
        int unsigned best_age0;
        int unsigned best_age1;
        logic available [0:ISSUE_ENTRIES-1];

        issue_valid0 = 1'b0;
        issue_valid1 = 1'b0;
        issue_uop0   = '0;
        issue_uop1   = '0;
        sel0         = '0;
        sel1         = '0;
        found0       = 1'b0;
        found1       = 1'b0;
        best_age0    = ROB_ENTRIES + 1;
        best_age1    = ROB_ENTRIES + 1;

        for (int i = 0; i < ISSUE_ENTRIES; i++) begin
            if (valid[i] &&
                entries[i].src1_ready &&
                entries[i].src2_ready &&
                (rob_age(entries[i].rob_idx) < best_age0)) begin
                found0    = 1'b1;
                sel0      = issue_idx_t'(i);
                best_age0 = rob_age(entries[i].rob_idx);
            end
        end

        for (int i = 0; i < ISSUE_ENTRIES; i++) begin
            if (valid[i] &&
                entries[i].src1_ready &&
                entries[i].src2_ready &&
                (!found0 || (i != sel0)) &&
                (rob_age(entries[i].rob_idx) < best_age1)) begin
                found1    = 1'b1;
                sel1      = issue_idx_t'(i);
                best_age1 = rob_age(entries[i].rob_idx);
            end
        end

        if (found0) begin
            issue_valid0 = 1'b1;
            issue_uop0   = entries[sel0];
        end

        if (found1) begin
            issue_valid1 = 1'b1;
            issue_uop1   = entries[sel1];
        end

        // Slots freed by accepted issues may be reused by dispatch this cycle.
        for (int i = 0; i < ISSUE_ENTRIES; i++) begin
            available[i] = !valid[i] ||
                           (issue_valid0 && issue_accept0 && (i == sel0)) ||
                           (issue_valid1 && issue_accept1 && (i == sel1));
        end

        insert0       = '0;
        insert1       = '0;
        insert_found0 = 1'b0;
        insert_found1 = 1'b0;

        for (int i = 0; i < ISSUE_ENTRIES; i++) begin
            if (!insert_found0 && available[i]) begin
                insert0       = issue_idx_t'(i);
                insert_found0 = 1'b1;
            end
        end

        for (int i = 0; i < ISSUE_ENTRIES; i++) begin
            if (!insert_found1 && available[i] &&
                (!insert_found0 || (i != insert0))) begin
                insert1       = issue_idx_t'(i);
                insert_found1 = 1'b1;
            end
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= '0;
            for (int i = 0; i < ISSUE_ENTRIES; i++) begin
                valid[i]   <= 1'b0;
                entries[i] <= '0;
            end
        end else begin
            if (flush_all) begin
                count <= '0;
                for (int i = 0; i < ISSUE_ENTRIES; i++)
                    valid[i] <= 1'b0;
            end else if (recover_valid) begin
                int unsigned survivors;
                survivors = 0;

                for (int i = 0; i < ISSUE_ENTRIES; i++) begin
                    if (valid[i] && younger_than_recovery(entries[i].rob_idx))
                        valid[i] <= 1'b0;
                    else if (valid[i])
                        survivors++;
                end

                count <= survivors[$clog2(ISSUE_ENTRIES+1)-1:0];
            end else begin
                int signed delta;
                delta = 0;

                // Wakeup happens before future selection. A just-broadcast tag
                // therefore becomes eligible on the following cycle.
                for (int i = 0; i < ISSUE_ENTRIES; i++) begin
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

                if (issue_valid0 && issue_accept0) begin
                    valid[sel0] <= 1'b0;
                    delta--;
                end

                if (issue_valid1 && issue_accept1) begin
                    valid[sel1] <= 1'b0;
                    delta--;
                end

                if (dispatch_ready && dispatch_valid0 && insert_found0) begin
                    entries[insert0] <= dispatch_uop0;
                    valid[insert0]   <= 1'b1;
                    delta++;
                end

                if (dispatch_ready && dispatch_valid0 && dispatch_valid1 &&
                    insert_found1) begin
                    entries[insert1] <= dispatch_uop1;
                    valid[insert1]   <= 1'b1;
                    delta++;
                end

                count <= count + delta;
            end
        end
    end

endmodule
