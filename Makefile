.PHONY: alu regfile clean
alu:
	xrun -sv rtl/riscv_pkg.sv rtl/core/alu.sv tb/unit/alu_tb.sv
regfile:
	xrun -sv rtl/riscv_pkg.sv rtl/core/register_file.sv tb/unit/register_file_tb.sv
clean:
	rm -rf xcelium.d xrun.history xrun.log waves.shm
