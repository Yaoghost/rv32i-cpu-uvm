class imem_driver extends uvm_driver #(imem_item);

    `uvm_component_utils(imem_driver)

    virtual imem_if vif;

    function new(string name = "imem_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual imem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "imem_driver could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        imem_item req;

        vif.instruction <= 32'h00000013;

        forever begin
            seq_item_port.get_next_item(req);

            // This first driver models zero-wait-state instruction memory:
            // the supplied instruction remains visible until another item arrives.
            vif.instruction <= req.instruction;

            seq_item_port.item_done();
        end
    endtask

endclass
