class rv32i_env extends uvm_env;

    `uvm_component_utils(rv32i_env)

    imem_agent       imem;
    dmem_agent       dmem;
    retire_monitor   retire_mon;
    rv32i_ref_model  ref_model;
    rv32i_scoreboard scoreboard;
    rv32i_coverage             coverage;
    rv32i_microarch_coverage   microarch_coverage;

    function new(string name = "rv32i_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        imem       = imem_agent::type_id::create("imem", this);
        dmem       = dmem_agent::type_id::create("dmem", this);
        retire_mon = retire_monitor::type_id::create("retire_mon", this);
        ref_model  = rv32i_ref_model::type_id::create("ref_model", this);
        scoreboard = rv32i_scoreboard::type_id::create("scoreboard", this);
        coverage           = rv32i_coverage::type_id::create("coverage", this);
        microarch_coverage = rv32i_microarch_coverage::type_id::create("microarch_coverage", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        // One observed retirement is broadcast to both the predictor and
        // the scoreboard's actual stream.
        imem.driver.program_ap.connect(ref_model.program_imp);
        retire_mon.ap.connect(ref_model.retire_imp);
        retire_mon.ap.connect(scoreboard.actual_fifo.analysis_export);
        retire_mon.ap.connect(coverage.analysis_export);

        // Independently predicted retirement results feed the expected stream.
        ref_model.expected_ap.connect(scoreboard.expected_fifo.analysis_export);
    endfunction

endclass
