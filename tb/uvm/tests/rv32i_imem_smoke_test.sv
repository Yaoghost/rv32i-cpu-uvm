class rv32i_imem_smoke_test extends uvm_test;

    `uvm_component_utils(rv32i_imem_smoke_test)

    rv32i_env env;

    function new(string name = "rv32i_imem_smoke_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = rv32i_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        imem_smoke_sequence seq;

        phase.raise_objection(this);

        seq = imem_smoke_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);

        repeat (12) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
