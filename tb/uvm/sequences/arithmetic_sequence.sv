class arithmetic_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(arithmetic_sequence)

    function new(string name = "arithmetic_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:19];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        instr_image[0]  = 32'h00A00093; // addi x1,x0,10
        instr_image[1]  = 32'h00300113; // addi x2,x0,3
        instr_image[2]  = 32'h002081B3; // add  x3,x1,x2
        instr_image[3]  = 32'h40208233; // sub  x4,x1,x2
        instr_image[4]  = 32'h0020F2B3; // and  x5,x1,x2
        instr_image[5]  = 32'h0020E333; // or   x6,x1,x2
        instr_image[6]  = 32'h0020C3B3; // xor  x7,x1,x2
        instr_image[7]  = 32'h00209433; // sll  x8,x1,x2
        instr_image[8]  = 32'h0020D4B3; // srl  x9,x1,x2
        instr_image[9]  = 32'h00112533; // slt  x10,x2,x1
        instr_image[10] = 32'h001135B3; // sltu x11,x2,x1

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
