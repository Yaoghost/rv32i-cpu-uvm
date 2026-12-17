class forwarding_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(forwarding_sequence)

    function new(string name = "forwarding_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:15];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        // Back-to-back dependencies force the pipeline to use forwarding.
        instr_image[0] = 32'h00500093; // addi x1,x0,5
        instr_image[1] = 32'h00308113; // addi x2,x1,3
        instr_image[2] = 32'h001101B3; // add  x3,x2,x1
        instr_image[3] = 32'h40218233; // sub  x4,x3,x2

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
