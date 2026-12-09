class dmem_item extends uvm_sequence_item;

    rand riscv_pkg::word_t address;
    rand riscv_pkg::word_t write_data;
         riscv_pkg::word_t read_data;
    rand logic [3:0]        write_strobe;
         logic              is_read;
         logic              is_write;

    `uvm_object_utils_begin(dmem_item)
        `uvm_field_int(address,      UVM_DEFAULT)
        `uvm_field_int(write_data,   UVM_DEFAULT)
        `uvm_field_int(read_data,    UVM_DEFAULT)
        `uvm_field_int(write_strobe, UVM_DEFAULT)
        `uvm_field_int(is_read,      UVM_DEFAULT)
        `uvm_field_int(is_write,     UVM_DEFAULT)
    `uvm_object_utils_end

    function new(string name = "dmem_item");
        super.new(name);
    endfunction

endclass
