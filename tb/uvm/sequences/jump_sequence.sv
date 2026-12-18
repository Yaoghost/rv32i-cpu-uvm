class jump_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(jump_sequence)

    function new(string name = "jump_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:15];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        instr_image[0] = 32'h008000EF; // jal  x1,+8      -> target 0x08, x1=0x04
        instr_image[1] = 32'h06300513; // addi x10,x0,99  (wrong path)
        instr_image[2] = 32'h01400293; // addi x5,x0,20   (0x14 target address)
        instr_image[3] = 32'h00028167; // jalr x2,0(x5)   -> target 0x14, x2=0x10
        instr_image[4] = 32'h04D00593; // addi x11,x0,77  (wrong path)
        instr_image[5] = 32'h00700193; // addi x3,x0,7    (JALR target)

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
