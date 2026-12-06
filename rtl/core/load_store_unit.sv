module load_store_unit
    import riscv_pkg::*;
(
    input  logic       is_load,
    input  logic       is_store,
    input  logic [2:0] funct3,
    input  logic [1:0] addr_offset,
    input  word_t      rs2_data,
    input  word_t      mem_rdata,

    output word_t      load_data,
    output word_t      mem_wdata,
    output logic [3:0] mem_wstrb,
    output logic       illegal_mem_op,
    output logic       misaligned_access
);

    logic [7:0]  selected_byte;
    logic [15:0] selected_half;
    logic        half_access;
    logic        word_access;

    always_comb begin
        load_data         = '0;
        mem_wdata         = '0;
        mem_wstrb         = 4'b0000;
        selected_byte     = 8'b0;
        selected_half     = 16'b0;
        illegal_mem_op    = 1'b0;
        misaligned_access = 1'b0;
        half_access       = 1'b0;
        word_access       = 1'b0;

        case (addr_offset)
            2'b00: selected_byte = mem_rdata[7:0];
            2'b01: selected_byte = mem_rdata[15:8];
            2'b10: selected_byte = mem_rdata[23:16];
            2'b11: selected_byte = mem_rdata[31:24];
        endcase

        if (addr_offset[1] == 1'b0)
            selected_half = mem_rdata[15:0];
        else
            selected_half = mem_rdata[31:16];

        if (is_load) begin
            case (funct3)
                3'b000: load_data = {{24{selected_byte[7]}}, selected_byte}; // LB

                3'b001: begin // LH
                    half_access = 1'b1;
                    load_data = {{16{selected_half[15]}}, selected_half};
                end

                3'b010: begin // LW
                    word_access = 1'b1;
                    load_data = mem_rdata;
                end

                3'b100: load_data = {24'b0, selected_byte}; // LBU

                3'b101: begin // LHU
                    half_access = 1'b1;
                    load_data = {16'b0, selected_half};
                end

                default: begin
                    load_data      = '0;
                    illegal_mem_op = 1'b1;
                end
            endcase
        end

        if (is_store) begin
            case (funct3)
                3'b000: begin // SB
                    mem_wdata = {4{rs2_data[7:0]}};
                    case (addr_offset)
                        2'b00: mem_wstrb = 4'b0001;
                        2'b01: mem_wstrb = 4'b0010;
                        2'b10: mem_wstrb = 4'b0100;
                        2'b11: mem_wstrb = 4'b1000;
                    endcase
                end

                3'b001: begin // SH
                    half_access = 1'b1;
                    mem_wdata = {2{rs2_data[15:0]}};
                    mem_wstrb = addr_offset[1] ? 4'b1100 : 4'b0011;
                end

                3'b010: begin // SW
                    word_access = 1'b1;
                    mem_wdata = rs2_data;
                    mem_wstrb = 4'b1111;
                end

                default: begin
                    mem_wstrb      = 4'b0000;
                    illegal_mem_op = 1'b1;
                end
            endcase
        end

        if ((half_access && addr_offset[0]) ||
            (word_access && (addr_offset != 2'b00))) begin
            misaligned_access = 1'b1;
            load_data         = '0;
            mem_wstrb         = 4'b0000;
        end
    end

endmodule
