module rename_table
    import riscv_pkg::*;
(
    input logic clk,
    input logic rst_n,

    input  reg_addr_t rs1_0,
    input  reg_addr_t rs2_0,
    input  reg_addr_t rd_0,
    input  logic      rename_valid0,
    input  logic      rename_write0,
    input  phys_reg_t new_prd0,
    output phys_reg_t prs1_0,
    output phys_reg_t prs2_0,
    output phys_reg_t old_prd0,

    input  reg_addr_t rs1_1,
    input  reg_addr_t rs2_1,
    input  reg_addr_t rd_1,
    input  logic      rename_valid1,
    input  logic      rename_write1,
    input  phys_reg_t new_prd1,
    output phys_reg_t prs1_1,
    output phys_reg_t prs2_1,
    output phys_reg_t old_prd1,

    input  logic      commit_valid0,
    input  reg_addr_t commit_rd0,
    input  phys_reg_t commit_prd0,
    input  logic      commit_valid1,
    input  reg_addr_t commit_rd1,
    input  phys_reg_t commit_prd1,

    input  logic      recover,
    input  phys_reg_t recover_map [0:REG_COUNT-1],

    output phys_reg_t current_map   [0:REG_COUNT-1],
    output phys_reg_t committed_map [0:REG_COUNT-1]
);

    phys_reg_t map [0:REG_COUNT-1];
    phys_reg_t committed [0:REG_COUNT-1];

    always_comb begin
        prs1_0   = map[rs1_0];
        prs2_0   = map[rs2_0];
        old_prd0 = map[rd_0];

        // Lane 1 sees lane 0's rename in the same cycle.
        prs1_1 = (rename_valid0 && rename_write0 && (rd_0 != 5'd0) &&
                  (rs1_1 == rd_0)) ? new_prd0 : map[rs1_1];
        prs2_1 = (rename_valid0 && rename_write0 && (rd_0 != 5'd0) &&
                  (rs2_1 == rd_0)) ? new_prd0 : map[rs2_1];

        old_prd1 = (rename_valid0 && rename_write0 && (rd_0 != 5'd0) &&
                    (rd_1 == rd_0)) ? new_prd0 : map[rd_1];

        for (int i = 0; i < REG_COUNT; i++) begin
            current_map[i]   = map[i];
            committed_map[i] = committed[i];
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < REG_COUNT; i++) begin
                map[i]       <= phys_reg_t'(i);
                committed[i] <= phys_reg_t'(i);
            end
        end else if (recover) begin
            for (int i = 0; i < REG_COUNT; i++)
                map[i] <= recover_map[i];
        end else begin
            if (rename_valid0 && rename_write0 && (rd_0 != 5'd0))
                map[rd_0] <= new_prd0;

            if (rename_valid1 && rename_write1 && (rd_1 != 5'd0))
                map[rd_1] <= new_prd1;

            map[0] <= '0;
        end

        if (rst_n) begin
            if (commit_valid0 && (commit_rd0 != 5'd0))
                committed[commit_rd0] <= commit_prd0;
            if (commit_valid1 && (commit_rd1 != 5'd0))
                committed[commit_rd1] <= commit_prd1;
            committed[0] <= '0;
        end
    end

endmodule
