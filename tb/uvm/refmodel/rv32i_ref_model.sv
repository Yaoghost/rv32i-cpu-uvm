class rv32i_ref_model extends uvm_component;

    `uvm_component_utils(rv32i_ref_model)

    // Two independent analysis inputs use named callbacks.
    uvm_analysis_imp_retire  #(retire_item, rv32i_ref_model) retire_imp;
    uvm_analysis_imp_program #(imem_item,   rv32i_ref_model) program_imp;

    // Expected architectural result is published here for the scoreboard.
    uvm_analysis_port #(retire_item) expected_ap;

    riscv_pkg::word_t regs [0:31];
    logic [7:0]       memory [riscv_pkg::word_t];

    // Independent instruction-stream state.
    riscv_pkg::word_t program_image [riscv_pkg::word_t];
    riscv_pkg::word_t expected_pc;

    function new(string name = "rv32i_ref_model", uvm_component parent = null);
        super.new(name, parent);
        retire_imp  = new("retire_imp", this);
        program_imp = new("program_imp", this);
        expected_ap = new("expected_ap", this);

        expected_pc = 32'h0000_0000;

        foreach (regs[i])
            regs[i] = '0;
    endfunction

    // The IMEM stimulus path calls this through program_imp. The model
    // learns the program independently of DUT retirement.
    function void write_program(imem_item item);
        program_image[item.address] = item.instruction;
    endfunction

    // The retire monitor calls this through retire_imp. The actual
    // transaction acts only as the trigger/actual side of the comparison;
    // the expected PC and instruction come from model-owned state.
    function void write_retire(retire_item actual);
        retire_item expected;

        riscv_pkg::word_t instr;
        riscv_pkg::word_t pc;
        riscv_pkg::word_t imm_i;
        riscv_pkg::word_t imm_s;
        riscv_pkg::word_t imm_b;
        riscv_pkg::word_t imm_u;
        riscv_pkg::word_t imm_j;
        riscv_pkg::word_t rs1_val;
        riscv_pkg::word_t rs2_val;
        riscv_pkg::word_t addr;
        riscv_pkg::word_t aligned_addr;
        riscv_pkg::word_t raw_word;
        riscv_pkg::word_t next_pc;
        logic             branch_taken;

        riscv_pkg::reg_addr_t rs1;
        riscv_pkg::reg_addr_t rs2;
        riscv_pkg::reg_addr_t rd;

        logic [6:0] opcode;
        logic [2:0] funct3;
        logic [6:0] funct7;

        expected = retire_item::type_id::create("expected");

        pc = expected_pc;

        // The IMEM driver defines unmapped instruction addresses as NOPs,
        // so the reference model mirrors that stimulus-side memory rule.
        if (program_image.exists(pc))
            instr = program_image[pc];
        else
            instr = 32'h00000013;

        opcode = instr[6:0];
        rd     = instr[11:7];
        funct3 = instr[14:12];
        rs1    = instr[19:15];
        rs2    = instr[24:20];
        funct7 = instr[31:25];

        rs1_val = regs[rs1];
        rs2_val = regs[rs2];

        next_pc      = pc + 32'd4;
        branch_taken = 1'b0;

        imm_i = {{20{instr[31]}}, instr[31:20]};
        imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
        imm_b = {{19{instr[31]}}, instr[31], instr[7],
                 instr[30:25], instr[11:8], 1'b0};
        imm_u = {instr[31:12], 12'b0};
        imm_j = {{11{instr[31]}}, instr[31], instr[19:12],
                 instr[20], instr[30:21], 1'b0};

        expected.pc          = pc;
        expected.instruction = instr;
        expected.rd_we       = 1'b0;
        expected.rd          = rd;
        expected.rd_data     = '0;
        expected.mem_we      = 1'b0;
        expected.mem_addr    = '0;
        expected.mem_wdata   = '0;
        expected.mem_wstrb   = '0;

        case (opcode)

            OPCODE_OP: begin
                expected.rd_we = (rd != 5'd0);

                case (funct3)
                    3'b000:
                        expected.rd_data =
                            funct7[5] ? (rs1_val - rs2_val)
                                     : (rs1_val + rs2_val);
                    3'b001:
                        expected.rd_data = rs1_val << rs2_val[4:0];
                    3'b010:
                        expected.rd_data =
                            ($signed(rs1_val) < $signed(rs2_val)) ? 32'd1 : 32'd0;
                    3'b011:
                        expected.rd_data = (rs1_val < rs2_val) ? 32'd1 : 32'd0;
                    3'b100:
                        expected.rd_data = rs1_val ^ rs2_val;
                    3'b101:
                        expected.rd_data =
                            funct7[5] ? $signed(rs1_val) >>> rs2_val[4:0]
                                     : rs1_val >> rs2_val[4:0];
                    3'b110:
                        expected.rd_data = rs1_val | rs2_val;
                    3'b111:
                        expected.rd_data = rs1_val & rs2_val;
                    default:
                        expected.rd_we = 1'b0;
                endcase
            end

            OPCODE_OP_IMM: begin
                expected.rd_we = (rd != 5'd0);

                case (funct3)
                    3'b000:
                        expected.rd_data = rs1_val + imm_i;
                    3'b010:
                        expected.rd_data =
                            ($signed(rs1_val) < $signed(imm_i)) ? 32'd1 : 32'd0;
                    3'b011:
                        expected.rd_data = (rs1_val < imm_i) ? 32'd1 : 32'd0;
                    3'b100:
                        expected.rd_data = rs1_val ^ imm_i;
                    3'b110:
                        expected.rd_data = rs1_val | imm_i;
                    3'b111:
                        expected.rd_data = rs1_val & imm_i;
                    3'b001:
                        expected.rd_data = rs1_val << instr[24:20];
                    3'b101:
                        expected.rd_data =
                            instr[30] ? $signed(rs1_val) >>> instr[24:20]
                                      : rs1_val >> instr[24:20];
                    default:
                        expected.rd_we = 1'b0;
                endcase
            end

            OPCODE_LUI: begin
                expected.rd_we   = (rd != 5'd0);
                expected.rd_data = imm_u;
            end

            OPCODE_AUIPC: begin
                expected.rd_we   = (rd != 5'd0);
                expected.rd_data = pc + imm_u;
            end

            OPCODE_JAL: begin
                expected.rd_we   = (rd != 5'd0);
                expected.rd_data = pc + 32'd4;
                next_pc          = pc + imm_j;
            end

            OPCODE_JALR: begin
                expected.rd_we   = (rd != 5'd0);
                expected.rd_data = pc + 32'd4;
                next_pc          = (rs1_val + imm_i) & 32'hFFFF_FFFE;
            end

            OPCODE_BRANCH: begin
                case (funct3)
                    3'b000: branch_taken = (rs1_val == rs2_val);                    // BEQ
                    3'b001: branch_taken = (rs1_val != rs2_val);                    // BNE
                    3'b100: branch_taken = ($signed(rs1_val) <  $signed(rs2_val));  // BLT
                    3'b101: branch_taken = ($signed(rs1_val) >= $signed(rs2_val));  // BGE
                    3'b110: branch_taken = (rs1_val <  rs2_val);                    // BLTU
                    3'b111: branch_taken = (rs1_val >= rs2_val);                    // BGEU
                    default: branch_taken = 1'b0;
                endcase

                if (branch_taken)
                    next_pc = pc + imm_b;
            end

            OPCODE_STORE: begin
                addr         = rs1_val + imm_s;
                aligned_addr = {addr[31:2], 2'b00};

                expected.mem_we    = 1'b1;
                expected.mem_addr  = addr;

                case (funct3)
                    3'b000: begin // SB
                        expected.mem_wstrb = 4'b0001 << addr[1:0];
                        expected.mem_wdata = rs2_val << (8 * addr[1:0]);
                    end
                    3'b001: begin // SH
                        expected.mem_wstrb = 4'b0011 << addr[1:0];
                        expected.mem_wdata = rs2_val << (8 * addr[1:0]);
                    end
                    3'b010: begin // SW
                        expected.mem_wstrb = 4'b1111;
                        expected.mem_wdata = rs2_val;
                    end
                    default: begin
                        expected.mem_we    = 1'b0;
                        expected.mem_wstrb = '0;
                    end
                endcase

                if (expected.mem_we) begin
                    if (expected.mem_wstrb[0])
                        memory[aligned_addr + 0] = expected.mem_wdata[7:0];
                    if (expected.mem_wstrb[1])
                        memory[aligned_addr + 1] = expected.mem_wdata[15:8];
                    if (expected.mem_wstrb[2])
                        memory[aligned_addr + 2] = expected.mem_wdata[23:16];
                    if (expected.mem_wstrb[3])
                        memory[aligned_addr + 3] = expected.mem_wdata[31:24];
                end
            end

            OPCODE_LOAD: begin
                addr         = rs1_val + imm_i;
                aligned_addr = {addr[31:2], 2'b00};

                raw_word = {
                    memory.exists(aligned_addr + 3) ? memory[aligned_addr + 3] : 8'h00,
                    memory.exists(aligned_addr + 2) ? memory[aligned_addr + 2] : 8'h00,
                    memory.exists(aligned_addr + 1) ? memory[aligned_addr + 1] : 8'h00,
                    memory.exists(aligned_addr + 0) ? memory[aligned_addr + 0] : 8'h00
                };

                expected.rd_we = (rd != 5'd0);

                case (funct3)
                    3'b000: begin // LB
                        case (addr[1:0])
                            2'd0: expected.rd_data = {{24{raw_word[7]}},  raw_word[7:0]};
                            2'd1: expected.rd_data = {{24{raw_word[15]}}, raw_word[15:8]};
                            2'd2: expected.rd_data = {{24{raw_word[23]}}, raw_word[23:16]};
                            2'd3: expected.rd_data = {{24{raw_word[31]}}, raw_word[31:24]};
                        endcase
                    end
                    3'b001: begin // LH
                        expected.rd_data =
                            addr[1] ? {{16{raw_word[31]}}, raw_word[31:16]}
                                    : {{16{raw_word[15]}}, raw_word[15:0]};
                    end
                    3'b010:
                        expected.rd_data = raw_word;
                    3'b100: begin // LBU
                        case (addr[1:0])
                            2'd0: expected.rd_data = {24'd0, raw_word[7:0]};
                            2'd1: expected.rd_data = {24'd0, raw_word[15:8]};
                            2'd2: expected.rd_data = {24'd0, raw_word[23:16]};
                            2'd3: expected.rd_data = {24'd0, raw_word[31:24]};
                        endcase
                    end
                    3'b101:
                        expected.rd_data =
                            addr[1] ? {16'd0, raw_word[31:16]}
                                    : {16'd0, raw_word[15:0]};
                    default:
                        expected.rd_we = 1'b0;
                endcase
            end

            default: begin
                // FENCE and other instructions with no modeled architectural
                // register/memory side effect fall through here.
            end
        endcase

        // Architectural x0 is always zero.
        if (expected.rd_we)
            regs[expected.rd] = expected.rd_data;

        regs[0] = '0;

        // Advance the model's own architectural instruction stream only
        // after the expected effects of the current instruction are known.
        expected_pc = next_pc;

        expected_ap.write(expected);
    endfunction

endclass
