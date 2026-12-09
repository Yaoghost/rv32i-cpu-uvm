class dmem_monitor extends uvm_monitor;

    `uvm_component_utils(dmem_monitor)

    virtual dmem_if vif;
    uvm_analysis_port #(dmem_item) ap;

    function new(string name = "dmem_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual dmem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "dmem_monitor could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        dmem_item observed;

        forever begin
            @(posedge vif.clk);

            if (vif.rst_n && (vif.we || vif.re)) begin
                observed = dmem_item::type_id::create("observed");
                observed.address      = vif.addr;
                observed.write_data   = vif.wdata;
                observed.read_data    = vif.rdata;
                observed.write_strobe = vif.wstrb;
                observed.is_write     = vif.we;
                observed.is_read      = vif.re;

                ap.write(observed);
            end
        end
    endtask

endclass
