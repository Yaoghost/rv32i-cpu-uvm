.PHONY: alu regfile imm decoder control cpu rv32i-regression misaligned trap system control-flow pipeline-regs pipeline pipeline-hazards pipeline-control pipeline-assertions uvm-imem uvm-test uvm-memory uvm-arithmetic uvm-forwarding uvm-branch uvm-jump uvm-random-alu uvm-coverage-closure uvm-microarch-closure uvm-regression ooo-uvm-test ooo-uvm ooo-trap ooo-regression full-regression clean

alu:
	xrun -sv rtl/riscv_pkg.sv rtl/core/alu.sv tb/unit/alu_tb.sv

regfile:
	xrun -sv rtl/riscv_pkg.sv rtl/core/register_file.sv tb/unit/register_file_tb.sv

imm:
	xrun -sv rtl/riscv_pkg.sv rtl/core/immediate_gen.sv tb/unit/immediate_gen_tb.sv

decoder:
	xrun -sv rtl/riscv_pkg.sv rtl/core/decoder.sv tb/unit/decoder_tb.sv

control:
	xrun -sv rtl/riscv_pkg.sv rtl/core/control_unit.sv tb/unit/control_unit_tb.sv

clean:
	rm -rf xcelium.d xrun.history xrun.log waves.shm

cpu:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/next_pc_logic.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/exception_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/cpu_single_cycle.sv \
		tb/unit/cpu_single_cycle_tb.sv

rv32i-regression:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/next_pc_logic.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/exception_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/cpu_single_cycle.sv \
		tb/unit/rv32i_integer_regression_tb.sv \
		-top rv32i_integer_regression_tb

misaligned:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/load_store_unit.sv \
		tb/unit/misaligned_access_tb.sv \
		-top misaligned_access_tb

trap:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/next_pc_logic.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/exception_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/cpu_single_cycle.sv \
		tb/unit/trap_exception_tb.sv \
		-top trap_exception_tb

system:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/next_pc_logic.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/exception_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/cpu_single_cycle.sv \
		tb/unit/system_instr_tb.sv \
		-top system_instr_tb

control-flow:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/next_pc_logic.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/exception_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/cpu_single_cycle.sv \
		tb/unit/control_flow_alignment_tb.sv \
		-top control_flow_alignment_tb

pipeline-regs:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		tb/unit/pipeline_regs_tb.sv \
		-top pipeline_regs_tb

pipeline:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/unit/cpu_pipeline_tb.sv \
		-top cpu_pipeline_tb

pipeline-hazards:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/unit/pipeline_hazards_tb.sv \
		-top pipeline_hazards_tb

pipeline-control:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/unit/pipeline_control_tb.sv \
		-top pipeline_control_tb

pipeline-assertions:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/assertions/pipeline_assertions.sv \
		tb/unit/pipeline_hazards_tb.sv \
		-top pipeline_hazards_tb

uvm-imem:
	xrun -uvm -sv \
		+incdir+tb/uvm/imem \
		+incdir+tb/uvm/env \
		+incdir+tb/uvm/sequences \
		+incdir+tb/uvm/tests \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/uvm/interfaces/imem_if.sv \
		tb/uvm/rv32i_uvm_pkg.sv \
		tb/uvm/top/uvm_imem_tb.sv \
		-top uvm_imem_tb

uvm-test:
	@if [ -z "$(TEST)" ]; then echo "Usage: make uvm-test TEST=<uvm_test_class>"; exit 2; fi
	xrun -uvm -sv \
		+UVM_TESTNAME=$(TEST) \
		+incdir+tb/uvm/imem \
		+incdir+tb/uvm/dmem \
		+incdir+tb/uvm/retire \
		+incdir+tb/uvm/refmodel \
		+incdir+tb/uvm/scoreboard \
		+incdir+tb/uvm/coverage \
		+incdir+tb/uvm/env \
		+incdir+tb/uvm/sequences \
		+incdir+tb/uvm/tests \
		rtl/riscv_pkg.sv \
		rtl/core/alu.sv \
		rtl/core/register_file.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/branch_unit.sv \
		rtl/core/pc_unit.sv \
		rtl/core/load_store_unit.sv \
		rtl/core/writeback_mux.sv \
		rtl/core/if_id_reg.sv \
		rtl/core/id_ex_reg.sv \
		rtl/core/ex_mem_reg.sv \
		rtl/core/mem_wb_reg.sv \
		rtl/core/forwarding_unit.sv \
		rtl/core/hazard_detection_unit.sv \
		rtl/core/cpu_pipeline.sv \
		tb/uvm/interfaces/imem_if.sv \
		tb/uvm/interfaces/dmem_if.sv \
		tb/uvm/interfaces/retire_if.sv \
		tb/uvm/interfaces/microarch_if.sv \
		tb/uvm/rv32i_uvm_pkg.sv \
		tb/uvm/top/uvm_memory_tb.sv \
		-top uvm_memory_tb

uvm-memory:
	$(MAKE) uvm-test TEST=rv32i_memory_smoke_test

