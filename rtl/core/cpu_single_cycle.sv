module cpu_single_cycle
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
    output logic dmem_re,

    output logic illegal_instr_o,
    output logic misaligned_access_o,
    output logic trap_taken_o,
    output word_t mepc_o,
    output word_t mcause_o
);

    word_t pc, next_pc, pc_plus4, branch_jump_target;
    word_t immediate;
    word_t rs1_data, rs2_data;
    word_t alu_operand_a, alu_operand_b, alu_result;
    word_t load_data, wb_data;

    opcode_t opcode;
    reg_addr_t rd, rs1, rs2;
    logic [2:0] funct3;
    logic [6:0] funct7;

    logic reg_write, mem_read, mem_write;
    logic branch, jump, jalr;
    logic branch_taken;
    logic illegal_instr;
    logic illegal_mem_op;
    logic misaligned_access;
    logic ecall;
    logic ebreak;
    logic unsupported_system;
    logic instr_addr_misaligned;
    word_t jalr_target;
    logic trap_taken;
    exception_cause_t trap_cause;
    word_t mepc;
    word_t mcause;
    localparam word_t TRAP_VECTOR = 32'h0000_0100;

    alu_op_t alu_op;
    imm_type_t imm_type;
    op_a_sel_t op_a_sel;
    op_b_sel_t op_b_sel;
    wb_sel_t wb_sel;
    branch_op_t branch_op;

    assign imem_addr = pc;
    assign dmem_addr = alu_result;
    assign dmem_we   = mem_write && !trap_taken;
    assign dmem_re   = mem_read  && !trap_taken;
    assign illegal_instr_o     = illegal_instr || illegal_mem_op || unsupported_system;
    assign misaligned_access_o = misaligned_access;
    assign ecall =
        (opcode == OPCODE_SYSTEM) &&
        (funct3 == 3'b000) &&
        (rs1 == 5'd0) &&
        (rd == 5'd0) &&
        (instruction[31:20] == 12'h000);

    assign ebreak =
        (opcode == OPCODE_SYSTEM) &&
        (funct3 == 3'b000) &&
        (rs1 == 5'd0) &&
        (rd == 5'd0) &&
        (instruction[31:20] == 12'h001);

    assign unsupported_system =
        (opcode == OPCODE_SYSTEM) && !(ecall || ebreak);

    assign jalr_target = (rs1_data + immediate) & 32'hFFFF_FFFE;

    // RV32I without the compressed extension requires 32-bit instruction
    // alignment. Only taken control transfers can introduce a bad PC here.
    assign instr_addr_misaligned =
        (branch && branch_taken && (branch_jump_target[1:0] != 2'b00)) ||
        (jump && !jalr       && (branch_jump_target[1:0] != 2'b00)) ||
        (jump &&  jalr       && (jalr_target[1:0] != 2'b00));

    assign trap_taken_o        = trap_taken;
    assign mepc_o              = mepc;
    assign mcause_o            = mcause;

    always_comb begin
        case (op_a_sel)
            OP_A_RS1:  alu_operand_a = rs1_data;
            OP_A_PC:   alu_operand_a = pc;
            OP_A_ZERO: alu_operand_a = '0;
            default:   alu_operand_a = '0;
        endcase

        case (op_b_sel)
            OP_B_RS2: alu_operand_b = rs2_data;
            OP_B_IMM: alu_operand_b = immediate;
            default:  alu_operand_b = '0;
        endcase
    end

    pc_unit u_pc (
        .clk     (clk),
        .rst_n   (rst_n),
        .next_pc (next_pc),
        .pc      (pc)
    );

    decoder u_decoder (
        .instruction (instruction),
        .opcode      (opcode),
        .rd          (rd),
        .funct3      (funct3),
        .rs1         (rs1),
        .rs2         (rs2),
        .funct7      (funct7)
    );

    control_unit u_control (
        .opcode        (opcode),
        .funct3        (funct3),
        .funct7        (funct7),
        .reg_write     (reg_write),
        .mem_read      (mem_read),
        .mem_write     (mem_write),
        .branch        (branch),
        .jump          (jump),
        .jalr          (jalr),
        .alu_op        (alu_op),
        .imm_type      (imm_type),
        .op_a_sel      (op_a_sel),
        .op_b_sel      (op_b_sel),
        .wb_sel        (wb_sel),
        .branch_op     (branch_op),
        .illegal_instr (illegal_instr)
    );

    immediate_gen u_imm (
        .instruction (instruction),
        .imm_type    (imm_type),
        .immediate   (immediate)
    );

    register_file u_regfile (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1),
        .rs2_addr (rs2),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data),
        .rd_we    (reg_write && !trap_taken),
        .rd_addr  (rd),
        .rd_data  (wb_data)
    );

    alu u_alu (
        .operand_a (alu_operand_a),
        .operand_b (alu_operand_b),
        .alu_op    (alu_op),
        .result    (alu_result)
    );

    branch_unit u_branch (
        .rs1_data     (rs1_data),
        .rs2_data     (rs2_data),
        .branch_op    (branch_op),
        .branch_taken (branch_taken)
    );

    next_pc_logic u_next_pc (
        .pc                 (pc),
        .immediate          (immediate),
        .rs1_data           (rs1_data),
        .branch             (branch),
        .branch_taken       (branch_taken),
        .jump               (jump),
        .jalr               (jalr),
        .trap_taken         (trap_taken),
        .trap_vector        (TRAP_VECTOR),
        .pc_plus4           (pc_plus4),
        .branch_jump_target (branch_jump_target),
        .next_pc            (next_pc)
    );

    load_store_unit u_lsu (
        .is_load        (mem_read),
        .is_store       (mem_write),
        .funct3         (funct3),
        .addr_offset    (alu_result[1:0]),
        .rs2_data       (rs2_data),
        .mem_rdata      (dmem_rdata),
        .load_data      (load_data),
        .mem_wdata      (dmem_wdata),
        .mem_wstrb          (dmem_wstrb),
        .illegal_mem_op     (illegal_mem_op),
        .misaligned_access  (misaligned_access)
    );

    exception_unit u_exception (
        .illegal_instr      (illegal_instr || illegal_mem_op || unsupported_system),
        .misaligned_access  (misaligned_access),
        .is_load            (mem_read),
        .is_store           (mem_write),
        .instr_addr_misaligned (instr_addr_misaligned),
        .ecall               (ecall),
        .ebreak              (ebreak),
        .trap_taken         (trap_taken),
        .trap_cause         (trap_cause)
    );

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            mepc   <= '0;
            mcause <= '0;
        end
        else if (trap_taken) begin
            mepc   <= pc;
            mcause <= {{28{1'b0}}, trap_cause};
        end
    end

    writeback_mux u_wb (
        .wb_sel     (wb_sel),
        .alu_result (alu_result),
        .load_data  (load_data),
        .pc_plus4   (pc_plus4),
        .wb_data    (wb_data)
    );

endmodule
