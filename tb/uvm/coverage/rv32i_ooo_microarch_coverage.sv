class rv32i_ooo_microarch_coverage extends uvm_component;

    `uvm_component_utils(rv32i_ooo_microarch_coverage)

    virtual ooo_microarch_if vif;

    logic [1:0] dispatch_width;
    logic [1:0] issue_width;
    logic [1:0] commit_width;

    covergroup ooo_cg;
        option.per_instance = 1;

        dispatch_width_cp: coverpoint dispatch_width iff (vif.rst_n) {
            bins zero = {0};
            bins one  = {1};
            bins two  = {2};
        }

        issue_width_cp: coverpoint issue_width iff (vif.rst_n) {
            bins zero = {0};
            bins one  = {1};
            bins two  = {2};
            illegal_bins three = {3};
        }

        commit_width_cp: coverpoint commit_width iff (vif.rst_n) {
            bins zero = {0};
            bins one  = {1};
            bins two  = {2};
        }

        rob_occ_cp: coverpoint vif.rob_occupancy iff (vif.rst_n) {
            bins empty = {0};
            bins low   = {[1:4]};
            bins mid   = {[5:10]};
            bins high  = {[11:15]};
            bins full  = {ROB_ENTRIES};
        }

        iq_occ_cp: coverpoint vif.iq_occupancy iff (vif.rst_n) {
            bins empty = {0};
            bins low   = {[1:4]};
            bins mid   = {[5:10]};
            bins high  = {[11:ISSUE_ENTRIES]};
        }

        lsq_occ_cp: coverpoint vif.lsq_occupancy iff (vif.rst_n) {
            bins empty = {0};
            bins low   = {[1:4]};
            bins mid   = {[5:10]};
            bins high  = {[11:LSQ_ENTRIES]};
        }

        free_count_cp: coverpoint vif.free_count iff (vif.rst_n) {
            bins pressure = {[0:7]};
            bins medium   = {[8:23]};
            bins plenty   = {[24:PHYS_REG_COUNT-REG_COUNT]};
        }

        branch_resolve_cp: coverpoint vif.branch_mispredict
            iff (vif.rst_n && vif.branch_resolve) {
            bins correct    = {1'b0};
            bins mispredict = {1'b1};
        }

        branch_recover_cp: coverpoint vif.branch_recover iff (vif.rst_n) {
            bins no_recovery = {1'b0};
            bins recovery    = {1'b1};
        }

        width_cross: cross dispatch_width_cp, issue_width_cp, commit_width_cp;
    endgroup

    function new(string name = "rv32i_ooo_microarch_coverage",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual ooo_microarch_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "rv32i_ooo_microarch_coverage could not get virtual interface")

        ooo_cg = new();
    endfunction

    task run_phase(uvm_phase phase);
        forever begin
            @(posedge vif.clk);

            if (vif.rst_n) begin
                dispatch_width = {1'b0, vif.dispatch0} + {1'b0, vif.dispatch1};
                issue_width    = {1'b0, vif.alu_issue0} +
                                 {1'b0, vif.alu_issue1} +
                                 {1'b0, vif.mem_issue};
                commit_width   = {1'b0, vif.commit0} + {1'b0, vif.commit1};
                ooo_cg.sample();
            end
        end
    endtask

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info(
            "OOO_COV",
            $sformatf("OoO microarchitectural coverage: %0.2f%%",
                      ooo_cg.get_inst_coverage()),
            UVM_LOW
        )
    endfunction

endclass
