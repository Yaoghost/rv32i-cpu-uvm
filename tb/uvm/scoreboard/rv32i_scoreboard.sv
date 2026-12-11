class rv32i_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(rv32i_scoreboard)

    // Separate queues for DUT-observed and reference-model transactions.
    uvm_tlm_analysis_fifo #(retire_item) actual_fifo;
    uvm_tlm_analysis_fifo #(retire_item) expected_fifo;

    int unsigned compare_count;
    int unsigned error_count;

    function new(string name = "rv32i_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        actual_fifo   = new("actual_fifo", this);
        expected_fifo = new("expected_fifo", this);

        compare_count = 0;
        error_count   = 0;
    endfunction

    task run_phase(uvm_phase phase);
        retire_item actual;
        retire_item expected;

        forever begin
            // Block until one transaction is available from each stream.
            actual_fifo.get(actual);
            expected_fifo.get(expected);

            compare_count++;
            compare_retire(actual, expected);
        end
    endtask

    function void compare_retire(retire_item actual,
                                 retire_item expected);
        bit mismatch;

        mismatch = 1'b0;

        // PC/instruction currently provide transaction alignment/debug.
        // Full independent control-flow prediction will strengthen these
        // checks later.
        if (actual.pc !== expected.pc) begin
            mismatch = 1'b1;
            `uvm_error("SB_PC",
                $sformatf("PC mismatch: actual=0x%08h expected=0x%08h",
                          actual.pc, expected.pc))
        end

        if (actual.instruction !== expected.instruction) begin
            mismatch = 1'b1;
            `uvm_error("SB_INSTR",
                $sformatf("Instruction mismatch at PC 0x%08h: actual=0x%08h expected=0x%08h",
                          actual.pc, actual.instruction, expected.instruction))
        end

        if (actual.rd_we !== expected.rd_we) begin
            mismatch = 1'b1;
            `uvm_error("SB_RD_WE",
                $sformatf("Register-write enable mismatch at PC 0x%08h: actual=%0b expected=%0b",
                          actual.pc, actual.rd_we, expected.rd_we))
        end

        if (expected.rd_we) begin
            if (actual.rd !== expected.rd) begin
                mismatch = 1'b1;
                `uvm_error("SB_RD",
                    $sformatf("Destination register mismatch at PC 0x%08h: actual=x%0d expected=x%0d",
                              actual.pc, actual.rd, expected.rd))
            end

            if (actual.rd_data !== expected.rd_data) begin
                mismatch = 1'b1;
                `uvm_error("SB_RD_DATA",
                    $sformatf("Register data mismatch at PC 0x%08h for x%0d: actual=0x%08h expected=0x%08h",
                              actual.pc, expected.rd,
                              actual.rd_data, expected.rd_data))
            end
        end

        if (actual.mem_we !== expected.mem_we) begin
            mismatch = 1'b1;
            `uvm_error("SB_MEM_WE",
                $sformatf("Memory-write enable mismatch at PC 0x%08h: actual=%0b expected=%0b",
                          actual.pc, actual.mem_we, expected.mem_we))
        end

        if (expected.mem_we) begin
            if (actual.mem_addr !== expected.mem_addr) begin
                mismatch = 1'b1;
                `uvm_error("SB_MEM_ADDR",
                    $sformatf("Store address mismatch at PC 0x%08h: actual=0x%08h expected=0x%08h",
                              actual.pc, actual.mem_addr, expected.mem_addr))
            end

            if (actual.mem_wdata !== expected.mem_wdata) begin
                mismatch = 1'b1;
                `uvm_error("SB_MEM_DATA",
                    $sformatf("Store data mismatch at PC 0x%08h: actual=0x%08h expected=0x%08h",
                              actual.pc, actual.mem_wdata, expected.mem_wdata))
            end

            if (actual.mem_wstrb !== expected.mem_wstrb) begin
                mismatch = 1'b1;
                `uvm_error("SB_MEM_STRB",
                    $sformatf("Store strobe mismatch at PC 0x%08h: actual=%04b expected=%04b",
                              actual.pc, actual.mem_wstrb, expected.mem_wstrb))
            end
        end

        if (mismatch)
            error_count++;
        else
            `uvm_info("SB_MATCH",
                $sformatf("Retire match #%0d: PC=0x%08h instr=0x%08h",
                          compare_count, actual.pc, actual.instruction),
                UVM_MEDIUM)
    endfunction

    function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if (compare_count == 0) begin
            error_count++;
            `uvm_error("SB_NO_CHECKS",
                "No retired instructions were compared; test is not self-checking")
        end

        if ((actual_fifo.used() != 0) || (expected_fifo.used() != 0)) begin
            error_count++;
            `uvm_error("SB_UNMATCHED",
                $sformatf("Unmatched transactions remain: actual=%0d expected=%0d",
                          actual_fifo.used(), expected_fifo.used()))
        end
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        if (error_count == 0) begin
            `uvm_info("SB_SUMMARY",
                $sformatf("PASS: compared %0d retired instructions with no mismatches",
                          compare_count),
                UVM_LOW)
        end
        else begin
            `uvm_error("SB_SUMMARY",
                $sformatf("FAIL: %0d mismatching retired instructions out of %0d comparisons",
                          error_count, compare_count))
        end
    endfunction

endclass
