`timescale 1ns/1ps

module pipeline_control_tb;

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

    word_t imem [0:127];
    integer i;

    cpu_pipeline dut (
        .clk         (clk),
        .rst_n       (rst_n),
        .instruction (instruction),
        .imem_addr   (imem_addr),
        .dmem_rdata  (dmem_rdata),
        .dmem_addr   (dmem_addr),
        .dmem_wdata  (dmem_wdata),
        .dmem_wstrb  (dmem_wstrb),
        .dmem_we     (dmem_we),
        .dmem_re     (dmem_re)
    );

    always #5 clk = ~clk;

    assign dmem_rdata = '0;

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

    function automatic word_t enc_b(
        input integer     imm,
        input reg_addr_t  rs2,
        input reg_addr_t  rs1,
        input logic [2:0] funct3,
        input logic [6:0] opcode
    );
        logic [12:0] imm13;
        begin
            imm13 = imm[12:0];
            enc_b = {
                imm13[12], imm13[10:5], rs2, rs1, funct3,
                imm13[4:1], imm13[11], opcode
            };
        end
    endfunction

    function automatic word_t enc_j(
        input integer     imm,
        input reg_addr_t  rd,
        input logic [6:0] opcode
    );
        logic [20:0] imm21;
        begin
            imm21 = imm[20:0];
            enc_j = {
                imm21[20], imm21[10:1], imm21[11],
                imm21[19:12], rd, opcode
            };
        end
    endfunction

    always_comb begin
        if (imem_addr[31:9] == '0)
            instruction = imem[imem_addr[8:2]];
        else
            instruction = 32'h00000013;
    end

    initial begin
        for (i = 0; i < 128; i = i + 1)
            imem[i] = 32'h00000013;

        // x1 = 5
        imem[0] = enc_i(5, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);

        // Taken BEQ at PC 0x4 -> target PC 0x10.
        // Forwarding is required because x1 was produced immediately before it.
        imem[1] = enc_b(12, 5'd1, 5'd1, 3'b000, OPCODE_BRANCH);

        // Wrong-path instructions. These must be flushed.
        imem[2] = enc_i(99, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM);
        imem[3] = enc_i(88, 5'd0, 3'b000, 5'd3, OPCODE_OP_IMM);

        // Branch target.
        imem[4] = enc_i(42, 5'd0, 3'b000, 5'd4, OPCODE_OP_IMM);

        // JAL from PC 0x14 -> PC 0x20, x5 gets return address 0x18.
        imem[5] = enc_j(12, 5'd5, OPCODE_JAL);

        // Wrong path behind JAL.
        imem[6] = enc_i(77, 5'd0, 3'b000, 5'd6, OPCODE_OP_IMM);
        imem[7] = enc_i(66, 5'd0, 3'b000, 5'd7, OPCODE_OP_IMM);

        // JAL target at PC 0x20. x8 holds the later JALR target 0x30.
        imem[8] = enc_i(48, 5'd0, 3'b000, 5'd8, OPCODE_OP_IMM);

        // JALR at PC 0x24 -> PC 0x30, x9 gets return address 0x28.
        imem[9] = enc_i(0, 5'd8, 3'b000, 5'd9, OPCODE_JALR);

        // Wrong path behind JALR.
        imem[10] = enc_i(33, 5'd0, 3'b000, 5'd11, OPCODE_OP_IMM);
        imem[11] = enc_i(44, 5'd0, 3'b000, 5'd12, OPCODE_OP_IMM);

        // JALR target at PC 0x30.
        imem[12] = enc_i(55, 5'd0, 3'b000, 5'd10, OPCODE_OP_IMM);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        repeat (24) @(posedge clk);
        #1;

        if (dut.u_regfile.registers[1] !== 32'd5)
            $error("FAIL x1 expected 5");
        else
            $display("PASS setup x1=5");

        if (dut.u_regfile.registers[2] !== 32'd0 ||
            dut.u_regfile.registers[3] !== 32'd0)
            $error("FAIL branch wrong-path instructions committed");
        else
            $display("PASS taken branch flushed younger instructions");

        if (dut.u_regfile.registers[4] !== 32'd42)
            $error("FAIL branch target was not executed");
        else
            $display("PASS branch redirected to target");

        if (dut.u_regfile.registers[5] !== 32'h0000_0018)
            $error("FAIL JAL link expected 0x18 got=%h",
                   dut.u_regfile.registers[5]);
        else
            $display("PASS JAL link register = 0x18");

        if (dut.u_regfile.registers[6] !== 32'd0 ||
            dut.u_regfile.registers[7] !== 32'd0)
            $error("FAIL JAL wrong-path instructions committed");
        else
            $display("PASS JAL flushed younger instructions");

        if (dut.u_regfile.registers[8] !== 32'd48)
            $error("FAIL JAL target x8 expected 48");
        else
            $display("PASS JAL redirected to target");

        if (dut.u_regfile.registers[9] !== 32'h0000_0028)
            $error("FAIL JALR link expected 0x28 got=%h",
                   dut.u_regfile.registers[9]);
        else
            $display("PASS JALR link register = 0x28");

        if (dut.u_regfile.registers[11] !== 32'd0 ||
            dut.u_regfile.registers[12] !== 32'd0)
            $error("FAIL JALR wrong-path instructions committed");
        else
            $display("PASS JALR flushed younger instructions");

        if (dut.u_regfile.registers[10] !== 32'd55)
            $error("FAIL JALR target x10 expected 55");
        else
            $display("PASS JALR redirected to non-sequential register-computed target");

        $display("");
        $display("==============================================");
        $display("PIPELINE CONTROL HAZARD TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
