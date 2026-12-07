module pipeline_assertions
    import riscv_pkg::*;
(
    input logic   clk,
    input logic   rst_n,

    input logic   load_use_stall,
    input logic   control_flush,

    input word_t  pc_if,
    input if_id_t if_id_q,
    input id_ex_t id_ex_q,

    input logic   dmem_we,
    input logic   dmem_re
);

    // A load-use stall must hold fetch/decode state for one cycle.
    property p_load_use_holds_frontend;
        @(posedge clk) disable iff (!rst_n)
            load_use_stall |=> $stable(pc_if) && $stable(if_id_q);
    endproperty

    a_load_use_holds_frontend:
        assert property (p_load_use_holds_frontend)
        else $error("ASSERT FAIL: load-use stall did not hold PC/IF-ID");

    // The dependent instruction must not enter EX during the stall.
    property p_load_use_inserts_bubble;
        @(posedge clk) disable iff (!rst_n)
            load_use_stall |=> !id_ex_q.valid;
    endproperty

    a_load_use_inserts_bubble:
        assert property (p_load_use_inserts_bubble)
        else $error("ASSERT FAIL: load-use stall did not bubble ID/EX");

    // A resolved taken control transfer must kill both younger slots.
    property p_control_flush_kills_younger;
        @(posedge clk) disable iff (!rst_n)
            control_flush |=> (!if_id_q.valid && !id_ex_q.valid);
    endproperty

    a_control_flush_kills_younger:
        assert property (p_control_flush_kills_younger)
        else $error("ASSERT FAIL: control flush did not clear IF/ID and ID/EX");

    // The simple memory interface must never issue a read and write together.
    property p_no_simultaneous_mem_read_write;
        @(posedge clk) disable iff (!rst_n)
            !(dmem_we && dmem_re);
    endproperty

    a_no_simultaneous_mem_read_write:
        assert property (p_no_simultaneous_mem_read_write)
        else $error("ASSERT FAIL: dmem_we and dmem_re asserted together");

endmodule

bind cpu_pipeline pipeline_assertions u_pipeline_assertions (
    .clk            (clk),
    .rst_n          (rst_n),
    .load_use_stall (load_use_stall),
    .control_flush  (control_flush),
    .pc_if          (pc_if),
    .if_id_q        (if_id_q),
    .id_ex_q        (id_ex_q),
    .dmem_we        (dmem_we),
    .dmem_re        (dmem_re)
);
