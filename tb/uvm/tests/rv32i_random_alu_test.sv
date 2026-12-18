class rv32i_random_alu_test extends rv32i_base_test;

    `uvm_component_utils(rv32i_random_alu_test)

    function new(string name = "rv32i_random_alu_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        random_alu_sequence seq;

        phase.raise_objection(this);

        seq = random_alu_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);

        repeat (64) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
