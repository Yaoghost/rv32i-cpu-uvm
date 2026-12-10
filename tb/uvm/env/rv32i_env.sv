class rv32i_env extends uvm_env;

    `uvm_component_utils(rv32i_env)

    imem_agent       imem;
    dmem_agent       dmem;
    retire_monitor   retire_mon;
    rv32i_ref_model  ref_model;

    function new(string name = "rv32i_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        imem       = imem_agent::type_id::create("imem", this);
        dmem       = dmem_agent::type_id::create("dmem", this);
        retire_mon = retire_monitor::type_id::create("retire_mon", this);
        ref_model  = rv32i_ref_model::type_id::create("ref_model", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        retire_mon.ap.connect(ref_model.retire_imp);
    endfunction

endclass
