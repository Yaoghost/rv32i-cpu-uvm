`timescale 1ns/1ps

module pipeline_hazards_tb;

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
    integer load_use_stall_count;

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

    always @(posedge clk) begin
        if (rst_n && dut.load_use_stall)
            load_use_stall_count = load_use_stall_count + 1;
    end

    initial begin
        for (i = 0; i < 128; i = i + 1)
            imem[i] = 32'h00000013;

        for (i = 0; i < 256; i = i + 1)
            dmem[i] = 8'h00;

        load_use_stall_count = 0;

        // Back-to-back ALU dependencies: forwarding must resolve these.
        imem[0] = enc_i(5, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM); // x1=5
        imem[1] = enc_i(7, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM); // x2=7
        imem[2] = enc_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, OPCODE_OP); // x3=12
        imem[3] = enc_i(1, 5'd3, 3'b000, 5'd4, OPCODE_OP_IMM); // x4=13

        // Store-data forwarding: x4 has not reached the register file yet.
        imem[4] = enc_s(64, 5'd4, 5'd0, 3'b010, OPCODE_STORE); // mem[64]=13

        // Immediate load-use dependency: exactly one bubble is required.
        imem[5] = enc_i(64, 5'd0, 3'b010, 5'd5, OPCODE_LOAD); // x5=13
        imem[6] = enc_r(7'b0000000, 5'd1, 5'd5, 3'b000, 5'd6, OPCODE_OP); // x6=18

        // Back-to-back dependency after the stalled instruction.
        imem[7] = enc_r(7'b0000000, 5'd2, 5'd6, 3'b000, 5'd7, OPCODE_OP); // x7=25

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        repeat (18) @(posedge clk);
        #1;

        if (dut.u_regfile.registers[3] !== 32'd12)
            $error("FAIL forwarding x3 expected 12 got=%0d", dut.u_regfile.registers[3]);
        else
            $display("PASS EX/MEM and MEM/WB forwarding produced x3=12");

        if (dut.u_regfile.registers[4] !== 32'd13)
            $error("FAIL forwarding x4 expected 13 got=%0d", dut.u_regfile.registers[4]);
        else
            $display("PASS back-to-back ALU forwarding produced x4=13");

        if ({dmem[67],dmem[66],dmem[65],dmem[64]} !== 32'd13)
            $error("FAIL store-data forwarding expected memory[64]=13");
        else
            $display("PASS store-data forwarding wrote 13");

        if (dut.u_regfile.registers[5] !== 32'd13)
            $error("FAIL load x5 expected 13 got=%0d", dut.u_regfile.registers[5]);
        else
            $display("PASS load produced x5=13");

        if (dut.u_regfile.registers[6] !== 32'd18)
            $error("FAIL load-use handling x6 expected 18 got=%0d", dut.u_regfile.registers[6]);
        else
            $display("PASS load-use stall + WB forwarding produced x6=18");

        if (dut.u_regfile.registers[7] !== 32'd25)
            $error("FAIL post-stall forwarding x7 expected 25 got=%0d", dut.u_regfile.registers[7]);
        else
            $display("PASS forwarding after stall produced x7=25");

        if (load_use_stall_count !== 1)
            $error("FAIL expected exactly 1 load-use stall, got %0d", load_use_stall_count);
        else
            $display("PASS exactly one load-use stall inserted");

        $display("");
        $display("==============================================");
        $display("PIPELINE FORWARDING / HAZARD TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