uvm-arithmetic:
	$(MAKE) uvm-test TEST=rv32i_arithmetic_test

uvm-forwarding:
	$(MAKE) uvm-test TEST=rv32i_forwarding_test

uvm-branch:
	$(MAKE) uvm-test TEST=rv32i_branch_test

uvm-jump:
	$(MAKE) uvm-test TEST=rv32i_jump_test

uvm-random-alu:
	$(MAKE) uvm-test TEST=rv32i_random_alu_test

uvm-coverage-closure:
	$(MAKE) uvm-test TEST=rv32i_coverage_closure_test

uvm-microarch-closure:
	$(MAKE) uvm-test TEST=rv32i_microarch_closure_test

uvm-regression:
	$(MAKE) clean
	$(MAKE) uvm-memory
	$(MAKE) clean
	$(MAKE) uvm-arithmetic
	$(MAKE) clean
	$(MAKE) uvm-forwarding
	$(MAKE) clean
	$(MAKE) uvm-branch
	$(MAKE) clean
	$(MAKE) uvm-jump
	$(MAKE) clean
	$(MAKE) uvm-random-alu
	$(MAKE) clean
	$(MAKE) uvm-coverage-closure
	$(MAKE) clean
	$(MAKE) uvm-microarch-closure


ooo-uvm-test:
	@if [ -z "$(TEST)" ]; then echo "Usage: make ooo-uvm-test TEST=<uvm_test_class>"; exit 2; fi
	xrun -uvm -sv \
		+UVM_TESTNAME=$(TEST) \
		+incdir+tb/uvm/imem \
		+incdir+tb/uvm/ooo_imem \
		+incdir+tb/uvm/dmem \
		+incdir+tb/uvm/retire \
		+incdir+tb/uvm/ooo_retire \
		+incdir+tb/uvm/refmodel \
		+incdir+tb/uvm/scoreboard \
		+incdir+tb/uvm/coverage \
		+incdir+tb/uvm/env \
		+incdir+tb/uvm/sequences \
		+incdir+tb/uvm/tests \
		rtl/riscv_pkg.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/load_store_unit.sv \
		rtl/ooo/branch_predictor.sv \
		rtl/ooo/superscalar_frontend.sv \
		rtl/ooo/ooo_decode_lane.sv \
		rtl/ooo/physical_register_file.sv \
		rtl/ooo/free_list.sv \
		rtl/ooo/rename_table.sv \
		rtl/ooo/rename_checkpoint_buffer.sv \
		rtl/ooo/reorder_buffer.sv \
		rtl/ooo/issue_queue.sv \
		rtl/ooo/load_store_queue.sv \
		rtl/ooo/ooo_alu_execution_unit.sv \
		rtl/ooo/ooo_memory_execution_unit.sv \
		rtl/ooo/cpu_ooo.sv \
		tb/assertions/ooo_assertions.sv \
		tb/uvm/interfaces/imem_if.sv \
		tb/uvm/interfaces/dmem_if.sv \
		tb/uvm/interfaces/retire_if.sv \
		tb/uvm/interfaces/microarch_if.sv \
		tb/uvm/interfaces/ooo_imem_if.sv \
		tb/uvm/interfaces/ooo_retire_if.sv \
		tb/uvm/interfaces/ooo_microarch_if.sv \
		tb/uvm/rv32i_uvm_pkg.sv \
		tb/uvm/top/uvm_ooo_tb.sv \
		-top uvm_ooo_tb

ooo-uvm:
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_stress_test

ooo-regression:
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_arithmetic_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_memory_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_forwarding_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_branch_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_jump_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_random_alu_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_coverage_closure_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_microarch_closure_test
	$(MAKE) clean
	$(MAKE) ooo-uvm-test TEST=rv32i_ooo_stress_test


ooo-trap:
	xrun -sv \
		rtl/riscv_pkg.sv \
		rtl/core/decoder.sv \
		rtl/core/control_unit.sv \
		rtl/core/immediate_gen.sv \
		rtl/core/load_store_unit.sv \
		rtl/ooo/branch_predictor.sv \
		rtl/ooo/superscalar_frontend.sv \
		rtl/ooo/ooo_decode_lane.sv \
		rtl/ooo/physical_register_file.sv \
		rtl/ooo/free_list.sv \
		rtl/ooo/rename_table.sv \
		rtl/ooo/rename_checkpoint_buffer.sv \
		rtl/ooo/reorder_buffer.sv \
		rtl/ooo/issue_queue.sv \
		rtl/ooo/load_store_queue.sv \
		rtl/ooo/ooo_alu_execution_unit.sv \
		rtl/ooo/ooo_memory_execution_unit.sv \
		rtl/ooo/cpu_ooo.sv \
		tb/assertions/ooo_assertions.sv \
		tb/unit/cpu_ooo_trap_tb.sv \
		-top cpu_ooo_trap_tb

full-regression:
	$(MAKE) clean
	$(MAKE) uvm-regression
	$(MAKE) clean
	$(MAKE) ooo-trap
	$(MAKE) clean
	$(MAKE) ooo-regression
