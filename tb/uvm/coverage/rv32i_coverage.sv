class rv32i_coverage extends uvm_subscriber #(retire_item);

    `uvm_component_utils(rv32i_coverage)

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic       bit30;

    riscv_pkg::reg_addr_t rd;
    riscv_pkg::reg_addr_t rs1;
    riscv_pkg::reg_addr_t rs2;

    logic uses_rd;
    logic uses_rs1;
    logic uses_rs2;

    logic rd_we;
    logic mem_we;

    int unsigned sample_count;

    covergroup retire_cg;
        option.per_instance = 1;

        opcode_cp: coverpoint opcode {
            bins load     = {riscv_pkg::OPCODE_LOAD};
            bins op_imm   = {riscv_pkg::OPCODE_OP_IMM};
            bins auipc    = {riscv_pkg::OPCODE_AUIPC};
            bins store    = {riscv_pkg::OPCODE_STORE};
            bins op       = {riscv_pkg::OPCODE_OP};
            bins lui      = {riscv_pkg::OPCODE_LUI};
            bins branch   = {riscv_pkg::OPCODE_BRANCH};
            bins jalr     = {riscv_pkg::OPCODE_JALR};
            bins jal      = {riscv_pkg::OPCODE_JAL};
            bins misc_mem = {riscv_pkg::OPCODE_MISC_MEM};
            bins system   = {riscv_pkg::OPCODE_SYSTEM};
        }

        op_cp: coverpoint {bit30, funct3}
            iff (opcode == riscv_pkg::OPCODE_OP) {
            bins add  = {4'b0000};
            bins sub  = {4'b1000};
            bins sll  = {4'b0001};
            bins slt  = {4'b0010};
            bins sltu = {4'b0011};
            bins xor_ = {4'b0100};
            bins srl  = {4'b0101};
            bins sra  = {4'b1101};
            bins or_  = {4'b0110};
            bins and_ = {4'b0111};
        }

        op_imm_cp: coverpoint funct3
            iff (opcode == riscv_pkg::OPCODE_OP_IMM) {
            bins addi  = {3'b000};
            bins slli  = {3'b001};
            bins slti  = {3'b010};
            bins sltiu = {3'b011};
            bins xori  = {3'b100};
            bins shift_right = {3'b101};
            bins ori   = {3'b110};
            bins andi  = {3'b111};
        }

        op_imm_shift_cp: coverpoint {bit30, funct3}
            iff ((opcode == riscv_pkg::OPCODE_OP_IMM) &&
                 (funct3 == 3'b101)) {
            bins srli = {4'b0101};
            bins srai = {4'b1101};
        }

        load_cp: coverpoint funct3
            iff (opcode == riscv_pkg::OPCODE_LOAD) {
            bins lb  = {3'b000};
            bins lh  = {3'b001};
            bins lw  = {3'b010};
            bins lbu = {3'b100};
            bins lhu = {3'b101};
        }

        store_cp: coverpoint funct3
            iff (opcode == riscv_pkg::OPCODE_STORE) {
            bins sb = {3'b000};
            bins sh = {3'b001};
            bins sw = {3'b010};
        }

        branch_cp: coverpoint funct3
            iff (opcode == riscv_pkg::OPCODE_BRANCH) {
            bins beq  = {3'b000};
            bins bne  = {3'b001};
            bins blt  = {3'b100};
            bins bge  = {3'b101};
            bins bltu = {3'b110};
            bins bgeu = {3'b111};
        }

        rd_cp: coverpoint rd iff (uses_rd) {
            bins regs[] = {[0:31]};
        }

        rs1_cp: coverpoint rs1 iff (uses_rs1) {
            bins regs[] = {[0:31]};
        }

        rs2_cp: coverpoint rs2 iff (uses_rs2) {
            bins regs[] = {[0:31]};
        }

        rd_write_cp: coverpoint rd_we;
        mem_write_cp: coverpoint mem_we;
    endgroup

    function new(string name = "rv32i_coverage",
                 uvm_component parent = null);
        super.new(name, parent);
        retire_cg = new();
        sample_count = 0;
    endfunction

    function void write(retire_item t);
        opcode = t.instruction[6:0];
        rd     = t.instruction[11:7];
        funct3 = t.instruction[14:12];
        rs1    = t.instruction[19:15];
        rs2    = t.instruction[24:20];
        bit30  = t.instruction[30];

        rd_we  = t.rd_we;
        mem_we = t.mem_we;

        uses_rd = (opcode == riscv_pkg::OPCODE_OP)     ||
                  (opcode == riscv_pkg::OPCODE_OP_IMM) ||
                  (opcode == riscv_pkg::OPCODE_LOAD)   ||
                  (opcode == riscv_pkg::OPCODE_LUI)    ||
                  (opcode == riscv_pkg::OPCODE_AUIPC)  ||
                  (opcode == riscv_pkg::OPCODE_JAL)    ||
                  (opcode == riscv_pkg::OPCODE_JALR);

        uses_rs1 = (opcode == riscv_pkg::OPCODE_OP)     ||
                   (opcode == riscv_pkg::OPCODE_OP_IMM) ||
                   (opcode == riscv_pkg::OPCODE_LOAD)   ||
                   (opcode == riscv_pkg::OPCODE_STORE)  ||
                   (opcode == riscv_pkg::OPCODE_BRANCH) ||
                   (opcode == riscv_pkg::OPCODE_JALR);

        uses_rs2 = (opcode == riscv_pkg::OPCODE_OP)     ||
                   (opcode == riscv_pkg::OPCODE_STORE)  ||
                   (opcode == riscv_pkg::OPCODE_BRANCH);

        retire_cg.sample();
        sample_count++;
    endfunction

    function void report_phase(uvm_phase phase);
        real coverage_pct;

        super.report_phase(phase);
        coverage_pct = retire_cg.get_inst_coverage();

        `uvm_info(
            "COV_SUMMARY",
            $sformatf(
                "Retirement functional coverage: %0.2f%% across %0d retired instructions",
                coverage_pct,
                sample_count
            ),
            UVM_LOW
        )
    endfunction

endclass
