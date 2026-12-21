module physical_register_file
    import riscv_pkg::*;
(
    input  logic      clk,
    input  logic      rst_n,

    input  phys_reg_t raddr0,
    input  phys_reg_t raddr1,
    input  phys_reg_t raddr2,
    input  phys_reg_t raddr3,
    output word_t     rdata0,
    output word_t     rdata1,
    output word_t     rdata2,
    output word_t     rdata3,
    output logic      rready0,
    output logic      rready1,
    output logic      rready2,
    output logic      rready3,

    input  logic      alloc_valid0,
    input  phys_reg_t alloc_prd0,
    input  logic      alloc_valid1,
    input  phys_reg_t alloc_prd1,

    input  logic      wb_valid0,
    input  phys_reg_t wb_prd0,
    input  word_t     wb_data0,
    input  logic      wb_valid1,
    input  phys_reg_t wb_prd1,
    input  word_t     wb_data1,

    output logic      ready_state [0:PHYS_REG_COUNT-1],
    output word_t     data_state  [0:PHYS_REG_COUNT-1]
);

    word_t regs [0:PHYS_REG_COUNT-1];
    logic  ready[0:PHYS_REG_COUNT-1];

    assign rdata0  = (raddr0 == '0) ? '0 : regs[raddr0];
    assign rdata1  = (raddr1 == '0) ? '0 : regs[raddr1];
    assign rdata2  = (raddr2 == '0) ? '0 : regs[raddr2];
    assign rdata3  = (raddr3 == '0) ? '0 : regs[raddr3];

    assign rready0 = (raddr0 == '0) ? 1'b1 : ready[raddr0];
    assign rready1 = (raddr1 == '0) ? 1'b1 : ready[raddr1];
    assign rready2 = (raddr2 == '0) ? 1'b1 : ready[raddr2];
    assign rready3 = (raddr3 == '0) ? 1'b1 : ready[raddr3];

    always_comb begin
        for (int i = 0; i < PHYS_REG_COUNT; i++) begin
            ready_state[i] = (i == 0) ? 1'b1 : ready[i];
            data_state[i]  = (i == 0) ? '0 : regs[i];
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < PHYS_REG_COUNT; i++) begin
                regs[i]  <= '0;
                ready[i] <= (i < REG_COUNT);
            end
        end else begin
            if (alloc_valid0 && (alloc_prd0 != '0))
                ready[alloc_prd0] <= 1'b0;
            if (alloc_valid1 && (alloc_prd1 != '0))
                ready[alloc_prd1] <= 1'b0;

            if (wb_valid0 && (wb_prd0 != '0)) begin
                regs[wb_prd0]  <= wb_data0;
                ready[wb_prd0] <= 1'b1;
            end

            if (wb_valid1 && (wb_prd1 != '0)) begin
                regs[wb_prd1]  <= wb_data1;
                ready[wb_prd1] <= 1'b1;
            end

            regs[0]  <= '0;
            ready[0] <= 1'b1;
        end
    end

endmodule
