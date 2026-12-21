class rv32i_microarch_coverage extends uvm_component;

    `uvm_component_utils(rv32i_microarch_coverage)

    virtual microarch_if vif;

    int unsigned sampled_cycles;
    int unsigned load_use_stall_count;
    int unsigned control_flush_count;
    int unsigned branch_flush_count;
    int unsigned jump_flush_count;

    covergroup pipeline_cg @(posedge vif.clk);
        option.per_instance = 1;

        load_use_cp: coverpoint vif.load_use_stall iff (vif.rst_n) {
            bins no_stall = {1'b0};
            bins stall    = {1'b1};
        }

        control_flush_cp: coverpoint vif.control_flush iff (vif.rst_n) {
            bins no_flush = {1'b0};
            bins flush    = {1'b1};
        }

        branch_outcome_cp: coverpoint vif.branch_taken_ex
            iff (vif.rst_n && vif.branch_valid_ex) {
            bins not_taken = {1'b0};
            bins taken     = {1'b1};
        }

        control_kind_cp: coverpoint {vif.take_branch_ex, vif.take_jump_ex}
            iff (vif.rst_n) {
            bins none   = {2'b00};
            bins branch = {2'b10};
            bins jump   = {2'b01};
            illegal_bins simultaneous = {2'b11};
        }

        forward_a_cp: coverpoint vif.forward_a_ex
            iff (vif.rst_n && vif.id_ex_valid) {
            bins regfile = {2'b00};
            bins mem     = {2'b10};
            bins wb      = {2'b01};
            illegal_bins reserved = {2'b11};
        }

        forward_b_cp: coverpoint vif.forward_b_ex
            iff (vif.rst_n && vif.id_ex_valid) {
            bins regfile = {2'b00};
            bins mem     = {2'b10};
            bins wb      = {2'b01};
            illegal_bins reserved = {2'b11};
        }

        forward_pair_cross: cross forward_a_cp, forward_b_cp;
    endgroup

    function new(string name = "rv32i_microarch_coverage",
                 uvm_component parent = null);
        super.new(name, parent);

        sampled_cycles       = 0;
        load_use_stall_count = 0;
        control_flush_count  = 0;
        branch_flush_count   = 0;
        jump_flush_count     = 0;
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual microarch_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "rv32i_microarch_coverage could not get virtual interface")

        pipeline_cg = new();
    endfunction

    task run_phase(uvm_phase phase);
        forever begin
            @(posedge vif.clk);

            if (vif.rst_n) begin
                sampled_cycles++;

                if (vif.load_use_stall)
                    load_use_stall_count++;

                if (vif.control_flush)
                    control_flush_count++;

                if (vif.take_branch_ex)
                    branch_flush_count++;

                if (vif.take_jump_ex)
                    jump_flush_count++;
            end
        end
    endtask

    function void report_phase(uvm_phase phase);
        real coverage_pct;

        super.report_phase(phase);
        coverage_pct = pipeline_cg.get_inst_coverage();

        `uvm_info(
            "MICROARCH_COV",
            $sformatf(
                {"Pipeline coverage: %0.2f%% across %0d cycles; ",
                 "load-use stalls=%0d control flushes=%0d ",
                 "(branch=%0d jump=%0d)"},
                coverage_pct,
                sampled_cycles,
                load_use_stall_count,
                control_flush_count,
                branch_flush_count,
                jump_flush_count
            ),
            UVM_LOW
        )
    endfunction

endclass
