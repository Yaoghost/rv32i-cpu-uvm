.PHONY: alu regfile imm decoder control clean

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
