class rv32i_coverage_closure_test extends rv32i_base_test;

    `uvm_component_utils(rv32i_coverage_closure_test)

    function new(string name = "rv32i_coverage_closure_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        coverage_closure_sequence seq;

        phase.raise_objection(this);

        seq = coverage_closure_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);

        repeat (64) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
