class ooo_imem_monitor extends uvm_monitor;

    `uvm_component_utils(ooo_imem_monitor)

    virtual ooo_imem_if vif;
    uvm_analysis_port #(imem_item) ap;

    function new(string name = "ooo_imem_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual ooo_imem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "ooo_imem_monitor could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        imem_item observed0;
        imem_item observed1;

        forever begin
            @(posedge vif.clk);

            if (vif.rst_n) begin
                observed0 = imem_item::type_id::create("observed0");
                observed0.address     = vif.addr0;
                observed0.instruction = vif.instruction0;
                ap.write(observed0);

                observed1 = imem_item::type_id::create("observed1");
                observed1.address     = vif.addr1;
                observed1.instruction = vif.instruction1;
                ap.write(observed1);
            end
        end
    endtask

endclass
