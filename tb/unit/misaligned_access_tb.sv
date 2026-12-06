`timescale 1ns/1ps

module misaligned_access_tb;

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

    word_t imem [0:31];
    logic [7:0] dmem [0:127];
    logic [7:0] aligned_addr;

    integer i;
    integer fault_count;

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
        .misaligned_access_o (misaligned_access_o)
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

    function automatic word_t enc_s(
        input integer     imm,
        input reg_addr_t  rs2,
        input reg_addr_t  rs1,
        input logic [2:0] funct3,
        input logic [6:0] opcode
    );
        logic [11:0] imm12;
        begin
            imm12 = imm[11:0];
            enc_s = {imm12[11:5], rs2, rs1, funct3, imm12[4:0], opcode};
        end
    endfunction

    always_comb begin
        if (imem_addr[31:7] == '0)
            instruction = imem[imem_addr[6:2]];
        else
            instruction = 32'h00000013;
    end

    always_comb begin
        aligned_addr = {dmem_addr[7:2], 2'b00};
        dmem_rdata = {
            dmem[aligned_addr + 3],
            dmem[aligned_addr + 2],
            dmem[aligned_addr + 1],
            dmem[aligned_addr]
        };
    end

    always_ff @(posedge clk) begin
        if (rst_n && dmem_we) begin
            if (dmem_wstrb[0]) dmem[aligned_addr]     <= dmem_wdata[7:0];
            if (dmem_wstrb[1]) dmem[aligned_addr + 1] <= dmem_wdata[15:8];
            if (dmem_wstrb[2]) dmem[aligned_addr + 2] <= dmem_wdata[23:16];
            if (dmem_wstrb[3]) dmem[aligned_addr + 3] <= dmem_wdata[31:24];
        end
    end

    always @(posedge clk) begin
        if (rst_n && misaligned_access_o)
            fault_count = fault_count + 1;
    end

    initial begin
        for (i = 0; i < 32; i = i + 1)
            imem[i] = 32'h00000013;

        for (i = 0; i < 128; i = i + 1)
            dmem[i] = 8'h00;

        fault_count = 0;

        // x1 = 0x55
        imem[0] = enc_i(8'h55, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);

        // Byte store at odd address is legal.
        imem[1] = enc_s(81, 5'd1, 5'd0, 3'b000, OPCODE_STORE); // SB

        // Misaligned halfword load: address 65 is odd.
        imem[2] = enc_i(65, 5'd0, 3'b001, 5'd2, OPCODE_LOAD);  // LH

        // Misaligned halfword store: address 81 is odd.
        imem[3] = enc_s(81, 5'd1, 5'd0, 3'b001, OPCODE_STORE); // SH

        // Misaligned word load: address 66 is not divisible by 4.
        imem[4] = enc_i(66, 5'd0, 3'b010, 5'd3, OPCODE_LOAD);  // LW

        // Misaligned word store: address 82 is not divisible by 4.
        imem[5] = enc_s(82, 5'd1, 5'd0, 3'b010, OPCODE_STORE); // SW

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        repeat (8) @(posedge clk);
        #1;

        if (fault_count !== 4)
            $error("FAIL expected 4 misaligned faults, got %0d", fault_count);
        else
            $display("PASS detected 4 misaligned accesses");

        if (dmem[81] !== 8'h55)
            $error("FAIL legal SB / failed-store suppression expected dmem[81]=55 got=%h", dmem[81]);
        else
            $display("PASS legal byte access preserved; misaligned stores suppressed");

        if (dut.u_regfile.registers[2] !== 32'd0)
            $error("FAIL misaligned LH modified x2");
        else
            $display("PASS misaligned LH register write suppressed");

        if (dut.u_regfile.registers[3] !== 32'd0)
            $error("FAIL misaligned LW modified x3");
        else
            $display("PASS misaligned LW register write suppressed");

        if (illegal_instr_o)
            $error("FAIL misalignment incorrectly reported as illegal instruction");
        else
            $display("PASS misalignment kept separate from illegal-instruction status");

        $display("");
        $display("==============================================");
        $display("MISALIGNED ACCESS TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
