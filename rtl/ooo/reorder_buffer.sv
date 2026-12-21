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
    input logic     flush_all,

    output logic     commit_valid0,
    output ooo_uop_t commit_uop0,
    output logic     commit_valid1,
    output ooo_uop_t commit_uop1,

    output logic      head_exception_valid,
    output ooo_uop_t  head_exception_uop,
    output logic [3:0] head_exception_cause,

    output logic [$clog2(ROB_ENTRIES+1)-1:0] occupancy,
    output rob_idx_t head_idx,
    output rob_idx_t tail_idx
);

    ooo_uop_t entries [0:ROB_ENTRIES-1];
    logic     valid   [0:ROB_ENTRIES-1];
    logic     done    [0:ROB_ENTRIES-1];
    logic     exception [0:ROB_ENTRIES-1];
    logic [3:0] exception_cause [0:ROB_ENTRIES-1];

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

        head_exception_valid = 1'b0;
        head_exception_uop   = '0;
        head_exception_cause = '0;

        if ((count != 0) && valid[head] && done[head] && exception[head]) begin
            head_exception_valid = 1'b1;
            head_exception_uop   = entries[head];
            head_exception_cause = exception_cause[head];
        end else if ((count != 0) && valid[head] && done[head]) begin
            commit_valid0 = 1'b1;
            commit_uop0   = entries[head];
            commit_count  = 2'd1;

            if ((count > 1) && valid[next_head] && done[next_head] &&
                !exception[next_head] &&
                !(entries[head].mem_write && entries[next_head].mem_write)) begin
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
                exception[i] <= 1'b0;
                exception_cause[i] <= '0;
            end
        end else if (flush_all) begin
            head  <= '0;
            tail  <= '0;
            count <= '0;
            for (int i = 0; i < ROB_ENTRIES; i++) begin
                valid[i] <= 1'b0;
                done[i]  <= 1'b0;
                exception[i] <= 1'b0;
                exception_cause[i] <= '0;
            end
        end else if (recover_valid) begin
            int unsigned keep_count;
            keep_count = rob_distance(head, recover_rob_idx) + 1;

            for (int i = 0; i < ROB_ENTRIES; i++) begin
                if (valid[i] &&
                    (rob_distance(head, rob_idx_t'(i)) >= keep_count)) begin
                    valid[i] <= 1'b0;
                    done[i]  <= 1'b0;
                    exception[i] <= 1'b0;
                    exception_cause[i] <= '0;
                end
            end

            // The branch causing recovery completes in this same cycle.
            // Preserve any completion that belongs to the surviving prefix.
            if (wb0.valid && valid[wb0.rob_idx] &&
                (rob_distance(head, wb0.rob_idx) < keep_count)) begin
                done[wb0.rob_idx]            <= 1'b1;
                exception[wb0.rob_idx]       <= wb0.exception;
                exception_cause[wb0.rob_idx] <= wb0.exception_cause;
            end

            if (wb1.valid && valid[wb1.rob_idx] &&
                (rob_distance(head, wb1.rob_idx) < keep_count)) begin
                done[wb1.rob_idx]            <= 1'b1;
                exception[wb1.rob_idx]       <= wb1.exception;
                exception_cause[wb1.rob_idx] <= wb1.exception_cause;
            end

            tail  <= rob_idx_t'(recover_rob_idx + 1'b1);
            count <= keep_count[$clog2(ROB_ENTRIES+1)-1:0];
        end else begin
            if (wb0.valid && valid[wb0.rob_idx]) begin
                done[wb0.rob_idx]            <= 1'b1;
                exception[wb0.rob_idx]       <= wb0.exception;
                exception_cause[wb0.rob_idx] <= wb0.exception_cause;
            end

            if (wb1.valid && valid[wb1.rob_idx]) begin
                done[wb1.rob_idx]            <= 1'b1;
                exception[wb1.rob_idx]       <= wb1.exception;
                exception_cause[wb1.rob_idx] <= wb1.exception_cause;
            end

            if (commit_valid0) begin
                valid[head] <= 1'b0;
                done[head]  <= 1'b0;
                exception[head] <= 1'b0;
            end

            if (commit_valid1) begin
                valid[next_head] <= 1'b0;
                done[next_head]  <= 1'b0;
                exception[next_head] <= 1'b0;
            end

            if (dispatch_count != 0) begin
                entries[tail]         <= dispatch_uop0;
                entries[tail].rob_idx <= tail;
                valid[tail]           <= 1'b1;
                done[tail]            <= 1'b0;
                exception[tail]       <= 1'b0;
                exception_cause[tail] <= '0;
            end

            if (dispatch_count == 2) begin
                rob_idx_t tail1;
                tail1 = rob_idx_t'(tail + 1'b1);
                entries[tail1]         <= dispatch_uop1;
                entries[tail1].rob_idx <= tail1;
                valid[tail1]           <= 1'b1;
                done[tail1]            <= 1'b0;
                exception[tail1]       <= 1'b0;
                exception_cause[tail1] <= '0;
            end

            head  <= rob_idx_t'(head + commit_count);
            tail  <= rob_idx_t'(tail + dispatch_count);
            count <= count + dispatch_count - commit_count;
        end
    end

endmodule
