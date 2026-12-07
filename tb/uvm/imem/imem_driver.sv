class imem_driver extends uvm_driver #(imem_item);

    `uvm_component_utils(imem_driver)

    virtual imem_if vif;
    riscv_pkg::word_t memory [riscv_pkg::word_t];

    function new(string name = "imem_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual imem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "imem_driver could not get virtual interface")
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

            // Sequence items program the memory image.
            memory[req.address] = req.instruction;

            seq_item_port.item_done();
        end
    endtask

    task drive_instruction_bus();
        riscv_pkg::word_t fetch_addr;

        vif.instruction <= 32'h00000013;

        forever begin
            // Drive on the falling edge so the instruction is stable
            // before the DUT samples pipeline state on the next rising edge.
            @(negedge vif.clk);

            fetch_addr = vif.addr;

            if (memory.exists(fetch_addr))
                vif.instruction <= memory[fetch_addr];
            else
                vif.instruction <= 32'h00000013;
        end
    endtask

endclass
