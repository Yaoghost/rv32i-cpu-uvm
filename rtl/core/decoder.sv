module decoder
    import riscv_pkg::*;
(
    input  word_t      instruction,
    output opcode_t    opcode,
    output reg_addr_t  rd,
    output logic [2:0] funct3,
    output reg_addr_t  rs1,
    output reg_addr_t  rs2,
    output logic [6:0] funct7
);

    always_comb begin
        opcode = opcode_t'(instruction[6:0]);
        rd     = instruction[11:7];
        funct3 = instruction[14:12];
        rs1    = instruction[19:15];
        rs2    = instruction[24:20];
        funct7 = instruction[31:25];
    end

endmodule
