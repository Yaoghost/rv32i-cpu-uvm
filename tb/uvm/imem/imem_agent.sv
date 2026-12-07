class imem_agent extends uvm_agent;

    `uvm_component_utils(imem_agent)

    imem_sequencer sequencer;
    imem_driver    driver;
    imem_monitor   monitor;

    function new(string name = "imem_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        monitor = imem_monitor::type_id::create("monitor", this);

        if (get_is_active() == UVM_ACTIVE) begin
            sequencer = imem_sequencer::type_id::create("sequencer", this);
            driver    = imem_driver::type_id::create("driver", this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        if (get_is_active() == UVM_ACTIVE)
            driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction

endclass
