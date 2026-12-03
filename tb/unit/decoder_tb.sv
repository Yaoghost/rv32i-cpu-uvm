`timescale 1ns/1ps

module decoder_tb;

    import riscv_pkg::*;

    word_t instruction;
    opcode_t opcode;
    reg_addr_t rd;
    logic [2:0] funct3;
    reg_addr_t rs1;
    reg_addr_t rs2;
    logic [6:0] funct7;

    decoder dut (
        .instruction (instruction),
        .opcode      (opcode),
        .rd          (rd),
        .funct3      (funct3),
        .rs1         (rs1),
        .rs2         (rs2),
        .funct7      (funct7)
    );

    initial begin
        instruction = {
            7'b0000000,
            5'd7,
            5'd6,
            3'b000,
            5'd5,
            7'b0110011
        };

        #1;
        assert(opcode == OPCODE_OP);
        assert(rd     == 5);
        assert(rs1    == 6);
        assert(rs2    == 7);
        assert(funct3 == 3'b000);
        assert(funct7 == 7'b0000000);

        instruction = {
            7'b0100000,
            5'd12,
            5'd11,
            3'b000,
            5'd10,
            7'b0110011
        };

        #1;
        assert(opcode == OPCODE_OP);
        assert(rd     == 10);
        assert(rs1    == 11);
        assert(rs2    == 12);
        assert(funct7 == 7'b0100000);

        instruction = {
            12'd10,
            5'd6,
            3'b000,
            5'd5,
            7'b0010011
        };

        #1;
        assert(opcode == OPCODE_OP_IMM);
        assert(rd     == 5);
        assert(rs1    == 6);

        $finish;
    end

endmodule
