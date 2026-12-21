class rv32i_ooo_stress_test extends rv32i_ooo_base_test;

    `uvm_component_utils(rv32i_ooo_stress_test)

    function new(string name = "rv32i_ooo_stress_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        ooo_stress_sequence seq;

        phase.raise_objection(this);

        seq = ooo_stress_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);

        repeat (160) @(posedge env.imem.monitor.vif.clk);

        phase.drop_objection(this);
    endtask

endclass
