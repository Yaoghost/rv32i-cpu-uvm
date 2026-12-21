module superscalar_frontend
    import riscv_pkg::*;
(
    input  logic clk,
    input  logic rst_n,
    input  logic stall,

    input  logic redirect_valid,
    input  word_t redirect_pc,

    output word_t fetch_pc0,
    output word_t fetch_pc1,
    output logic  fetch_valid0,
    output logic  fetch_valid1,
    output logic  predicted_taken0,
    output logic  predicted_taken1,
    output word_t predicted_target0,
    output word_t predicted_target1,

    input logic  predictor_update_valid,
    input word_t predictor_update_pc,
    input logic  predictor_update_taken,
    input word_t predictor_update_target
);

    word_t pc;
    word_t next_pc;

    logic pred_taken0;
    logic pred_taken1;
    word_t pred_target0;
    word_t pred_target1;

    assign fetch_pc0 = pc;
    assign fetch_pc1 = pc + 32'd4;

    assign fetch_valid0 = rst_n;
    assign fetch_valid1 = rst_n && !pred_taken0;

    assign predicted_taken0  = pred_taken0;
    assign predicted_taken1  = pred_taken1;
    assign predicted_target0 = pred_target0;
    assign predicted_target1 = pred_target1;

    branch_predictor u_predictor (
        .clk            (clk),
        .rst_n          (rst_n),
        .fetch_pc0      (fetch_pc0),
        .fetch_pc1      (fetch_pc1),
        .pred_taken0    (pred_taken0),
        .pred_taken1    (pred_taken1),
        .pred_target0   (pred_target0),
        .pred_target1   (pred_target1),
        .update_valid   (predictor_update_valid),
        .update_pc      (predictor_update_pc),
        .update_taken   (predictor_update_taken),
        .update_target  (predictor_update_target)
    );

    always_comb begin
        if (redirect_valid)
            next_pc = redirect_pc;
        else if (stall)
            next_pc = pc;
        else if (pred_taken0)
            next_pc = pred_target0;
        else if (pred_taken1)
            next_pc = pred_target1;
        else
            next_pc = pc + 32'd8;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc <= '0;
        else
            pc <= next_pc;
    end

endmodule
