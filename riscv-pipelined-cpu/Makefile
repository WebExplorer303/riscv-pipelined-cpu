# run everything with:  make test
# needs Icarus Verilog (iverilog and vvp) on the PATH

IVERILOG = iverilog -g2012
BUILD    = build

CORE_SRC = rtl/pc.v rtl/imem.v rtl/control.v rtl/imm_gen.v \
           rtl/regfile.v rtl/alu.v rtl/dmem.v

# module tests: name of the testbench and the rtl file(s) it needs
UNIT_TESTS = alu control imm_gen regfile dmem pc imem

.PHONY: test pipe single unit clean $(UNIT_TESTS)

test: unit single pipe
	@echo "all test suites passed"

# each run prints ALL TESTS PASSED on success, so grep for it to get a pass/fail exit code
pipe: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/pipe.out rtl/cpu_pipe.v $(CORE_SRC) tb/cpu_pipe_tb.v
	vvp $(BUILD)/pipe.out | tee $(BUILD)/pipe.log
	@grep -q "ALL TESTS PASSED" $(BUILD)/pipe.log

single: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/single.out rtl/cpu_single.v $(CORE_SRC) tb/cpu_single_tb.v
	vvp $(BUILD)/single.out | tee $(BUILD)/single.log
	@grep -q "ALL TESTS PASSED" $(BUILD)/single.log

unit: $(UNIT_TESTS)

$(UNIT_TESTS): | $(BUILD)
	$(IVERILOG) -o $(BUILD)/$@.out rtl/$@.v tb/$@_tb.v
	vvp $(BUILD)/$@.out | tee $(BUILD)/$@.log
	@grep -q "ALL TESTS PASSED" $(BUILD)/$@.log

$(BUILD):
	mkdir -p $(BUILD)

clean:
	rm -rf $(BUILD) *.out *.vcd
