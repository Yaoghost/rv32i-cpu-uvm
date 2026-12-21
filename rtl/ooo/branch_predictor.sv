module branch_predictor
    import riscv_pkg::*;
(
    input  logic  clk,
    input  logic  rst_n,

    input  word_t fetch_pc0,
    input  word_t fetch_pc1,
    output logic  pred_taken0,
    output logic  pred_taken1,
    output word_t pred_target0,
    output word_t pred_target1,

    input  logic  update_valid,
    input  word_t update_pc,
    input  logic  update_taken,
    input  word_t update_target
);

    localparam int IDX_W = $clog2(BP_ENTRIES);

    logic                    valid  [0:BP_ENTRIES-1];
    logic [XLEN-IDX_W-3:0]   tag    [0:BP_ENTRIES-1];
    word_t                   target [0:BP_ENTRIES-1];
    logic [1:0]              ctr    [0:BP_ENTRIES-1];

    logic [IDX_W-1:0] idx0, idx1, update_idx;
    logic [XLEN-IDX_W-3:0] tag0, tag1, update_tag;

    assign idx0       = fetch_pc0[IDX_W+1:2];
    assign idx1       = fetch_pc1[IDX_W+1:2];
    assign update_idx = update_pc[IDX_W+1:2];

    assign tag0       = fetch_pc0[XLEN-1:IDX_W+2];
    assign tag1       = fetch_pc1[XLEN-1:IDX_W+2];
    assign update_tag = update_pc[XLEN-1:IDX_W+2];

    always_comb begin
        pred_taken0  = valid[idx0] && (tag[idx0] == tag0) && ctr[idx0][1];
        pred_taken1  = valid[idx1] && (tag[idx1] == tag1) && ctr[idx1][1];
        pred_target0 = target[idx0];
        pred_target1 = target[idx1];
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < BP_ENTRIES; i++) begin
                valid[i]  <= 1'b0;
                tag[i]    <= '0;
                target[i] <= '0;
                ctr[i]    <= 2'b01; // weakly not taken
            end
        end else if (update_valid) begin
            valid[update_idx]  <= 1'b1;
            tag[update_idx]    <= update_tag;
            target[update_idx] <= update_target;

            if (update_taken) begin
                if (ctr[update_idx] != 2'b11)
                    ctr[update_idx] <= ctr[update_idx] + 2'b01;
            end else begin
                if (ctr[update_idx] != 2'b00)
                    ctr[update_idx] <= ctr[update_idx] - 2'b01;
            end
        end
    end

endmodule
