module rename_checkpoint_buffer
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input logic      checkpoint_valid0,
    input rob_idx_t  checkpoint_rob_idx0,
    input phys_reg_t checkpoint_map0 [0:REG_COUNT-1],
    input logic [PHYS_REG_COUNT-1:0] checkpoint_free_mask0,

    input logic      checkpoint_valid1,
    input rob_idx_t  checkpoint_rob_idx1,
    input phys_reg_t checkpoint_map1 [0:REG_COUNT-1],
    input logic [PHYS_REG_COUNT-1:0] checkpoint_free_mask1,

    input logic     release_valid,
    input rob_idx_t release_rob_idx,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,
    input logic     flush_all,
    input rob_idx_t rob_head,

    output logic    recover_hit,
    output phys_reg_t recover_map [0:REG_COUNT-1],
    output logic [PHYS_REG_COUNT-1:0] recover_free_mask
);

    logic valid [0:ROB_ENTRIES-1];
    phys_reg_t saved_map [0:ROB_ENTRIES-1][0:REG_COUNT-1];
    logic [PHYS_REG_COUNT-1:0] saved_free_mask [0:ROB_ENTRIES-1];

    function automatic int unsigned rob_age(input rob_idx_t idx);
        if (idx >= rob_head)
            return idx - rob_head;
        else
            return ROB_ENTRIES - rob_head + idx;
    endfunction

    always_comb begin
        recover_hit       = recover_valid && valid[recover_rob_idx];
        recover_free_mask = saved_free_mask[recover_rob_idx];

        for (int r = 0; r < REG_COUNT; r++)
            recover_map[r] = saved_map[recover_rob_idx][r];
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < ROB_ENTRIES; i++) begin
                valid[i] <= 1'b0;
                saved_free_mask[i] <= '0;
                for (int r = 0; r < REG_COUNT; r++)
                    saved_map[i][r] <= phys_reg_t'(r);
            end
        end else if (flush_all) begin
            for (int i = 0; i < ROB_ENTRIES; i++)
                valid[i] <= 1'b0;
        end else begin
            if (checkpoint_valid0) begin
                valid[checkpoint_rob_idx0] <= 1'b1;
                saved_free_mask[checkpoint_rob_idx0] <= checkpoint_free_mask0;
                for (int r = 0; r < REG_COUNT; r++)
                    saved_map[checkpoint_rob_idx0][r] <= checkpoint_map0[r];
            end

            if (checkpoint_valid1) begin
                valid[checkpoint_rob_idx1] <= 1'b1;
                saved_free_mask[checkpoint_rob_idx1] <= checkpoint_free_mask1;
                for (int r = 0; r < REG_COUNT; r++)
                    saved_map[checkpoint_rob_idx1][r] <= checkpoint_map1[r];
            end

            if (release_valid)
                valid[release_rob_idx] <= 1'b0;

            if (recover_valid) begin
                for (int i = 0; i < ROB_ENTRIES; i++) begin
                    if (valid[i] &&
                        (rob_age(rob_idx_t'(i)) >= rob_age(recover_rob_idx)))
                        valid[i] <= 1'b0;
                end
            end
        end
    end

endmodule
