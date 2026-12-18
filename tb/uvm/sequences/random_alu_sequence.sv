class random_alu_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(random_alu_sequence)

    localparam int PROGRAM_WORDS = 48;
    localparam int SEED_REGS     = 8;
    localparam int RANDOM_OPS    = 28;

    function new(string name = "random_alu_sequence");
        super.new(name);
    endfunction

    function automatic riscv_pkg::word_t encode_r(
        logic [6:0] funct7,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd
    );
        return {funct7, rs2, rs1, funct3, 5'b0, 7'b0} |
               {25'b0, rd, 7'b0110011};
    endfunction

    function automatic riscv_pkg::word_t encode_i(
        logic [11:0] imm12,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd
    );
        return {imm12, rs1, funct3, rd, 7'b0010011};
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:PROGRAM_WORDS-1];

        riscv_pkg::reg_addr_t rd;
        riscv_pkg::reg_addr_t rs1;
        riscv_pkg::reg_addr_t rs2;
        riscv_pkg::reg_addr_t prev_rd;

        int op_sel;
        int imm_val;
        int shamt;

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        // Give the random program non-zero architectural state to work with.
        for (int i = 0; i < SEED_REGS; i++) begin
            imm_val = $urandom_range(1, 127);
            instr_image[i] = encode_i(
                imm_val[11:0],
                5'd0,
                3'b000,
                riscv_pkg::reg_addr_t'(i + 1)
            ); // ADDI x(i+1), x0, random positive immediate
        end

        prev_rd = 5'd8;

        for (int i = 0; i < RANDOM_OPS; i++) begin
            int idx;

            idx = SEED_REGS + i;
            rd  = riscv_pkg::reg_addr_t'($urandom_range(1, 15));

            // Every other instruction consumes the previous result, creating
            // frequent RAW dependencies that stress forwarding.
            if ((i % 2) == 0)
                rs1 = prev_rd;
            else
                rs1 = riscv_pkg::reg_addr_t'($urandom_range(1, 15));

            rs2    = riscv_pkg::reg_addr_t'($urandom_range(1, 15));
            op_sel = $urandom_range(0, 17);
            imm_val = $urandom_range(0, 255);
            shamt   = $urandom_range(0, 31);

            case (op_sel)
                0:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b000, rd); // ADD
                1:  instr_image[idx] = encode_r(7'b0100000, rs2, rs1, 3'b000, rd); // SUB
                2:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b001, rd); // SLL
                3:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b010, rd); // SLT
                4:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b011, rd); // SLTU
                5:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b100, rd); // XOR
                6:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b101, rd); // SRL
                7:  instr_image[idx] = encode_r(7'b0100000, rs2, rs1, 3'b101, rd); // SRA
                8:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b110, rd); // OR
                9:  instr_image[idx] = encode_r(7'b0000000, rs2, rs1, 3'b111, rd); // AND

                10: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b000, rd);    // ADDI
                11: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b010, rd);    // SLTI
                12: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b011, rd);    // SLTIU
                13: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b100, rd);    // XORI
                14: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b110, rd);    // ORI
                15: instr_image[idx] = encode_i(imm_val[11:0], rs1, 3'b111, rd);    // ANDI
                16: instr_image[idx] = encode_i({7'b0000000, shamt[4:0]}, rs1, 3'b001, rd); // SLLI
                17: begin
                    if ($urandom_range(0, 1))
                        instr_image[idx] = encode_i({7'b0100000, shamt[4:0]}, rs1, 3'b101, rd); // SRAI
                    else
                        instr_image[idx] = encode_i({7'b0000000, shamt[4:0]}, rs1, 3'b101, rd); // SRLI
                end
            endcase

            prev_rd = rd;
        end

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
