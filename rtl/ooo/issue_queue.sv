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

    input  rob_idx_t rob_head,

    output logic     issue_valid0,
    output ooo_uop_t issue_uop0,
    input  logic     issue_accept0,

    output logic     issue_valid1,
    output ooo_uop_t issue_uop1,
    input  logic     issue_accept1,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,

    output logic [$clog2(ISSUE_ENTRIES+1)-1:0] occupancy
);

    ooo_uop_t entries [0:ISSUE_ENTRIES-1];
    logic     valid   [0:ISSUE_ENTRIES-1];

    logic [$clog2(ISSUE_ENTRIES+1)-1:0] count;
    issue_idx_t sel0, sel1;
    logic found0, found1;

    function automatic int unsigned rob_age(input rob_idx_t idx);
        if (idx >= rob_head)
            return idx - rob_head;
        else
            return ROB_ENTRIES - rob_head + idx;
    endfunction

    function automatic logic younger_than_recovery(input rob_idx_t idx);
        int unsigned age_idx;
        int unsigned age_recover;
        age_idx     = rob_age(idx);
        age_recover = rob_age(recover_rob_idx);
        return age_idx > age_recover;
    endfunction

    assign occupancy     = count;
    assign dispatch_ready = (count <= ISSUE_ENTRIES-2);

    always_comb begin
        int unsigned best_age0;
        int unsigned best_age1;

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

        // Oldest ready uop.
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

        // Next-oldest ready uop, excluding lane 0 selection.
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
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= '0;
            for (int i = 0; i < ISSUE_ENTRIES; i++) begin
                valid[i]   <= 1'b0;
                entries[i] <= '0;
            end
        end else begin
            int signed delta;
            delta = 0;

            // Broadcast completion wakes dependent operands.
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

            if (recover_valid) begin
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
                if (issue_valid0 && issue_accept0) begin
                    valid[sel0] <= 1'b0;
                    delta--;
                end

                if (issue_valid1 && issue_accept1) begin
                    valid[sel1] <= 1'b0;
                    delta--;
                end

                if (dispatch_ready && dispatch_valid0) begin
                    logic placed0;
                    placed0 = 1'b0;
                    for (int i = 0; i < ISSUE_ENTRIES; i++) begin
                        if (!placed0 && !valid[i] &&
                            !(issue_valid0 && issue_accept0 && (i == sel0)) &&
                            !(issue_valid1 && issue_accept1 && (i == sel1))) begin
                            entries[i] <= dispatch_uop0;
                            valid[i]   <= 1'b1;
                            placed0    = 1'b1;
                        end
                    end
                    if (placed0)
                        delta++;
                end

                if (dispatch_ready && dispatch_valid0 && dispatch_valid1) begin
                    logic placed1;
                    placed1 = 1'b0;
                    for (int i = 0; i < ISSUE_ENTRIES; i++) begin
                        if (!placed1 && !valid[i] &&
                            !(issue_valid0 && issue_accept0 && (i == sel0)) &&
                            !(issue_valid1 && issue_accept1 && (i == sel1))) begin
                            // Avoid choosing the same previously-free slot as lane 0.
                            if (!(dispatch_valid0 && (entries[i] === dispatch_uop0))) begin
                                entries[i] <= dispatch_uop1;
                                valid[i]   <= 1'b1;
                                placed1    = 1'b1;
                            end
                        end
                    end
                    if (placed1)
                        delta++;
                end

                count <= count + delta;
            end
        end
    end

endmodule
