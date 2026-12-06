`timescale 1ns/1ps

module system_instr_tb;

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

    assign dmem_rdata = '0;

    task automatic clear_imem;
        begin
            for (i = 0; i < 128; i = i + 1)
                imem[i] = 32'h00000013;
        end
    endtask

    task automatic reset_cpu;
        begin
            rst_n = 1'b0;
            repeat (2) @(posedge clk);
            @(negedge clk);
            rst_n = 1'b1;
        end
    endtask

    initial begin
        // ------------------------------------------------------------
        // FENCE: legal no-op in this in-order single-cycle core.
        // ------------------------------------------------------------
        clear_imem();

        imem[0] = 32'h0000_000F; // FENCE
        imem[1] = enc_i(5, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);

        reset_cpu();
        repeat (3) @(posedge clk);
        #1;

        if (dut.u_regfile.registers[1] !== 32'd5)
            $error("FAIL FENCE prevented following instruction");
        else
            $display("PASS FENCE behaves as a legal no-op");

        if (mepc_o !== 32'd0 || mcause_o !== 32'd0)
            $error("FAIL FENCE unexpectedly generated a trap");

        // ------------------------------------------------------------
        // ECALL: machine-mode environment call, cause 11.
        // ------------------------------------------------------------
        clear_imem();

        imem[0]  = enc_i(1, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1]  = 32'h0000_0073; // ECALL at PC 0x4
        imem[2]  = enc_i(99, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM);
        imem[64] = enc_i(77, 5'd0, 3'b000, 5'd10, OPCODE_OP_IMM);

        reset_cpu();
        repeat (6) @(posedge clk);
        #1;

        if (mepc_o !== 32'h0000_0004)
            $error("FAIL ECALL mepc expected 4 got=%h", mepc_o);
        else
            $display("PASS ECALL mepc = %h", mepc_o);

        if (mcause_o !== 32'd11)
            $error("FAIL ECALL mcause expected 11 got=%0d", mcause_o);
        else
            $display("PASS ECALL mcause = %0d", mcause_o);

        if (dut.u_regfile.registers[2] !== 32'd0)
            $error("FAIL instruction after ECALL executed");

        if (dut.u_regfile.registers[10] !== 32'd77)
            $error("FAIL ECALL trap handler not reached");
        else
            $display("PASS ECALL redirected to trap handler");

        // ------------------------------------------------------------
        // EBREAK: breakpoint exception, cause 3.
        // ------------------------------------------------------------
        clear_imem();

        imem[0]  = enc_i(2, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1]  = 32'h0010_0073; // EBREAK at PC 0x4
        imem[2]  = enc_i(88, 5'd0, 3'b000, 5'd3, OPCODE_OP_IMM);
        imem[64] = enc_i(66, 5'd0, 3'b000, 5'd11, OPCODE_OP_IMM);

        reset_cpu();
        repeat (6) @(posedge clk);
        #1;

        if (mepc_o !== 32'h0000_0004)
            $error("FAIL EBREAK mepc expected 4 got=%h", mepc_o);
        else
            $display("PASS EBREAK mepc = %h", mepc_o);

        if (mcause_o !== 32'd3)
            $error("FAIL EBREAK mcause expected 3 got=%0d", mcause_o);
        else
            $display("PASS EBREAK mcause = %0d", mcause_o);

        if (dut.u_regfile.registers[3] !== 32'd0)
            $error("FAIL instruction after EBREAK executed");

        if (dut.u_regfile.registers[11] !== 32'd66)
            $error("FAIL EBREAK trap handler not reached");
        else
            $display("PASS EBREAK redirected to trap handler");

        $display("");
        $display("==============================================");
        $display("FENCE / ECALL / EBREAK TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
