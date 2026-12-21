class ooo_stress_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(ooo_stress_sequence)

    function new(string name = "ooo_stress_sequence");
        super.new(name);
    endfunction

    function automatic riscv_pkg::word_t enc_r(
        logic [6:0] funct7,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd
    );
        return {funct7, rs2, rs1, funct3, rd, 7'b0110011};
    endfunction

    function automatic riscv_pkg::word_t enc_i(
        logic [11:0] imm,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3,
        riscv_pkg::reg_addr_t rd,
        logic [6:0] opcode
    );
        return {imm, rs1, funct3, rd, opcode};
    endfunction

    function automatic riscv_pkg::word_t enc_s(
        logic [11:0] imm,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3
    );
        return {imm[11:5], rs2, rs1, funct3, imm[4:0], 7'b0100011};
    endfunction

    function automatic riscv_pkg::word_t enc_b(
        logic [12:0] imm,
        riscv_pkg::reg_addr_t rs2,
        riscv_pkg::reg_addr_t rs1,
        logic [2:0] funct3
    );
        return {
            imm[12],
            imm[10:5],
            rs2,
            rs1,
            funct3,
            imm[4:1],
            imm[11],
            7'b1100011
        };
    endfunction

    function automatic riscv_pkg::word_t enc_j(
        logic [20:0] imm,
        riscv_pkg::reg_addr_t rd
    );
        return {
            imm[20],
            imm[10:1],
            imm[11],
            imm[19:12],
            rd,
            7'b1101111
        };
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:63];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        instr_image[0]  = enc_i(12'd5,  5'd0, 3'b000, 5'd1,  7'b0010011); // addi x1,x0,5
        instr_image[1]  = enc_i(12'd11, 5'd0, 3'b000, 5'd2,  7'b0010011); // addi x2,x0,11
        instr_image[2]  = enc_r(7'b0000000,5'd2,5'd1,3'b000,5'd3);        // add x3,x1,x2
        instr_image[3]  = enc_i(12'd9,  5'd0, 3'b000, 5'd1,  7'b0010011); // WAW: x1 <- 9
        instr_image[4]  = enc_r(7'b0100000,5'd1,5'd3,3'b000,5'd4);        // sub x4,x3,x1
        instr_image[5]  = enc_r(7'b0000000,5'd3,5'd2,3'b000,5'd5);        // add x5,x2,x3

        instr_image[6]  = enc_i(12'd64, 5'd0, 3'b000, 5'd6,  7'b0010011); // base=64
        instr_image[7]  = enc_s(12'd0,  5'd5,5'd6,3'b010);                // sw x5,0(x6)
        instr_image[8]  = enc_i(12'd0,  5'd6,3'b010,5'd7,7'b0000011);     // lw x7,0(x6)
        instr_image[9]  = enc_r(7'b0000000,5'd4,5'd7,3'b000,5'd8);        // add x8,x7,x4

        instr_image[10] = enc_i(12'd1,  5'd0,3'b000,5'd9,7'b0010011);     // x9=1
        instr_image[11] = enc_r(7'b0000000,5'd2,5'd9,3'b000,5'd10);       // older read of x9
        instr_image[12] = enc_i(12'd7,  5'd0,3'b000,5'd9,7'b0010011);     // WAW x9=7
        instr_image[13] = enc_r(7'b0000000,5'd10,5'd9,3'b000,5'd11);      // new x9 + x10

        // Cold predictor starts not-taken, so this taken BEQ forces recovery.
        instr_image[14] = enc_b(13'd8, 5'd11,5'd11,3'b000);               // beq +8
        instr_image[15] = enc_i(12'd99,5'd0,3'b000,5'd20,7'b0010011);     // wrong path
        instr_image[16] = enc_i(12'd3, 5'd0,3'b000,5'd12,7'b0010011);     // target

        // Cold JAL target also forces a redirect and tests link register.
        instr_image[17] = enc_j(21'd8, 5'd13);                             // jal x13,+8
        instr_image[18] = enc_i(12'd77,5'd0,3'b000,5'd21,7'b0010011);     // wrong path
        instr_image[19] = enc_r(7'b0000000,5'd4,5'd12,3'b000,5'd14);      // add x14,x12,x4

        // JALR target = 96 (word index 24), link goes to x16.
        instr_image[20] = enc_i(12'd96,5'd0,3'b000,5'd15,7'b0010011);
        instr_image[21] = enc_i(12'd0,5'd15,3'b000,5'd16,7'b1100111);      // jalr x16,0(x15)
        instr_image[22] = enc_i(12'd66,5'd0,3'b000,5'd22,7'b0010011);     // wrong path
        instr_image[23] = 32'h00000013;
        instr_image[24] = enc_i(12'd4,5'd0,3'b000,5'd17,7'b0010011);      // JALR target

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
