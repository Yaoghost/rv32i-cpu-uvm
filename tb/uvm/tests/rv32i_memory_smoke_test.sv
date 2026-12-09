class rv32i_memory_smoke_test extends uvm_test;

    `uvm_component_utils(rv32i_memory_smoke_test)

    rv32i_env env;

    function new(string name = "rv32i_memory_smoke_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = rv32i_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        memory_smoke_sequence imem_seq;

        phase.raise_objection(this);

        imem_seq = memory_smoke_sequence::type_id::create("imem_seq");
        imem_seq.start(env.imem.sequencer);

        repeat (20) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
