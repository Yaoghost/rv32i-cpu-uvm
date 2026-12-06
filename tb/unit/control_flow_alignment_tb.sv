`timescale 1ns/1ps

module control_flow_alignment_tb;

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
    assign dmem_rdata = '0;

    function automatic word_t enc_i(
        input integer imm,
        input reg_addr_t rs1,
        input logic [2:0] funct3,
        input reg_addr_t rd,
        input logic [6:0] opcode
    );
        logic [11:0] imm12;
        begin
            imm12 = imm[11:0];
            enc_i = {imm12, rs1, funct3, rd, opcode};
        end
    endfunction

    function automatic word_t enc_b(
        input integer imm,
        input reg_addr_t rs2,
        input reg_addr_t rs1,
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
        input integer imm,
        input reg_addr_t rd,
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

    task automatic clear_imem;
        begin
            for (i = 0; i < 128; i = i + 1)
                imem[i] = 32'h00000013;
            imem[64] = enc_i(77, 5'd0, 3'b000, 5'd10, OPCODE_OP_IMM);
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

    task automatic check_misaligned_trap(input string name);
        begin
            repeat (4) @(posedge clk);
            #1;

            if (mepc_o !== 32'h0000_0004)
                $error("FAIL %s mepc expected 4 got=%h", name, mepc_o);
            else if (mcause_o !== 32'd0)
                $error("FAIL %s mcause expected 0 got=%0d", name, mcause_o);
            else if (dut.u_regfile.registers[10] !== 32'd77)
                $error("FAIL %s trap handler not reached", name);
            else
                $display("PASS %-8s instruction-address-misaligned trap", name);
        end
    endtask

    initial begin
        // Taken branch to PC+2 is invalid in RV32I (IALIGN=32).
        clear_imem();
        imem[0] = enc_i(1, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1] = enc_b(2, 5'd1, 5'd1, 3'b000, OPCODE_BRANCH);
        reset_cpu();
        check_misaligned_trap("BRANCH");

        // JAL to PC+2 is also invalid.
        clear_imem();
        imem[0] = enc_i(1, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1] = enc_j(2, 5'd5, OPCODE_JAL);
        reset_cpu();
        check_misaligned_trap("JAL");

        // JALR clears bit 0, but target 0x6 still violates 4-byte alignment.
        clear_imem();
        imem[0] = enc_i(6, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1] = enc_i(0, 5'd1, 3'b000, 5'd5, OPCODE_JALR);
        reset_cpu();
        check_misaligned_trap("JALR");

        // JALR with funct3 != 000 must be an illegal instruction.
        clear_imem();
        imem[0] = enc_i(8, 5'd0, 3'b000, 5'd1, OPCODE_OP_IMM);
        imem[1] = enc_i(0, 5'd1, 3'b001, 5'd5, OPCODE_JALR);
        reset_cpu();
        repeat (4) @(posedge clk);
        #1;

        if (mepc_o !== 32'h0000_0004)
            $error("FAIL JALR-ILLEGAL mepc expected 4 got=%h", mepc_o);
        else if (mcause_o !== 32'd2)
            $error("FAIL JALR-ILLEGAL mcause expected 2 got=%0d", mcause_o);
        else
            $display("PASS JALR invalid funct3 traps as illegal instruction");

        $display("");
        $display("==============================================");
        $display("CONTROL-FLOW ALIGNMENT TEST COMPLETE");
        $display("==============================================");
        $finish;
    end

endmodule
