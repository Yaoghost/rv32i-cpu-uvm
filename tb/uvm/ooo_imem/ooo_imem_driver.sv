class ooo_imem_driver extends uvm_driver #(imem_item);

    `uvm_component_utils(ooo_imem_driver)

    virtual ooo_imem_if vif;
    riscv_pkg::word_t memory [riscv_pkg::word_t];
    uvm_analysis_port #(imem_item) program_ap;

    function new(string name = "ooo_imem_driver", uvm_component parent = null);
        super.new(name, parent);
        program_ap = new("program_ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual ooo_imem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "ooo_imem_driver could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        fork
            load_program();
            drive_instruction_bus();
        join
    endtask

    task load_program();
        imem_item req;

        forever begin
            seq_item_port.get_next_item(req);
            memory[req.address] = req.instruction;
            program_ap.write(req);
            seq_item_port.item_done();
        end
    endtask

    task drive_instruction_bus();
        vif.instruction0 <= 32'h00000013;
        vif.instruction1 <= 32'h00000013;

        forever begin
            @(negedge vif.clk);

            vif.instruction0 <= memory.exists(vif.addr0)
                              ? memory[vif.addr0]
                              : 32'h00000013;

            vif.instruction1 <= memory.exists(vif.addr1)
                              ? memory[vif.addr1]
                              : 32'h00000013;
        end
    endtask

endclass
