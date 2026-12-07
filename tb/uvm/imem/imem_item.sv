class imem_item extends uvm_sequence_item;

    rand riscv_pkg::word_t address;
         riscv_pkg::word_t instruction;

    `uvm_object_utils_begin(imem_item)
        `uvm_field_int(address,     UVM_DEFAULT)
        `uvm_field_int(instruction, UVM_DEFAULT)
    `uvm_object_utils_end

    function new(string name = "imem_item");
        super.new(name);
    endfunction

endclass
