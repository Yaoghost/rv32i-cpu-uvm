class branch_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(branch_sequence)

    function new(string name = "branch_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:23];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        instr_image[0]  = 32'h00500093; // addi x1,x0,5
        instr_image[1]  = 32'h00500113; // addi x2,x0,5

        instr_image[2]  = 32'h00208463; // beq  x1,x2,+8  -> taken to 0x10
        instr_image[3]  = 32'h06300513; // addi x10,x0,99 (wrong path)
        instr_image[4]  = 32'h00700193; // addi x3,x0,7   (target)

        instr_image[5]  = 32'h00209463; // bne  x1,x2,+8  -> not taken
        instr_image[6]  = 32'h00800213; // addi x4,x0,8   (must retire)

        instr_image[7]  = 32'hFFF00293; // addi x5,x0,-1

        instr_image[8]  = 32'h0012C463; // blt  x5,x1,+8  -> taken
        instr_image[9]  = 32'h04D00593; // addi x11,x0,77 (wrong path)

        instr_image[10] = 32'h0050D463; // bge  x1,x5,+8  -> taken
        instr_image[11] = 32'h04200613; // addi x12,x0,66 (wrong path)

        instr_image[12] = 32'h0012E463; // bltu x5,x1,+8  -> not taken
        instr_image[13] = 32'h00A00313; // addi x6,x0,10  (must retire)

        instr_image[14] = 32'h0012F463; // bgeu x5,x1,+8  -> taken
        instr_image[15] = 32'h03700693; // addi x13,x0,55 (wrong path)
        instr_image[16] = 32'h00B00393; // addi x7,x0,11  (target)

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
