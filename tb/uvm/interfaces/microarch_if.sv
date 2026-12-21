interface microarch_if(input logic clk);
    logic rst_n;

    logic id_ex_valid;
    logic load_use_stall;
    logic control_flush;
    logic branch_valid_ex;
    logic branch_taken_ex;
    logic take_branch_ex;
    logic take_jump_ex;

    logic [1:0] forward_a_ex;
    logic [1:0] forward_b_ex;
endinterface
