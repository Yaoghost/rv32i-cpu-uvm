class microarch_closure_sequence extends uvm_sequence #(imem_item);

    `uvm_object_utils(microarch_closure_sequence)

    function new(string name = "microarch_closure_sequence");
        super.new(name);
    endfunction

    task body();
        imem_item req;
        riscv_pkg::word_t instr_image [0:31];

        foreach (instr_image[i])
            instr_image[i] = 32'h00000013; // NOP

        // EX/MEM -> A forwarding.
        instr_image[0] = 32'h00500093; // addi x1,x0,5
        instr_image[1] = 32'h00108113; // addi x2,x1,1

        // At this ADD, x1 is available from MEM/WB while x2 is from EX/MEM:
        // A=WB, B=MEM simultaneously.
        instr_image[2] = 32'h002081B3; // add x3,x1,x2

        // Reverse pairing: x3 from EX/MEM and x2 from MEM/WB.
        instr_image[3] = 32'h40218233; // sub x4,x3,x2

        // Force operand-B EX/MEM forwarding with operand-A from the regfile.
        instr_image[4] = 32'h00900293; // addi x5,x0,9
        instr_image[5] = 32'h00530333; // add x6,x6,x5

        // Prepare memory base/data and exercise store-data forwarding.
        instr_image[6] = 32'h04000393; // addi x7,x0,64
        instr_image[7] = 32'h02A00413; // addi x8,x0,42
        instr_image[8] = 32'h0083A023; // sw x8,0(x7)

        // Load-use dependency: must stall, then consume load through WB path.
        instr_image[9]  = 32'h0003A483; // lw x9,0(x7)
        instr_image[10] = 32'h00348533; // add x10,x9,x3

        // Taken branch creates a control flush.
        instr_image[11] = 32'h00A50463; // beq x10,x10,+8
        instr_image[12] = 32'h06300593; // wrong path
        instr_image[13] = 32'h00100613; // target

        // Not-taken branch covers the opposite outcome.
        instr_image[14] = 32'h00A51463; // bne x10,x10,+8
        instr_image[15] = 32'h00200693; // must retire

        // JAL and JALR create jump-triggered flushes.
        instr_image[16] = 32'h0080076F; // jal x14,+8
        instr_image[17] = 32'h04D00793; // wrong path
        instr_image[18] = 32'h05400813; // addi x16,x0,84 (JALR target)
        instr_image[19] = 32'h000808E7; // jalr x17,0(x16)
        instr_image[20] = 32'h04200913; // wrong path
        instr_image[21] = 32'h00300993; // target @ 84

        foreach (instr_image[i]) begin
            req = imem_item::type_id::create($sformatf("req_%0d", i));
            start_item(req);
            req.address     = i * 4;
            req.instruction = instr_image[i];
            finish_item(req);
        end
    endtask

endclass
