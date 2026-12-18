class rv32i_branch_test extends rv32i_base_test;

    `uvm_component_utils(rv32i_branch_test)

    function new(string name = "rv32i_branch_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        branch_sequence seq;

        phase.raise_objection(this);

        seq = branch_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);

        repeat (36) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
