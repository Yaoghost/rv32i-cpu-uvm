`timescale 1ns/1ps

module immediate_gen_tb;

    import riscv_pkg::*;

    word_t instruction;
    imm_type_t imm_type;
    word_t immediate;

    immediate_gen dut (
        .instruction (instruction),
        .imm_type    (imm_type),
        .immediate   (immediate)
    );

    task automatic check_imm(
        input imm_type_t type_i,
        input word_t instruction_i,
        input word_t expected
    );
        imm_type    = type_i;
        instruction = instruction_i;
        #1;

        if (immediate !== expected)
            $error("FAILED: type=%s instruction=%h expected=%h got=%h",
                   type_i.name(), instruction_i, expected, immediate);
        else
            $display("PASS: type=%s immediate=%h",
                     type_i.name(), immediate);
    endtask

    initial begin
        instruction = '0;
        instruction[31:20] = 12'd20;
        check_imm(IMM_I, instruction, 32'd20);

        instruction = '0;
        instruction[31:20] = 12'hFEC;
        check_imm(IMM_I, instruction, 32'hFFFF_FFEC);

        instruction = '0;
        instruction[31:25] = 7'b0000000;
        instruction[11:7]  = 5'b01100;
        check_imm(IMM_S, instruction, 32'd12);

        instruction = '0;
        instruction[11:8] = 4'b1000;
        check_imm(IMM_B, instruction, 32'd16);

        instruction = '0;
        instruction[31:12] = 20'h12345;
        check_imm(IMM_U, instruction, 32'h1234_5000);

        instruction = '0;
        instruction[25] = 1'b1;
        check_imm(IMM_J, instruction, 32'd32);

        $finish;
    end

endmodule
