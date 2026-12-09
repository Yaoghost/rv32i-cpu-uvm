class retire_item extends uvm_sequence_item;

    riscv_pkg::word_t     pc;
    riscv_pkg::word_t     instruction;

    logic                 rd_we;
    riscv_pkg::reg_addr_t rd;
    riscv_pkg::word_t     rd_data;

    logic                 mem_we;
    riscv_pkg::word_t     mem_addr;
    riscv_pkg::word_t     mem_wdata;
    logic [3:0]           mem_wstrb;

    `uvm_object_utils_begin(retire_item)
        `uvm_field_int(pc,          UVM_DEFAULT)
        `uvm_field_int(instruction, UVM_DEFAULT)
        `uvm_field_int(rd_we,       UVM_DEFAULT)
        `uvm_field_int(rd,          UVM_DEFAULT)
        `uvm_field_int(rd_data,     UVM_DEFAULT)
        `uvm_field_int(mem_we,      UVM_DEFAULT)
        `uvm_field_int(mem_addr,    UVM_DEFAULT)
        `uvm_field_int(mem_wdata,   UVM_DEFAULT)
        `uvm_field_int(mem_wstrb,   UVM_DEFAULT)
    `uvm_object_utils_end

    function new(string name = "retire_item");
        super.new(name);
    endfunction

endclass
