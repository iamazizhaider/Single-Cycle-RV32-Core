VERILATOR ?= verilator
RTL = $(filter-out TB.sv,$(wildcard *.sv))

.PHONY: test lint clean

test: lint
	$(VERILATOR) --binary --timing --assert -Wno-fatal --top-module TB $(wildcard *.sv)
	./obj_dir/VTB

lint:
	$(VERILATOR) --lint-only --timing -Wno-fatal --top-module RiscV_SS_Processor $(RTL)

clean:
	rm -rf obj_dir
