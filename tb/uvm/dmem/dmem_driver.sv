class dmem_driver extends uvm_driver #(dmem_item);

    `uvm_component_utils(dmem_driver)

    virtual dmem_if vif;

    // Byte-addressed memory lets write strobes update individual lanes.
    logic [7:0] memory [riscv_pkg::word_t];

    function new(string name = "dmem_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual dmem_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "dmem_driver could not get virtual interface")
    endfunction

    task run_phase(uvm_phase phase);
        fork
            preload_memory();
            service_memory_bus();
        join
    endtask

    // Sequence items are used to preload initial data-memory contents.
    task preload_memory();
        dmem_item req;

        forever begin
            seq_item_port.get_next_item(req);

            if (req.write_strobe[0]) memory[req.address + 0] = req.write_data[7:0];
            if (req.write_strobe[1]) memory[req.address + 1] = req.write_data[15:8];
            if (req.write_strobe[2]) memory[req.address + 2] = req.write_data[23:16];
            if (req.write_strobe[3]) memory[req.address + 3] = req.write_data[31:24];

            seq_item_port.item_done();
        end
    endtask

    task service_memory_bus();
        riscv_pkg::word_t aligned_addr;

        vif.rdata <= '0;

        forever begin
            @(negedge vif.clk);

            aligned_addr = {vif.addr[31:2], 2'b00};

            // Stores update the byte-addressed model using DUT-generated strobes.
            if (vif.rst_n && vif.we) begin
                if (vif.wstrb[0]) memory[aligned_addr + 0] = vif.wdata[7:0];
                if (vif.wstrb[1]) memory[aligned_addr + 1] = vif.wdata[15:8];
                if (vif.wstrb[2]) memory[aligned_addr + 2] = vif.wdata[23:16];
                if (vif.wstrb[3]) memory[aligned_addr + 3] = vif.wdata[31:24];
            end

            // Reads are zero-wait-state: return the addressed aligned word.
            if (vif.rst_n && vif.re) begin
                vif.rdata <= {
                    memory.exists(aligned_addr + 3) ? memory[aligned_addr + 3] : 8'h00,
                    memory.exists(aligned_addr + 2) ? memory[aligned_addr + 2] : 8'h00,
                    memory.exists(aligned_addr + 1) ? memory[aligned_addr + 1] : 8'h00,
                    memory.exists(aligned_addr + 0) ? memory[aligned_addr + 0] : 8'h00
                };
            end
            else begin
                vif.rdata <= '0;
            end
        end
    endtask

endclass
