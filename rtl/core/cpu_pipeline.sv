module cpu_pipeline
    import riscv_pkg::*;
(
    input  logic  clk,
    input  logic  rst_n,

    input  word_t instruction,
    output word_t imem_addr,

    input  word_t dmem_rdata,
    output word_t dmem_addr,
    output word_t dmem_wdata,
    output logic [3:0] dmem_wstrb,
    output logic dmem_we,
    output logic dmem_re
);

    // ------------------------------------------------------------
    // IF stage
    // ------------------------------------------------------------
    word_t pc_if;
    word_t pc_next_if;
    logic  load_use_stall;
    logic  control_flush;
    word_t control_target_ex;
    if_id_t if_id_d, if_id_q;

    assign imem_addr = pc_if;

    always_comb begin
        if (control_flush)
            pc_next_if = control_target_ex;
        else if (load_use_stall)
            pc_next_if = pc_if;
        else
            pc_next_if = pc_if + 32'd4;
    end

    pc_unit u_pc (
        .clk     (clk),
        .rst_n   (rst_n),
        .next_pc (pc_next_if),
        .pc      (pc_if)
    );

    always_comb begin
        if_id_d             = '0;
        if_id_d.valid       = rst_n;
        if_id_d.pc          = pc_if;
        if_id_d.instruction = instruction;
    end

    if_id_reg u_if_id (
        .clk   (clk),
        .rst_n (rst_n),
        .stall (load_use_stall),
        .flush (control_flush),
        .d     (if_id_d),
        .q     (if_id_q)
    );

    // ------------------------------------------------------------
    // ID stage
    // ------------------------------------------------------------
    opcode_t   opcode_id;
    reg_addr_t rd_id, rs1_id, rs2_id;
    logic [2:0] funct3_id;
    logic [6:0] funct7_id;

    word_t rs1_data_id, rs2_data_id;
    word_t immediate_id;

    logic reg_write_id, mem_read_id, mem_write_id;
    logic branch_id, jump_id, jalr_id;
    logic illegal_instr_id;
    logic uses_rs1_id, uses_rs2_id;

    alu_op_t    alu_op_id;
    imm_type_t  imm_type_id;
    op_a_sel_t  op_a_sel_id;
    op_b_sel_t  op_b_sel_id;
    wb_sel_t    wb_sel_id;
    branch_op_t branch_op_id;

    id_ex_t id_ex_d, id_ex_q;

    always_comb begin
        uses_rs1_id = 1'b0;
        uses_rs2_id = 1'b0;

        case (opcode_id)
            OPCODE_OP: begin
                uses_rs1_id = 1'b1;
                uses_rs2_id = 1'b1;
            end
            OPCODE_OP_IMM,
            OPCODE_LOAD,
            OPCODE_JALR: begin
                uses_rs1_id = 1'b1;
            end
            OPCODE_STORE,
            OPCODE_BRANCH: begin
                uses_rs1_id = 1'b1;
                uses_rs2_id = 1'b1;
            end
            default: begin
                uses_rs1_id = 1'b0;
                uses_rs2_id = 1'b0;
            end
        endcase
    end

    decoder u_decoder (
        .instruction (if_id_q.instruction),
        .opcode      (opcode_id),
        .rd          (rd_id),
        .funct3      (funct3_id),
        .rs1         (rs1_id),
        .rs2         (rs2_id),
        .funct7      (funct7_id)
    );

    control_unit u_control (
        .opcode        (opcode_id),
        .funct3        (funct3_id),
        .funct7        (funct7_id),
        .reg_write     (reg_write_id),
        .mem_read      (mem_read_id),
        .mem_write     (mem_write_id),
        .branch        (branch_id),
        .jump          (jump_id),
        .jalr          (jalr_id),
        .alu_op        (alu_op_id),
        .imm_type      (imm_type_id),
        .op_a_sel      (op_a_sel_id),
        .op_b_sel      (op_b_sel_id),
        .wb_sel        (wb_sel_id),
        .branch_op     (branch_op_id),
        .illegal_instr (illegal_instr_id)
    );

    hazard_detection_unit u_hazard (
        .id_ex_valid     (id_ex_q.valid),
        .id_ex_mem_read  (id_ex_q.mem_read),
        .id_ex_rd        (id_ex_q.rd),
        .if_id_valid     (if_id_q.valid),
        .if_id_rs1       (rs1_id),
        .if_id_rs2       (rs2_id),
        .if_id_uses_rs1  (uses_rs1_id),
        .if_id_uses_rs2  (uses_rs2_id),
        .load_use_stall  (load_use_stall)
    );

    immediate_gen u_imm (
        .instruction (if_id_q.instruction),
        .imm_type    (imm_type_id),
        .immediate   (immediate_id)
    );

    // WB feeds the architectural register file while ID reads it.
    word_t wb_data;
    mem_wb_t mem_wb_d, mem_wb_q;

    register_file u_regfile (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1_id),
        .rs2_addr (rs2_id),
        .rs1_data (rs1_data_id),
        .rs2_data (rs2_data_id),
        .rd_we    (mem_wb_q.valid && mem_wb_q.reg_write),
        .rd_addr  (mem_wb_q.rd),
        .rd_data  (wb_data)
    );

    always_comb begin
        id_ex_d               = '0;
        id_ex_d.valid         = if_id_q.valid;
        id_ex_d.pc            = if_id_q.pc;
        id_ex_d.instruction   = if_id_q.instruction;
        id_ex_d.rs1_data      = rs1_data_id;
        id_ex_d.rs2_data      = rs2_data_id;
        id_ex_d.immediate     = immediate_id;
        id_ex_d.rs1           = rs1_id;
        id_ex_d.rs2           = rs2_id;
        id_ex_d.rd            = rd_id;
        id_ex_d.funct3        = funct3_id;
        id_ex_d.alu_op        = alu_op_id;
        id_ex_d.op_a_sel      = op_a_sel_id;
        id_ex_d.op_b_sel      = op_b_sel_id;
        id_ex_d.wb_sel        = wb_sel_id;
        id_ex_d.branch_op     = branch_op_id;
        id_ex_d.reg_write     = reg_write_id;
        id_ex_d.mem_read      = mem_read_id;
        id_ex_d.mem_write     = mem_write_id;
        id_ex_d.branch        = branch_id;
        id_ex_d.jump          = jump_id;
        id_ex_d.jalr          = jalr_id;
        id_ex_d.illegal_instr = illegal_instr_id;
    end

    id_ex_reg u_id_ex (
        .clk   (clk),
        .rst_n (rst_n),
        .stall (1'b0),
        .flush (load_use_stall || control_flush),
        .d     (id_ex_d),
        .q     (id_ex_q)
    );

    // ------------------------------------------------------------
    // EX stage
    // ------------------------------------------------------------
    word_t forwarded_rs1_ex;
    word_t forwarded_rs2_ex;
    word_t alu_operand_a_ex;
    word_t alu_operand_b_ex;
    word_t alu_result_ex;
    word_t branch_target_ex;
    word_t jalr_target_ex;
    logic  branch_taken_ex;
    logic  take_branch_ex;
    logic  take_jump_ex;
    logic [1:0] forward_a_ex;
    logic [1:0] forward_b_ex;
    ex_mem_t ex_mem_d, ex_mem_q;

    forwarding_unit u_forward (
        .id_ex_rs1        (id_ex_q.rs1),
        .id_ex_rs2        (id_ex_q.rs2),
        .ex_mem_reg_write (ex_mem_q.valid && ex_mem_q.reg_write),
        .ex_mem_mem_read  (ex_mem_q.mem_read),
        .ex_mem_rd        (ex_mem_q.rd),
        .mem_wb_reg_write (mem_wb_q.valid && mem_wb_q.reg_write),
        .mem_wb_rd        (mem_wb_q.rd),
        .forward_a        (forward_a_ex),
        .forward_b        (forward_b_ex)
    );

    always_comb begin
        case (forward_a_ex)
            2'b10: forwarded_rs1_ex = ex_mem_q.alu_result;
            2'b01: forwarded_rs1_ex = wb_data;
            default: forwarded_rs1_ex = id_ex_q.rs1_data;
        endcase

        case (forward_b_ex)
            2'b10: forwarded_rs2_ex = ex_mem_q.alu_result;
            2'b01: forwarded_rs2_ex = wb_data;
            default: forwarded_rs2_ex = id_ex_q.rs2_data;
        endcase

        case (id_ex_q.op_a_sel)
            OP_A_RS1:  alu_operand_a_ex = forwarded_rs1_ex;
            OP_A_PC:   alu_operand_a_ex = id_ex_q.pc;
            OP_A_ZERO: alu_operand_a_ex = '0;
            default:   alu_operand_a_ex = '0;
        endcase

        case (id_ex_q.op_b_sel)
            OP_B_RS2: alu_operand_b_ex = forwarded_rs2_ex;
            OP_B_IMM: alu_operand_b_ex = id_ex_q.immediate;
            default:  alu_operand_b_ex = '0;
        endcase
    end

    branch_unit u_branch_ex (
        .rs1_data     (forwarded_rs1_ex),
        .rs2_data     (forwarded_rs2_ex),
        .branch_op    (id_ex_q.branch_op),
        .branch_taken (branch_taken_ex)
    );

    assign branch_target_ex = id_ex_q.pc + id_ex_q.immediate;
    assign jalr_target_ex   = (forwarded_rs1_ex + id_ex_q.immediate) & 32'hFFFF_FFFE;

    assign take_branch_ex = id_ex_q.valid &&
                            id_ex_q.branch &&
                            branch_taken_ex &&
                            !id_ex_q.illegal_instr;

    assign take_jump_ex = id_ex_q.valid &&
                          id_ex_q.jump &&
                          !id_ex_q.illegal_instr;

    assign control_flush = take_branch_ex || take_jump_ex;

    always_comb begin
        if (id_ex_q.jalr)
            control_target_ex = jalr_target_ex;
        else
            control_target_ex = branch_target_ex;
    end

    alu u_alu (
        .operand_a (alu_operand_a_ex),
        .operand_b (alu_operand_b_ex),
        .alu_op    (id_ex_q.alu_op),
        .result    (alu_result_ex)
    );

    always_comb begin
        ex_mem_d            = '0;
        ex_mem_d.valid       = id_ex_q.valid;
        ex_mem_d.pc          = id_ex_q.pc;
        ex_mem_d.instruction = id_ex_q.instruction;
        ex_mem_d.alu_result = alu_result_ex;
        ex_mem_d.rs2_data   = forwarded_rs2_ex;
        ex_mem_d.pc_plus4   = id_ex_q.pc + 32'd4;
        ex_mem_d.rd         = id_ex_q.rd;
        ex_mem_d.funct3     = id_ex_q.funct3;
        ex_mem_d.wb_sel     = id_ex_q.wb_sel;
        ex_mem_d.reg_write  = id_ex_q.reg_write && !id_ex_q.illegal_instr;
        ex_mem_d.mem_read   = id_ex_q.mem_read   && !id_ex_q.illegal_instr;
        ex_mem_d.mem_write  = id_ex_q.mem_write  && !id_ex_q.illegal_instr;
    end

    ex_mem_reg u_ex_mem (
        .clk   (clk),
        .rst_n (rst_n),
        .stall (1'b0),
        .flush (1'b0),
        .d     (ex_mem_d),
        .q     (ex_mem_q)
    );

    // ------------------------------------------------------------
    // MEM stage
    // ------------------------------------------------------------
    word_t load_data_mem;
    logic illegal_mem_op_mem;
    logic misaligned_access_mem;

    assign dmem_addr = ex_mem_q.alu_result;

    load_store_unit u_lsu (
        .is_load           (ex_mem_q.valid && ex_mem_q.mem_read),
        .is_store          (ex_mem_q.valid && ex_mem_q.mem_write),
        .funct3            (ex_mem_q.funct3),
        .addr_offset       (ex_mem_q.alu_result[1:0]),
        .rs2_data          (ex_mem_q.rs2_data),
        .mem_rdata         (dmem_rdata),
        .load_data         (load_data_mem),
        .mem_wdata         (dmem_wdata),
        .mem_wstrb         (dmem_wstrb),
        .illegal_mem_op    (illegal_mem_op_mem),
        .misaligned_access (misaligned_access_mem)
    );

    assign dmem_we = ex_mem_q.valid &&
                     ex_mem_q.mem_write &&
                     !illegal_mem_op_mem &&
                     !misaligned_access_mem;

    assign dmem_re = ex_mem_q.valid &&
                     ex_mem_q.mem_read &&
                     !illegal_mem_op_mem &&
                     !misaligned_access_mem;

    always_comb begin
        mem_wb_d             = '0;
        mem_wb_d.valid       = ex_mem_q.valid;
        mem_wb_d.pc          = ex_mem_q.pc;
        mem_wb_d.instruction = ex_mem_q.instruction;
        mem_wb_d.alu_result  = ex_mem_q.alu_result;
        mem_wb_d.load_data  = load_data_mem;
        mem_wb_d.pc_plus4   = ex_mem_q.pc_plus4;
        mem_wb_d.rd         = ex_mem_q.rd;
        mem_wb_d.wb_sel     = ex_mem_q.wb_sel;
        mem_wb_d.reg_write  = ex_mem_q.reg_write &&
                              !illegal_mem_op_mem &&
                              !misaligned_access_mem;

        mem_wb_d.mem_write = dmem_we;
        mem_wb_d.mem_addr  = dmem_addr;
        mem_wb_d.mem_wdata = dmem_wdata;
        mem_wb_d.mem_wstrb = dmem_wstrb;
    end

    mem_wb_reg u_mem_wb (
        .clk   (clk),
        .rst_n (rst_n),
        .stall (1'b0),
        .flush (1'b0),
        .d     (mem_wb_d),
        .q     (mem_wb_q)
    );

    // ------------------------------------------------------------
    // WB stage
    // ------------------------------------------------------------
    writeback_mux u_wb (
        .wb_sel     (mem_wb_q.wb_sel),
        .alu_result (mem_wb_q.alu_result),
        .load_data  (mem_wb_q.load_data),
        .pc_plus4   (mem_wb_q.pc_plus4),
        .wb_data    (wb_data)
    );

endmodule
