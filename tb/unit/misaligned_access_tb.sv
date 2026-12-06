`timescale 1ns/1ps

module misaligned_access_tb;

    import riscv_pkg::*;

    logic       is_load;
    logic       is_store;
    logic [2:0] funct3;
    logic [1:0] addr_offset;
    word_t      rs2_data;
    word_t      mem_rdata;

    word_t      load_data;
    word_t      mem_wdata;
    logic [3:0] mem_wstrb;
    logic       illegal_mem_op;
    logic       misaligned_access;

    load_store_unit dut (
        .is_load           (is_load),
        .is_store          (is_store),
        .funct3            (funct3),
        .addr_offset       (addr_offset),
        .rs2_data          (rs2_data),
        .mem_rdata         (mem_rdata),
        .load_data         (load_data),
        .mem_wdata         (mem_wdata),
        .mem_wstrb         (mem_wstrb),
        .illegal_mem_op    (illegal_mem_op),
        .misaligned_access (misaligned_access)
    );

    task automatic drive_access(
        input logic       load,
        input logic       store,
        input logic [2:0] f3,
        input logic [1:0] offset
    );
        begin
            is_load     = load;
            is_store    = store;
            funct3      = f3;
            addr_offset = offset;
            #1;
        end
    endtask

    task automatic expect_alignment(
        input logic expected_fault,
        input string name
    );
        begin
            if (misaligned_access !== expected_fault)
                $error(
                    "FAIL %-20s expected misaligned=%0b got=%0b",
                    name,
                    expected_fault,
                    misaligned_access
                );
            else
                $display(
                    "PASS %-20s misaligned=%0b",
                    name,
                    misaligned_access
                );
        end
    endtask

    initial begin
        is_load     = 1'b0;
        is_store    = 1'b0;
        funct3      = 3'b000;
        addr_offset = 2'b00;
        rs2_data    = 32'hAABB_CCDD;
        mem_rdata   = 32'h80FF_7F01;

        // Byte accesses are legal at every byte offset.
        drive_access(1'b1, 1'b0, 3'b000, 2'b01); // LB
        expect_alignment(1'b0, "LB offset 1");

        drive_access(1'b0, 1'b1, 3'b000, 2'b11); // SB
        expect_alignment(1'b0, "SB offset 3");

        // Halfword accesses require address[0] == 0.
        drive_access(1'b1, 1'b0, 3'b001, 2'b00); // LH aligned
        expect_alignment(1'b0, "LH offset 0");

        drive_access(1'b1, 1'b0, 3'b001, 2'b01); // LH misaligned
        expect_alignment(1'b1, "LH offset 1");

        drive_access(1'b0, 1'b1, 3'b001, 2'b10); // SH aligned
        expect_alignment(1'b0, "SH offset 2");

        drive_access(1'b0, 1'b1, 3'b001, 2'b11); // SH misaligned
        expect_alignment(1'b1, "SH offset 3");

        // Word accesses require address[1:0] == 2'b00.
        drive_access(1'b1, 1'b0, 3'b010, 2'b00); // LW aligned
        expect_alignment(1'b0, "LW offset 0");

        drive_access(1'b1, 1'b0, 3'b010, 2'b10); // LW misaligned
        expect_alignment(1'b1, "LW offset 2");

        drive_access(1'b0, 1'b1, 3'b010, 2'b00); // SW aligned
        expect_alignment(1'b0, "SW offset 0");

        drive_access(1'b0, 1'b1, 3'b010, 2'b10); // SW misaligned
        expect_alignment(1'b1, "SW offset 2");

        // A faulting store must not enable any write lanes.
        if (mem_wstrb !== 4'b0000)
            $error("FAIL misaligned SW must clear mem_wstrb, got=%b", mem_wstrb);
        else
            $display("PASS misaligned store write strobes suppressed");

        if (illegal_mem_op)
            $error("FAIL valid-but-misaligned access marked illegal");
        else
            $display("PASS misalignment remains distinct from illegal memory encoding");

        $display("");
        $display("==============================================");
        $display("MISALIGNED ACCESS TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
