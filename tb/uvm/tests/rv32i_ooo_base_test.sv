class rv32i_ooo_base_test extends uvm_test;

    `uvm_component_utils(rv32i_ooo_base_test)

    rv32i_ooo_env env;

    function new(string name = "rv32i_ooo_base_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = rv32i_ooo_env::type_id::create("env", this);
    endfunction

endclass
