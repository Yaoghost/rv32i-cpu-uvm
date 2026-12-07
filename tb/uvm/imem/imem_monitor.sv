class imem_monitor extends uvm_monitor;

    `uvm_component_utils(imem_monitor)

    virtual imem_if vif;
    uvm_analysis_port #(imem_item) ap;

    function new(string name = "imem_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual imem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "imem_monitor could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        imem_item observed;

        forever begin
            @(posedge vif.clk);

            if (vif.rst_n) begin
                observed = imem_item::type_id::create("observed");
                observed.address     = vif.addr;
                observed.instruction = vif.instruction;
                ap.write(observed);
            end
        end
    endtask

endclass
