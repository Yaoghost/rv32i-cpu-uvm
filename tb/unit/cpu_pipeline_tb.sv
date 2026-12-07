`timescale 1ns/1ps

module cpu_pipeline_tb;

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
    logic [7:0] dmem [0:255];
    logic [7:0] aligned_addr;

    integer i;

    cpu_pipeline dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .instruction(instruction),
        .imem_addr  (imem_addr),
        .dmem_rdata (dmem_rdata),
        .dmem_addr  (dmem_addr),
        .dmem_wdata (dmem_wdata),
        .dmem_wstrb (dmem_wstrb),
        .dmem_we    (dmem_we),
        .dmem_re    (dmem_re)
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

    function automatic word_t enc_r(
        input logic [6:0] funct7,
        input reg_addr_t  rs2,
        input reg_addr_t  rs1,
        input logic [2:0] funct3,
        input reg_addr_t  rd,
        input logic [6:0] opcode
    );
        enc_r = {funct7, rs2, rs1, funct3, rd, opcode};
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
        if (imem_addr[31:9] == '0)
            instruction = imem[imem_addr[8:2]];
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

    initial begin
        for (i = 0; i < 128; i = i + 1)
            imem[i] = 32'h00000013;

        for (i = 0; i < 256; i = i + 1)
            dmem[i] = 8'h00;

        // Independent instructions first.
        imem[0] = enc_i(5, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);  // x1 = 5
        imem[1] = enc_i(7, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM);  // x2 = 7
        imem[2] = enc_i(9, 5'd0, 3'b000, 5'd3, OPCODE_OP_IMM);  // x3 = 9

        // NOP spacing allows x1/x2 to reach WB before ADD reads them.
        imem[3] = 32'h00000013;
        imem[4] = 32'h00000013;
        imem[5] = 32'h00000013;

        imem[6] = enc_r(
            7'b0000000, 5'd2, 5'd1, 3'b000, 5'd4, OPCODE_OP
        ); // x4 = x1 + x2 = 12

        // More spacing before store consumes x4.
        imem[7] = 32'h00000013;
        imem[8] = 32'h00000013;
        imem[9] = 32'h00000013;

        imem[10] = enc_s(64, 5'd4, 5'd0, 3'b010, OPCODE_STORE); // SW x4,64(x0)

        // Wait for store, then load it back.
        imem[11] = 32'h00000013;
        imem[12] = 32'h00000013;
        imem[13] = 32'h00000013;

        imem[14] = enc_i(64, 5'd0, 3'b010, 5'd5, OPCODE_LOAD); // LW x5,64(x0)

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        repeat (24) @(posedge clk);
        #1;

        if (dut.u_regfile.registers[1] !== 32'd5)
            $error("FAIL x1 expected 5 got=%h", dut.u_regfile.registers[1]);
        else
            $display("PASS x1 = 5");

        if (dut.u_regfile.registers[2] !== 32'd7)
            $error("FAIL x2 expected 7 got=%h", dut.u_regfile.registers[2]);
        else
            $display("PASS x2 = 7");

        if (dut.u_regfile.registers[3] !== 32'd9)
            $error("FAIL x3 expected 9 got=%h", dut.u_regfile.registers[3]);
        else
            $display("PASS x3 = 9");

        if (dut.u_regfile.registers[4] !== 32'd12)
            $error("FAIL x4 expected 12 got=%h", dut.u_regfile.registers[4]);
        else
            $display("PASS x4 = 12");

        if ({dmem[67],dmem[66],dmem[65],dmem[64]} !== 32'd12)
            $error("FAIL SW expected memory[64]=12");
        else
            $display("PASS SW stored 12");

        if (dut.u_regfile.registers[5] !== 32'd12)
            $error("FAIL x5 expected loaded 12 got=%h", dut.u_regfile.registers[5]);
        else
            $display("PASS LW loaded 12");

        $display("");
        $display("==============================================");
        $display("5-STAGE PIPELINE SMOKE TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
