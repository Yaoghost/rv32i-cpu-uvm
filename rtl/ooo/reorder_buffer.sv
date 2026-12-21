module reorder_buffer
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input  logic     dispatch_valid0,
    input  ooo_uop_t dispatch_uop0,
    input  logic     dispatch_valid1,
    input  ooo_uop_t dispatch_uop1,
    output logic     alloc_ready,
    output rob_idx_t alloc_rob_idx0,
    output rob_idx_t alloc_rob_idx1,

    input cdb_result_t wb0,
    input cdb_result_t wb1,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,

    output logic     commit_valid0,
    output ooo_uop_t commit_uop0,
    output logic     commit_valid1,
    output ooo_uop_t commit_uop1,

    output logic [$clog2(ROB_ENTRIES+1)-1:0] occupancy,
    output rob_idx_t head_idx,
    output rob_idx_t tail_idx
);

    ooo_uop_t entries [0:ROB_ENTRIES-1];
    logic     valid   [0:ROB_ENTRIES-1];
    logic     done    [0:ROB_ENTRIES-1];

    rob_idx_t head;
    rob_idx_t tail;
    logic [$clog2(ROB_ENTRIES+1)-1:0] count;

    logic [1:0] dispatch_count;
    logic [1:0] commit_count;
    rob_idx_t next_head;

    function automatic int unsigned rob_distance(
        input rob_idx_t from_idx,
        input rob_idx_t to_idx
    );
        if (to_idx >= from_idx)
            return to_idx - from_idx;
        else
            return ROB_ENTRIES - from_idx + to_idx;
    endfunction

    assign occupancy = count;
    assign head_idx  = head;
    assign tail_idx  = tail;

    assign alloc_ready   = (count <= ROB_ENTRIES-2);
    assign alloc_rob_idx0 = tail;
    assign alloc_rob_idx1 = rob_idx_t'(tail + 1'b1);

    always_comb begin
        commit_valid0 = 1'b0;
        commit_valid1 = 1'b0;
        commit_uop0   = '0;
        commit_uop1   = '0;
        commit_count  = 2'd0;
        next_head     = rob_idx_t'(head + 1'b1);

        if ((count != 0) && valid[head] && done[head]) begin
            commit_valid0 = 1'b1;
            commit_uop0   = entries[head];
            commit_count  = 2'd1;

            if ((count > 1) && valid[next_head] && done[next_head]) begin
                commit_valid1 = 1'b1;
                commit_uop1   = entries[next_head];
                commit_count  = 2'd2;
            end
        end

        dispatch_count = 2'd0;
        if (alloc_ready && dispatch_valid0)
            dispatch_count = 2'd1;
        if (alloc_ready && dispatch_valid0 && dispatch_valid1)
            dispatch_count = 2'd2;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            head  <= '0;
            tail  <= '0;
            count <= '0;

            for (int i = 0; i < ROB_ENTRIES; i++) begin
                entries[i] <= '0;
                valid[i]   <= 1'b0;
                done[i]    <= 1'b0;
            end
        end else if (recover_valid) begin
            int unsigned keep_count;
            keep_count = rob_distance(head, recover_rob_idx) + 1;

            for (int i = 0; i < ROB_ENTRIES; i++) begin
                if (valid[i] &&
                    (rob_distance(head, rob_idx_t'(i)) >= keep_count)) begin
                    valid[i] <= 1'b0;
                    done[i]  <= 1'b0;
                end
            end

            tail  <= rob_idx_t'(recover_rob_idx + 1'b1);
            count <= keep_count[$clog2(ROB_ENTRIES+1)-1:0];
        end else begin
            if (wb0.valid && valid[wb0.rob_idx])
                done[wb0.rob_idx] <= 1'b1;

            if (wb1.valid && valid[wb1.rob_idx])
                done[wb1.rob_idx] <= 1'b1;

            if (commit_valid0) begin
                valid[head] <= 1'b0;
                done[head]  <= 1'b0;
            end

            if (commit_valid1) begin
                valid[next_head] <= 1'b0;
                done[next_head]  <= 1'b0;
            end

            if (dispatch_count != 0) begin
                entries[tail]         <= dispatch_uop0;
                entries[tail].rob_idx <= tail;
                valid[tail]           <= 1'b1;
                done[tail]            <= 1'b0;
            end

            if (dispatch_count == 2) begin
                rob_idx_t tail1;
                tail1 = rob_idx_t'(tail + 1'b1);
                entries[tail1]         <= dispatch_uop1;
                entries[tail1].rob_idx <= tail1;
                valid[tail1]           <= 1'b1;
                done[tail1]            <= 1'b0;
            end

            head  <= rob_idx_t'(head + commit_count);
            tail  <= rob_idx_t'(tail + dispatch_count);
            count <= count + dispatch_count - commit_count;
        end
    end

endmodule
