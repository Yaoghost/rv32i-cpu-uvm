class rv32i_env extends uvm_env;

    `uvm_component_utils(rv32i_env)

    imem_agent imem;
    dmem_agent dmem;

    function new(string name = "rv32i_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        imem = imem_agent::type_id::create("imem", this);
        dmem = dmem_agent::type_id::create("dmem", this);
    endfunction

endclass
