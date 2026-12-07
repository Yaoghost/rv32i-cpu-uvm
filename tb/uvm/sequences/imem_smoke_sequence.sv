class imem_smoke_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(imem_smoke_sequence)

    function new(string name = "imem_smoke_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t program [0:7];

        program[0] = 32'h00500093; // addi x1,x0,5
        program[1] = 32'h00700113; // addi x2,x0,7
        program[2] = 32'h002081B3; // add  x3,x1,x2
        program[3] = 32'h00000013;
        program[4] = 32'h00000013;
        program[5] = 32'h00000013;
        program[6] = 32'h00000013;
        program[7] = 32'h00000013;

        foreach (program[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = program[i];
            finish_item(req);
        end
    endtask

endclass
