class retire_monitor extends uvm_monitor;

    `uvm_component_utils(retire_monitor)

    virtual retire_if vif;
    uvm_analysis_port #(retire_item) ap;

    function new(string name = "retire_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual retire_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "retire_monitor could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        retire_item observed;

        forever begin
            @(posedge vif.clk);

            if (vif.rst_n && vif.valid) begin
                observed = retire_item::type_id::create("observed");

                observed.pc          = vif.pc;
                observed.instruction = vif.instruction;

                observed.rd_we       = vif.rd_we;
                observed.rd          = vif.rd;
                observed.rd_data     = vif.rd_data;

                observed.mem_we      = vif.mem_we;
                observed.mem_addr    = vif.mem_addr;
                observed.mem_wdata   = vif.mem_wdata;
                observed.mem_wstrb   = vif.mem_wstrb;

                ap.write(observed);
            end
        end
    endtask

endclass
