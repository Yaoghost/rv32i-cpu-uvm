module rename_checkpoint_buffer
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input logic      checkpoint_valid,
    input rob_idx_t  checkpoint_rob_idx,
    input phys_reg_t checkpoint_map [0:REG_COUNT-1],
    input logic [PHYS_REG_COUNT-1:0] checkpoint_free_mask,

    input logic     release_valid,
    input rob_idx_t release_rob_idx,

    input logic     recover_valid,
    input rob_idx_t recover_rob_idx,
    input logic     flush_all,
    output logic    recover_hit,
    output phys_reg_t recover_map [0:REG_COUNT-1],
    output logic [PHYS_REG_COUNT-1:0] recover_free_mask
);

    logic valid [0:ROB_ENTRIES-1];
    phys_reg_t saved_map [0:ROB_ENTRIES-1][0:REG_COUNT-1];
    logic [PHYS_REG_COUNT-1:0] saved_free_mask [0:ROB_ENTRIES-1];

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
            if (checkpoint_valid) begin
                valid[checkpoint_rob_idx] <= 1'b1;
                saved_free_mask[checkpoint_rob_idx] <= checkpoint_free_mask;
                for (int r = 0; r < REG_COUNT; r++)
                    saved_map[checkpoint_rob_idx][r] <= checkpoint_map[r];
            end

            if (release_valid)
                valid[release_rob_idx] <= 1'b0;

            // Recovery consumes the checkpoint.
            if (recover_valid)
                valid[recover_rob_idx] <= 1'b0;
        end
    end

endmodule
