class memory_smoke_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(memory_smoke_sequence)

    function new(string name = "memory_smoke_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:15];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        instr_image[0] = 32'h00D00093; // addi x1,x0,13
        instr_image[1] = 32'h04102023; // sw   x1,64(x0)
        instr_image[2] = 32'h04002103; // lw   x2,64(x0)
        instr_image[3] = 32'h00110193; // addi x3,x2,1

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));

            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
