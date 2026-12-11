class imem_smoke_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(imem_smoke_sequence)

    function new(string name = "imem_smoke_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:7];

        instr_image[0] = 32'h00500093; // addi x1,x0,5
        instr_image[1] = 32'h00700113; // addi x2,x0,7
        instr_image[2] = 32'h002081B3; // add  x3,x1,x2
        instr_image[3] = 32'h00000013;
        instr_image[4] = 32'h00000013;
        instr_image[5] = 32'h00000013;
        instr_image[6] = 32'h00000013;
        instr_image[7] = 32'h00000013;

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
