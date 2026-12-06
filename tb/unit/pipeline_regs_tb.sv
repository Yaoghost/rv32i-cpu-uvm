`timescale 1ns/1ps

module pipeline_regs_tb;

    import riscv_pkg::*;

    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic stall;
    logic flush;

    if_id_t if_id_d, if_id_q;
    id_ex_t id_ex_d, id_ex_q;
    ex_mem_t ex_mem_d, ex_mem_q;
    mem_wb_t mem_wb_d, mem_wb_q;

    if_id_reg u_if_id (
        .clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .d(if_id_d), .q(if_id_q)
    );

    id_ex_reg u_id_ex (
        .clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .d(id_ex_d), .q(id_ex_q)
    );

    ex_mem_reg u_ex_mem (
        .clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .d(ex_mem_d), .q(ex_mem_q)
    );

    mem_wb_reg u_mem_wb (
        .clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .d(mem_wb_d), .q(mem_wb_q)
    );

    always #5 clk = ~clk;

    initial begin
        stall = 1'b0;
        flush = 1'b0;
        if_id_d = '0;
        id_ex_d = '0;
        ex_mem_d = '0;
        mem_wb_d = '0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        // Normal capture.
        if_id_d.valid       = 1'b1;
        if_id_d.pc          = 32'h20;
        if_id_d.instruction = 32'h0050_0093;

        id_ex_d.valid       = 1'b1;
        id_ex_d.pc          = 32'h1C;
        id_ex_d.rd          = 5'd1;
        id_ex_d.reg_write   = 1'b1;

        ex_mem_d.valid      = 1'b1;
        ex_mem_d.alu_result = 32'h1234_5678;
        ex_mem_d.rd         = 5'd2;

        mem_wb_d.valid      = 1'b1;
        mem_wb_d.load_data  = 32'hCAFE_BABE;
        mem_wb_d.rd         = 5'd3;

        @(posedge clk);
        #1;

        if (if_id_q.pc !== 32'h20 || !if_id_q.valid)
            $error("FAIL normal IF/ID capture");
        else
            $display("PASS normal pipeline-register capture");

        // Stall must hold the old q value even if d changes.
        stall = 1'b1;
        if_id_d.pc = 32'h44;
        id_ex_d.rd = 5'd7;
        ex_mem_d.alu_result = 32'hDEAD_BEEF;
        mem_wb_d.load_data = 32'h1111_2222;

        @(posedge clk);
        #1;

        if (if_id_q.pc !== 32'h20 ||
            id_ex_q.rd !== 5'd1 ||
            ex_mem_q.alu_result !== 32'h1234_5678 ||
            mem_wb_q.load_data !== 32'hCAFE_BABE)
            $error("FAIL stall did not hold pipeline contents");
        else
            $display("PASS stall holds pipeline contents");

        // Flush has priority over stall and creates bubbles.
        flush = 1'b1;

        @(posedge clk);
        #1;

        if (if_id_q.valid || id_ex_q.valid || ex_mem_q.valid || mem_wb_q.valid)
            $error("FAIL flush did not clear valid bits");
        else
            $display("PASS flush converts all tested stage entries into bubbles");

        stall = 1'b0;
        flush = 1'b0;

        $display("");
        $display("==============================================");
        $display("PIPELINE REGISTER TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
