`timescale 1ns/1ps
module alu_tb;
    import riscv_pkg::*;
    word_t operand_a, operand_b, result;
    alu_op_t alu_op;

    alu dut(.operand_a(operand_a),.operand_b(operand_b),.alu_op(alu_op),.result(result));

    task automatic check(input alu_op_t op,input word_t a,b,expected);
        operand_a=a; operand_b=b; alu_op=op; #1;
        if(result!==expected) $error("FAIL op=%s exp=%h got=%h",op.name(),expected,result);
        else $display("PASS op=%s result=%h",op.name(),result);
    endtask

    initial begin
        check(ALU_ADD,32'd10,32'd20,32'd30);
        check(ALU_SUB,32'd20,32'd7,32'd13);
        check(ALU_AND,32'hF0F0_F0F0,32'h0FF0_0FF0,32'h00F0_00F0);
        check(ALU_OR,32'hF000_F000,32'h0F00_0F00,32'hFF00_FF00);
        check(ALU_XOR,32'hFFFF_0000,32'h0F0F_0F0F,32'hF0F0_0F0F);
        check(ALU_SLL,32'd1,32'd4,32'd16);
        check(ALU_SRL,32'h8000_0000,32'd1,32'h4000_0000);
        check(ALU_SRA,32'h8000_0000,32'd1,32'hC000_0000);
        check(ALU_SLT,32'hFFFF_FFFF,32'd1,32'd1);
        check(ALU_SLTU,32'hFFFF_FFFF,32'd1,32'd0);
        $finish;
    end
endmodule
