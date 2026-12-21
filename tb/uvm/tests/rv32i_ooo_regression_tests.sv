class rv32i_ooo_arithmetic_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_arithmetic_test)
    function new(string name="rv32i_ooo_arithmetic_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        arithmetic_sequence seq;
        phase.raise_objection(this);
        seq = arithmetic_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (80) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_memory_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_memory_test)
    function new(string name="rv32i_ooo_memory_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        memory_smoke_sequence seq;
        phase.raise_objection(this);
        seq = memory_smoke_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (100) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_forwarding_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_forwarding_test)
    function new(string name="rv32i_ooo_forwarding_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        forwarding_sequence seq;
        phase.raise_objection(this);
        seq = forwarding_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (80) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_branch_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_branch_test)
    function new(string name="rv32i_ooo_branch_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        branch_sequence seq;
        phase.raise_objection(this);
        seq = branch_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (120) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_jump_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_jump_test)
    function new(string name="rv32i_ooo_jump_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        jump_sequence seq;
        phase.raise_objection(this);
        seq = jump_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (100) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_random_alu_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_random_alu_test)
    function new(string name="rv32i_ooo_random_alu_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        random_alu_sequence seq;
        phase.raise_objection(this);
        seq = random_alu_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (150) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_coverage_closure_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_coverage_closure_test)
    function new(string name="rv32i_ooo_coverage_closure_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        coverage_closure_sequence seq;
        phase.raise_objection(this);
        seq = coverage_closure_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (160) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass

class rv32i_ooo_microarch_closure_test extends rv32i_ooo_base_test;
    `uvm_component_utils(rv32i_ooo_microarch_closure_test)
    function new(string name="rv32i_ooo_microarch_closure_test", uvm_component parent=null);
        super.new(name,parent);
    endfunction
    task run_phase(uvm_phase phase);
        microarch_closure_sequence seq;
        phase.raise_objection(this);
        seq = microarch_closure_sequence::type_id::create("seq");
        seq.start(env.imem.sequencer);
        repeat (160) @(posedge env.imem.monitor.vif.clk);
        phase.drop_objection(this);
    endtask
endclass
