module free_list
    import riscv_pkg::*;
(
    input  logic      clk,
    input  logic      rst_n,

    input  logic      alloc_req0,
    input  logic      alloc_req1,
    input  logic      alloc_accept,
    output logic      alloc_gnt0,
    output logic      alloc_gnt1,
    output phys_reg_t alloc_prd0,
    output phys_reg_t alloc_prd1,

    input  logic      free_valid0,
    input  phys_reg_t free_prd0,
    input  logic      free_valid1,
    input  phys_reg_t free_prd1,

    input  logic      recover,
    input  logic [PHYS_REG_COUNT-1:0] recover_free_mask,

    output logic [$clog2(PHYS_REG_COUNT+1)-1:0] free_count,
    output logic [PHYS_REG_COUNT-1:0] free_mask_state
);

    logic [PHYS_REG_COUNT-1:0] free_mask;
    logic [PHYS_REG_COUNT-1:0] next_mask;

    always_comb begin
        alloc_gnt0 = 1'b0;
        alloc_gnt1 = 1'b0;
        alloc_prd0 = '0;
        alloc_prd1 = '0;
        next_mask  = free_mask;

        if (alloc_req0) begin
            for (int i = REG_COUNT; i < PHYS_REG_COUNT; i++) begin
                if (!alloc_gnt0 && next_mask[i]) begin
                    alloc_gnt0 = 1'b1;
                    alloc_prd0 = phys_reg_t'(i);
                    next_mask[i] = 1'b0;
                end
            end
        end

        if (alloc_req1) begin
            for (int i = REG_COUNT; i < PHYS_REG_COUNT; i++) begin
                if (!alloc_gnt1 && next_mask[i]) begin
                    alloc_gnt1 = 1'b1;
                    alloc_prd1 = phys_reg_t'(i);
                    next_mask[i] = 1'b0;
                end
            end
        end

        free_mask_state = free_mask;
        free_count = '0;
        for (int i = 0; i < PHYS_REG_COUNT; i++)
            free_count = free_count + free_mask[i];
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            free_mask <= '0;
            for (int i = REG_COUNT; i < PHYS_REG_COUNT; i++)
                free_mask[i] <= 1'b1;
        end else if (recover) begin
            free_mask <= recover_free_mask;
        end else begin
            if (alloc_accept)
                free_mask <= next_mask;
            else
                free_mask <= free_mask;

            if (free_valid0 && (free_prd0 >= REG_COUNT))
                free_mask[free_prd0] <= 1'b1;
            if (free_valid1 && (free_prd1 >= REG_COUNT))
                free_mask[free_prd1] <= 1'b1;
        end
    end

endmodule
