`timescale 1ns/1ps

module cpu_ooo_trap_tb;

    import riscv_pkg::*;

    logic clk = 1'b0;
    logic rst_n = 1'b0;

    word_t instruction0;
    word_t instruction1;
    word_t imem_addr0;
    word_t imem_addr1;

    word_t dmem_rdata = '0;
    word_t dmem_addr;
    word_t dmem_wdata;
    logic [3:0] dmem_wstrb;
    logic dmem_we;
    logic dmem_re;

    logic retire_valid0;
    word_t retire_pc0;
    word_t retire_instruction0;
    logic retire_rd_we0;
    reg_addr_t retire_rd0;
    word_t retire_rd_data0;
    logic retire_mem_we0;
    word_t retire_mem_addr0;
    word_t retire_mem_wdata0;
    logic [3:0] retire_mem_wstrb0;

    logic retire_valid1;
    word_t retire_pc1;
    word_t retire_instruction1;
    logic retire_rd_we1;
    reg_addr_t retire_rd1;
    word_t retire_rd_data1;
    logic retire_mem_we1;
    word_t retire_mem_addr1;
    word_t retire_mem_wdata1;
    logic [3:0] retire_mem_wstrb1;

    logic trap_valid;
    word_t trap_pc;
    logic [3:0] trap_cause;

    word_t imem [word_t];

    cpu_ooo dut (
        .clk(clk),
        .rst_n(rst_n),
        .instruction0(instruction0),
        .instruction1(instruction1),
        .imem_addr0(imem_addr0),
        .imem_addr1(imem_addr1),

        .dmem_rdata(dmem_rdata),
        .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata),
        .dmem_wstrb(dmem_wstrb),
        .dmem_we(dmem_we),
        .dmem_re(dmem_re),

        .retire_valid0(retire_valid0),
        .retire_pc0(retire_pc0),
        .retire_instruction0(retire_instruction0),
        .retire_rd_we0(retire_rd_we0),
        .retire_rd0(retire_rd0),
        .retire_rd_data0(retire_rd_data0),
        .retire_mem_we0(retire_mem_we0),
        .retire_mem_addr0(retire_mem_addr0),
        .retire_mem_wdata0(retire_mem_wdata0),
        .retire_mem_wstrb0(retire_mem_wstrb0),

        .retire_valid1(retire_valid1),
        .retire_pc1(retire_pc1),
        .retire_instruction1(retire_instruction1),
        .retire_rd_we1(retire_rd_we1),
        .retire_rd1(retire_rd1),
        .retire_rd_data1(retire_rd_data1),
        .retire_mem_we1(retire_mem_we1),
        .retire_mem_addr1(retire_mem_addr1),
        .retire_mem_wdata1(retire_mem_wdata1),
        .retire_mem_wstrb1(retire_mem_wstrb1),

        .trap_valid(trap_valid),
        .trap_pc(trap_pc),
        .trap_cause(trap_cause)
    );

    always #5 clk = ~clk;

    always_comb begin
        instruction0 = imem.exists(imem_addr0)
                     ? imem[imem_addr0]
                     : 32'h00000013;

        instruction1 = imem.exists(imem_addr1)
                     ? imem[imem_addr1]
                     : 32'h00000013;
    end

    initial begin
        // Older legal instruction must retire before the precise fault.
        imem[32'h0000_0000] = 32'h00500093; // addi x1,x0,5

        // Unsupported SYSTEM encoding: funct3=000, imm12 neither ECALL nor EBREAK.
        // It must raise illegal-instruction at architectural head and never retire.
        imem[32'h0000_0004] = 32'h00200073;

        // Younger instruction must be squashed by the precise trap.
        imem[32'h0000_0008] = 32'h06300113; // addi x2,x0,99

        // Trap vector contains a benign NOP stream.
        imem[32'h0000_0100] = 32'h00000013;
        imem[32'h0000_0104] = 32'h00000013;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        repeat (80) begin
            @(posedge clk);

            if (retire_valid0 && (retire_pc0 == 32'h0000_0004))
                $fatal(1, "FAULTING SYSTEM instruction retired");

            if (retire_valid1 && (retire_pc1 == 32'h0000_0004))
                $fatal(1, "FAULTING SYSTEM instruction retired on lane1");

            if (retire_valid0 && (retire_pc0 == 32'h0000_0008))
                $fatal(1, "YOUNGER wrong-path instruction retired after trap");

            if (retire_valid1 && (retire_pc1 == 32'h0000_0008))
                $fatal(1, "YOUNGER wrong-path instruction retired on lane1 after trap");

            if (trap_valid) begin
                if (trap_pc !== 32'h0000_0004)
                    $fatal(1, "Expected trap PC 0x4, got %h", trap_pc);

                if (trap_cause !== EXC_ILLEGAL_INSTR)
                    $fatal(1, "Expected illegal-instruction cause, got %0d", trap_cause);

                @(posedge clk);

                if (imem_addr0 !== 32'h0000_0100)
                    $fatal(1, "Expected trap-vector fetch at 0x100, got %h", imem_addr0);

                $display("PASS: OoO precise trap recovery");
                $finish;
            end
        end

        $fatal(1, "Timed out waiting for precise OoO trap");
    end

endmodule
