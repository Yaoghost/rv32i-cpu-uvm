`timescale 1ns/1ps

module rv32i_integer_regression_tb;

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

    word_t imem [0:255];
    logic [7:0] dmem [0:255];
    logic [7:0] aligned_addr;

    integer i;
    integer pc_idx;
    integer auipc_pc;
    integer jal_pc;
    integer jalr_pc;
    integer jalr_target;

    cpu_single_cycle dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .instruction     (instruction),
        .imem_addr       (imem_addr),
        .dmem_rdata      (dmem_rdata),
        .dmem_addr       (dmem_addr),
        .dmem_wdata      (dmem_wdata),
        .dmem_wstrb      (dmem_wstrb),
        .dmem_we         (dmem_we),
        .dmem_re         (dmem_re),
        .illegal_instr_o (illegal_instr_o)
    );

    always #5 clk = ~clk;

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
                imm13[12],
                imm13[10:5],
                rs2,
                rs1,
                funct3,
                imm13[4:1],
                imm13[11],
                opcode
            };
        end
    endfunction

    function automatic word_t enc_u(
        input logic [19:0] imm20,
        input reg_addr_t   rd,
        input logic [6:0]  opcode
    );
        enc_u = {imm20, rd, opcode};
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
                imm21[20],
                imm21[10:1],
                imm21[11],
                imm21[19:12],
                rd,
                opcode
            };
        end
    endfunction

    task automatic emit(input word_t instr);
        begin
            imem[pc_idx] = instr;
            pc_idx = pc_idx + 1;
        end
    endtask

    task automatic check_reg(
        input integer reg_num,
        input word_t expected,
        input string name
    );
        begin
            if (dut.u_regfile.registers[reg_num] !== expected) begin
                $error(
                    "FAIL %-6s x%0d expected=%h got=%h",
                    name,
                    reg_num,
                    expected,
                    dut.u_regfile.registers[reg_num]
                );
            end
            else begin
                $display(
                    "PASS %-6s x%0d = %h",
                    name,
                    reg_num,
                    dut.u_regfile.registers[reg_num]
                );
            end
        end
    endtask

    always_comb begin
        if (imem_addr[31:10] == '0)
            instruction = imem[imem_addr[9:2]];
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

    always @(posedge clk) begin
        if (rst_n && dmem_we) begin
            if (dmem_wstrb[0]) dmem[aligned_addr]     <= dmem_wdata[7:0];
            if (dmem_wstrb[1]) dmem[aligned_addr + 1] <= dmem_wdata[15:8];
            if (dmem_wstrb[2]) dmem[aligned_addr + 2] <= dmem_wdata[23:16];
            if (dmem_wstrb[3]) dmem[aligned_addr + 3] <= dmem_wdata[31:24];
        end
    end

    initial begin
        for (i = 0; i < 256; i = i + 1) begin
            imem[i] = 32'h00000013;
            dmem[i] = 8'h00;
        end

        // Load test pattern at byte address 64:
        // word = 0x80FF_7F01
        dmem[64] = 8'h01;
        dmem[65] = 8'h7F;
        dmem[66] = 8'hFF;
        dmem[67] = 8'h80;

        pc_idx = 0;

        // ------------------------------------------------------------
        // Register-register ALU instructions
        // ------------------------------------------------------------
        emit(enc_i(5,   5'd0, 3'b000, 5'd1,  OPCODE_OP_IMM)); // ADDI x1,x0,5
        emit(enc_i(7,   5'd0, 3'b000, 5'd2,  OPCODE_OP_IMM)); // ADDI x2,x0,7
        emit(enc_i(-1,  5'd0, 3'b000, 5'd20, OPCODE_OP_IMM)); // x20 = -1

        emit(enc_r(7'b0000000, 5'd2,  5'd1,  3'b000, 5'd3,  OPCODE_OP)); // ADD
        emit(enc_r(7'b0100000, 5'd1,  5'd2,  3'b000, 5'd4,  OPCODE_OP)); // SUB
        emit(enc_r(7'b0000000, 5'd1,  5'd1,  3'b001, 5'd5,  OPCODE_OP)); // SLL
        emit(enc_r(7'b0000000, 5'd1,  5'd20, 3'b010, 5'd6,  OPCODE_OP)); // SLT
        emit(enc_r(7'b0000000, 5'd1,  5'd20, 3'b011, 5'd7,  OPCODE_OP)); // SLTU
        emit(enc_r(7'b0000000, 5'd2,  5'd1,  3'b100, 5'd8,  OPCODE_OP)); // XOR
        emit(enc_r(7'b0000000, 5'd1,  5'd20, 3'b101, 5'd9,  OPCODE_OP)); // SRL
        emit(enc_r(7'b0100000, 5'd1,  5'd20, 3'b101, 5'd10, OPCODE_OP)); // SRA
        emit(enc_r(7'b0000000, 5'd2,  5'd1,  3'b110, 5'd11, OPCODE_OP)); // OR
        emit(enc_r(7'b0000000, 5'd2,  5'd1,  3'b111, 5'd12, OPCODE_OP)); // AND

        // ------------------------------------------------------------
        // Immediate ALU instructions
        // ------------------------------------------------------------
        emit(enc_i(-2,    5'd1,  3'b000, 5'd13, OPCODE_OP_IMM)); // ADDI
        emit(enc_i(0,     5'd20, 3'b010, 5'd14, OPCODE_OP_IMM)); // SLTI
        emit(enc_i(1,     5'd20, 3'b011, 5'd15, OPCODE_OP_IMM)); // SLTIU
        emit(enc_i(3,     5'd1,  3'b100, 5'd16, OPCODE_OP_IMM)); // XORI
        emit(enc_i(8,     5'd1,  3'b110, 5'd17, OPCODE_OP_IMM)); // ORI
        emit(enc_i(6,     5'd2,  3'b111, 5'd18, OPCODE_OP_IMM)); // ANDI
        emit(enc_i(2,     5'd1,  3'b001, 5'd19, OPCODE_OP_IMM)); // SLLI
        emit(enc_i(4,     5'd20, 3'b101, 5'd21, OPCODE_OP_IMM)); // SRLI
        emit(enc_i(12'h404,5'd20,3'b101, 5'd22, OPCODE_OP_IMM)); // SRAI

        // ------------------------------------------------------------
        // Upper-immediate instructions
        // ------------------------------------------------------------
        emit(enc_u(20'h12345, 5'd23, OPCODE_LUI));

        auipc_pc = pc_idx * 4;
        emit(enc_u(20'h00001, 5'd24, OPCODE_AUIPC));

        // ------------------------------------------------------------
        // Loads
        // ------------------------------------------------------------
        emit(enc_i(64, 5'd0, 3'b000, 5'd25, OPCODE_LOAD)); // LB  +1
        emit(enc_i(66, 5'd0, 3'b000, 5'd26, OPCODE_LOAD)); // LB  -1
        emit(enc_i(66, 5'd0, 3'b100, 5'd27, OPCODE_LOAD)); // LBU 255
        emit(enc_i(64, 5'd0, 3'b001, 5'd28, OPCODE_LOAD)); // LH  0x7F01
        emit(enc_i(66, 5'd0, 3'b101, 5'd29, OPCODE_LOAD)); // LHU 0x80FF
        emit(enc_i(64, 5'd0, 3'b010, 5'd30, OPCODE_LOAD)); // LW

        // ------------------------------------------------------------
        // Stores
        // ------------------------------------------------------------
        emit(enc_s(80, 5'd2,  5'd0, 3'b000, OPCODE_STORE)); // SB x2
        emit(enc_s(82, 5'd3,  5'd0, 3'b001, OPCODE_STORE)); // SH x3
        emit(enc_s(84, 5'd23, 5'd0, 3'b010, OPCODE_STORE)); // SW x23

        // ------------------------------------------------------------
        // All six conditional branch types.
        // Each correct taken branch skips a failure write to x31.
        // ------------------------------------------------------------
        emit(enc_i(0, 5'd0, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd2,  5'd2,  3'b000, OPCODE_BRANCH)); // BEQ
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd1,  5'd2,  3'b001, OPCODE_BRANCH)); // BNE
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd1,  5'd20, 3'b100, OPCODE_BRANCH)); // BLT signed
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd1,  5'd2,  3'b101, OPCODE_BRANCH)); // BGE signed
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd20, 5'd1,  3'b110, OPCODE_BRANCH)); // BLTU: 5 < 0xFFFFFFFF
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        emit(enc_b(8, 5'd1,  5'd20, 3'b111, OPCODE_BRANCH)); // BGEU: 0xFFFFFFFF >= 5
        emit(enc_i(1, 5'd31, 3'b000, 5'd31, OPCODE_OP_IMM));

        // ------------------------------------------------------------
        // JAL: link in x1, skip failure write, land on x2=42.
        // ------------------------------------------------------------
        jal_pc = pc_idx * 4;
        emit(enc_j(8, 5'd1, OPCODE_JAL));
        emit(enc_i(99, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM));
        emit(enc_i(42, 5'd0, 3'b000, 5'd2, OPCODE_OP_IMM));

        // ------------------------------------------------------------
        // JALR: x3 holds target address, x4 receives link address.
        // ------------------------------------------------------------
        jalr_target = (pc_idx + 3) * 4;
        emit(enc_i(jalr_target, 5'd0, 3'b000, 5'd3, OPCODE_OP_IMM));
        jalr_pc = pc_idx * 4;
        emit(enc_i(0, 5'd3, 3'b000, 5'd4, OPCODE_JALR));
        emit(enc_i(99, 5'd0, 3'b000, 5'd5, OPCODE_OP_IMM));
        emit(enc_i(43, 5'd0, 3'b000, 5'd5, OPCODE_OP_IMM));

        // Let the CPU run into NOPs after the program.
        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        repeat (100) @(posedge clk);
        #1;

        // R-type results that remain live.
        check_reg(6,  32'd1,          "SLT");
        check_reg(7,  32'd0,          "SLTU");
        check_reg(8,  32'd2,          "XOR");
        check_reg(9,  32'h07FF_FFFF,  "SRL");
        check_reg(10, 32'hFFFF_FFFF,  "SRA");
        check_reg(11, 32'd7,          "OR");
        check_reg(12, 32'd5,          "AND");

        // I-type results.
        check_reg(13, 32'd3,          "ADDI");
        check_reg(14, 32'd1,          "SLTI");
        check_reg(15, 32'd0,          "SLTIU");
        check_reg(16, 32'd6,          "XORI");
        check_reg(17, 32'd13,         "ORI");
        check_reg(18, 32'd6,          "ANDI");
        check_reg(19, 32'd20,         "SLLI");
        check_reg(21, 32'h0FFF_FFFF,  "SRLI");
        check_reg(22, 32'hFFFF_FFFF,  "SRAI");

        check_reg(23, 32'h1234_5000,  "LUI");
        check_reg(24, auipc_pc + 32'h0000_1000, "AUIPC");

        check_reg(25, 32'h0000_0001,  "LB+");
        check_reg(26, 32'hFFFF_FFFF,  "LB-");
        check_reg(27, 32'h0000_00FF,  "LBU");
        check_reg(28, 32'h0000_7F01,  "LH");
        check_reg(29, 32'h0000_80FF,  "LHU");
        check_reg(30, 32'h80FF_7F01,  "LW");

        if (dmem[80] !== 8'h07)
            $error("FAIL SB expected dmem[80]=07 got=%h", dmem[80]);
        else
            $display("PASS SB     dmem[80] = %h", dmem[80]);

        if ({dmem[83], dmem[82]} !== 16'h000C)
            $error("FAIL SH expected 000C got=%h", {dmem[83], dmem[82]});
        else
            $display("PASS SH     = %h", {dmem[83], dmem[82]});

        if ({dmem[87], dmem[86], dmem[85], dmem[84]} !== 32'h1234_5000)
            $error("FAIL SW expected 12345000 got=%h",
                   {dmem[87], dmem[86], dmem[85], dmem[84]});
        else
            $display("PASS SW     = %h",
                     {dmem[87], dmem[86], dmem[85], dmem[84]});

        check_reg(31, 32'd0, "BRANCH");

        if (dut.u_regfile.registers[1] !== (jal_pc + 4))
            $error("FAIL JAL link expected=%h got=%h",
                   jal_pc + 4, dut.u_regfile.registers[1]);
        else
            $display("PASS JAL    link=%h", dut.u_regfile.registers[1]);

        check_reg(2, 32'd42, "JAL");

        if (dut.u_regfile.registers[4] !== (jalr_pc + 4))
            $error("FAIL JALR link expected=%h got=%h",
                   jalr_pc + 4, dut.u_regfile.registers[4]);
        else
            $display("PASS JALR   link=%h", dut.u_regfile.registers[4]);

        check_reg(5, 32'd43, "JALR");

        if (illegal_instr_o)
            $error("FAIL unexpected illegal instruction at end of regression");

        $display("");
        $display("==============================================");
        $display("RV32I INTEGER REGRESSION COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
