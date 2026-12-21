class ooo_retire_monitor extends uvm_monitor;

    `uvm_component_utils(ooo_retire_monitor)

    virtual ooo_retire_if vif;
    uvm_analysis_port #(retire_item) ap;

    function new(string name = "ooo_retire_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual ooo_retire_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "ooo_retire_monitor could not get virtual interface")
    endfunction

    function retire_item make_item(
        string name,
        riscv_pkg::word_t pc,
        riscv_pkg::word_t instruction,
        logic rd_we,
        riscv_pkg::reg_addr_t rd,
        riscv_pkg::word_t rd_data,
        logic mem_we,
        riscv_pkg::word_t mem_addr,
        riscv_pkg::word_t mem_wdata,
        logic [3:0] mem_wstrb
    );
        retire_item item;
        item = retire_item::type_id::create(name);
        item.pc          = pc;
        item.instruction = instruction;
        item.rd_we       = rd_we;
        item.rd          = rd;
        item.rd_data     = rd_data;
        item.mem_we      = mem_we;
        item.mem_addr    = mem_addr;
        item.mem_wdata   = mem_wdata;
        item.mem_wstrb   = mem_wstrb;
        return item;
    endfunction

    task run_phase(uvm_phase phase);
        forever begin
            @(posedge vif.clk);

            if (vif.rst_n && vif.valid0)
                ap.write(make_item(
                    "retire_lane0",
                    vif.pc0, vif.instruction0,
                    vif.rd_we0, vif.rd0, vif.rd_data0,
                    vif.mem_we0, vif.mem_addr0, vif.mem_wdata0, vif.mem_wstrb0
                ));

            // Lane 1 is architecturally younger than lane 0 in the same cycle.
            if (vif.rst_n && vif.valid1)
                ap.write(make_item(
                    "retire_lane1",
                    vif.pc1, vif.instruction1,
                    vif.rd_we1, vif.rd1, vif.rd_data1,
                    vif.mem_we1, vif.mem_addr1, vif.mem_wdata1, vif.mem_wstrb1
                ));
        end
    endtask

endclass
