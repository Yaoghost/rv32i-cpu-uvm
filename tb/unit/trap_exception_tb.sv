`timescale 1ns/1ps

module trap_exception_tb;

    import riscv_pkg::*;

    logic clk = 1'b0;
    logic rst_n = 1'b0;

    word_t instruction;
    word_t imem_addr;
    word_t dmem_rdata;
    word_t dmem_addr;
    word_t dmem_wdata;
    logic [3:0] dmem_wstrb;
    logic dmem_we;
    logic dmem_re;

    logic illegal_instr_o;
    logic misaligned_access_o;
    logic trap_taken_o;
    word_t mepc_o;
    word_t mcause_o;

    word_t imem [0:127];

    integer i;

    cpu_single_cycle dut (
        .clk                 (clk),
        .rst_n               (rst_n),
        .instruction         (instruction),
        .imem_addr           (imem_addr),
        .dmem_rdata          (dmem_rdata),
        .dmem_addr           (dmem_addr),
        .dmem_wdata          (dmem_wdata),
        .dmem_wstrb          (dmem_wstrb),
        .dmem_we             (dmem_we),
        .dmem_re             (dmem_re),
        .illegal_instr_o     (illegal_instr_o),
        .misaligned_access_o (misaligned_access_o),
        .trap_taken_o        (trap_taken_o),
        .mepc_o              (mepc_o),
        .mcause_o            (mcause_o)
    );

    always #5 clk = ~clk;

    function automatic word_t enc_i(
        input integer     imm,
        input reg_addr_t  rs1,
        input logic [2:0] funct3,
        input reg_addr_t  rd,
        input logic [6:0] opcode
    );
        logic [11:0] imm12;
        begin
            imm12 = imm[11:0];
            enc_i = {imm12, rs1, funct3, rd, opcode};
        end
    endfunction

    always_comb begin
        if (imem_addr[31:9] == '0)
            instruction = imem[imem_addr[8:2]];
        else
            instruction = 32'h00000013;
    end

    assign dmem_rdata = 32'hA5A5_5A5A;

    initial begin
        for (i = 0; i < 128; i = i + 1)
            imem[i] = 32'h00000013;

        // PC 0x000: legal setup instruction
        imem[0] = enc_i(1, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);

        // PC 0x004: misaligned LW. Address 2 is not word-aligned.
        // x2 must NOT be modified.
        imem[1] = enc_i(2, 5'd0, 3'b010, 5'd2, OPCODE_LOAD);

        // PC 0x008: this must never execute because the trap redirects to 0x100.
        imem[2] = enc_i(99, 5'd0, 3'b000, 5'd3, OPCODE_OP_IMM);

        // Trap handler begins at 0x100 = imem[64].
        imem[64] = enc_i(77, 5'd0, 3'b000, 5'd10, OPCODE_OP_IMM);

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        repeat (6) @(posedge clk);
        #1;

        if (mepc_o !== 32'h0000_0004)
            $error("FAIL mepc expected 00000004 got=%h", mepc_o);
        else
            $display("PASS mepc   = %h", mepc_o);

        if (mcause_o !== 32'd4)
            $error("FAIL mcause expected 4 (load address misaligned) got=%h", mcause_o);
        else
            $display("PASS mcause = %0d", mcause_o);

        if (dut.u_regfile.registers[2] !== 32'd0)
            $error("FAIL faulting LW modified x2");
        else
            $display("PASS faulting load writeback suppressed");

        if (dut.u_regfile.registers[3] !== 32'd0)
            $error("FAIL sequential instruction after fault executed");
        else
            $display("PASS sequential path after fault was skipped");

        if (dut.u_regfile.registers[10] !== 32'd77)
            $error("FAIL trap handler did not execute");
        else
            $display("PASS trap handler reached at 0x00000100");

        $display("");
        $display("==============================================");
        $display("TRAP / EXCEPTION TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
