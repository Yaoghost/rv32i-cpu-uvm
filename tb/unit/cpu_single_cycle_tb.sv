`timescale 1ns/1ps

module cpu_single_cycle_tb;

    import riscv_pkg::*;

    logic clk = 0;
    logic rst_n = 0;

    word_t instruction;
    word_t imem_addr;

    word_t dmem_rdata;
    word_t dmem_addr;
    word_t dmem_wdata;
    logic [3:0] dmem_wstrb;
    logic dmem_we;
    logic dmem_re;

    logic illegal_instr_o;

    word_t data_mem_word0;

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

    always_comb begin
        case (imem_addr)
            32'd0:  instruction = 32'h00500093; // addi x1, x0, 5
            32'd4:  instruction = 32'h00700113; // addi x2, x0, 7
            32'd8:  instruction = 32'h002081B3; // add  x3, x1, x2
            32'd12: instruction = 32'h00302023; // sw   x3, 0(x0)
            32'd16: instruction = 32'h00002203; // lw   x4, 0(x0)
            32'd20: instruction = 32'h00418463; // beq  x3, x4, +8
            32'd24: instruction = 32'h06300293; // addi x5, x0, 99 (skip)
            32'd28: instruction = 32'h02A00293; // addi x5, x0, 42
            default: instruction = 32'h00000013; // nop = addi x0,x0,0
        endcase
    end

    always_comb begin
        dmem_rdata = data_mem_word0;
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            data_mem_word0 <= '0;
        end
        else if (dmem_we && (dmem_addr[31:2] == 0)) begin
            if (dmem_wstrb[0]) data_mem_word0[7:0]   <= dmem_wdata[7:0];
            if (dmem_wstrb[1]) data_mem_word0[15:8]  <= dmem_wdata[15:8];
            if (dmem_wstrb[2]) data_mem_word0[23:16] <= dmem_wdata[23:16];
            if (dmem_wstrb[3]) data_mem_word0[31:24] <= dmem_wdata[31:24];
        end
    end

    initial begin
        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        repeat (9) @(posedge clk);
        #1;

        assert(data_mem_word0 == 32'd12)
            else $error("Memory expected 12, got %0d", data_mem_word0);

        assert(dut.u_regfile.registers[3] == 32'd12)
            else $error("x3 expected 12");

        assert(dut.u_regfile.registers[4] == 32'd12)
            else $error("x4 expected 12");

        assert(dut.u_regfile.registers[5] == 32'd42)
            else $error("x5 expected 42; branch may have failed");

        assert(!illegal_instr_o)
            else $error("Unexpected illegal instruction");

        $display("PASS: single-cycle CPU smoke test");
        $finish;
    end

endmodule
