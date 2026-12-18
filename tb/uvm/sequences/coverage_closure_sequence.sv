class coverage_closure_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(coverage_closure_sequence)

    function new(string name = "coverage_closure_sequence");
        super.new(name);
    endfunction

    function automatic riscv_pkg::word_t encode_r(
        logic [6:0] funct7,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd
    );
        return {funct7, rs2, rs1, funct3, rd, 7'b0110011};
    endfunction

    function automatic riscv_pkg::word_t encode_i(
        logic [11:0] imm12,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd,
        logic [6:0] opcode
    );
        return {imm12, rs1, funct3, rd, opcode};
    endfunction

    function automatic riscv_pkg::word_t encode_s(
        logic [11:0] imm12,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3
    );
        return {imm12[11:5], rs2, rs1, funct3, imm12[4:0], 7'b0100011};
    endfunction

    function automatic riscv_pkg::word_t encode_u(
        logic [19:0] imm20,
        riscv_pkg::reg_addr_t rd,
        logic [6:0] opcode
    );
        return {imm20, rd, opcode};
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:47];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        // Seed values: x1=-1 gives all ones; x2=3 supplies shift/comparison data.
        instr_image[0] = encode_i(12'hFFF, 5'd0, 3'b000, 5'd1, 7'b0010011); // addi x1,x0,-1
        instr_image[1] = encode_i(12'd3,   5'd0, 3'b000, 5'd2, 7'b0010011); // addi x2,x0,3

        // Complete OP coverage, including SRA which is not guaranteed elsewhere.
        instr_image[2]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3);  // add
        instr_image[3]  = encode_r(7'b0100000, 5'd2, 5'd1, 3'b000, 5'd4);  // sub
        instr_image[4]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b001, 5'd5);  // sll
        instr_image[5]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b010, 5'd6);  // slt
        instr_image[6]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b011, 5'd7);  // sltu
        instr_image[7]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b100, 5'd8);  // xor
        instr_image[8]  = encode_r(7'b0000000, 5'd2, 5'd1, 3'b101, 5'd9);  // srl
        instr_image[9]  = encode_r(7'b0100000, 5'd2, 5'd1, 3'b101, 5'd10); // sra
        instr_image[10] = encode_r(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd11); // or
        instr_image[11] = encode_r(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd12); // and

        // Complete OP-IMM coverage.
        instr_image[12] = encode_i(12'd5,   5'd2, 3'b000, 5'd13, 7'b0010011); // addi
        instr_image[13] = encode_i(12'hFFF, 5'd2, 3'b010, 5'd14, 7'b0010011); // slti x14,x2,-1
        instr_image[14] = encode_i(12'hFFF, 5'd2, 3'b011, 5'd15, 7'b0010011); // sltiu
        instr_image[15] = encode_i(12'h055, 5'd1, 3'b100, 5'd16, 7'b0010011); // xori
        instr_image[16] = encode_i(12'h055, 5'd1, 3'b110, 5'd17, 7'b0010011); // ori
        instr_image[17] = encode_i(12'h055, 5'd1, 3'b111, 5'd18, 7'b0010011); // andi
        instr_image[18] = encode_i({7'b0000000,5'd2}, 5'd2, 3'b001, 5'd19, 7'b0010011); // slli
        instr_image[19] = encode_i({7'b0000000,5'd1}, 5'd1, 3'b101, 5'd20, 7'b0010011); // srli
        instr_image[20] = encode_i({7'b0100000,5'd1}, 5'd1, 3'b101, 5'd21, 7'b0010011); // srai

        // U-type instructions.
        instr_image[21] = encode_u(20'h12345, 5'd22, 7'b0110111); // lui   x22,0x12345
        instr_image[22] = encode_u(20'h00001, 5'd23, 7'b0010111); // auipc x23,0x1

        // Store -1 into byte/halfword/word locations, then exercise all load forms.
        // Base addresses are aligned and separated to avoid overlap ambiguity.
        instr_image[23] = encode_s(12'd64, 5'd1, 5'd0, 3'b000); // sb x1,64(x0)
        instr_image[24] = encode_s(12'd68, 5'd1, 5'd0, 3'b001); // sh x1,68(x0)
        instr_image[25] = encode_s(12'd72, 5'd1, 5'd0, 3'b010); // sw x1,72(x0)

        instr_image[26] = encode_i(12'd64, 5'd0, 3'b000, 5'd24, 7'b0000011); // lb
        instr_image[27] = encode_i(12'd68, 5'd0, 3'b001, 5'd25, 7'b0000011); // lh
        instr_image[28] = encode_i(12'd72, 5'd0, 3'b010, 5'd26, 7'b0000011); // lw
        instr_image[29] = encode_i(12'd64, 5'd0, 3'b100, 5'd27, 7'b0000011); // lbu
        instr_image[30] = encode_i(12'd68, 5'd0, 3'b101, 5'd28, 7'b0000011); // lhu

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
