VERILATOR ?= verilator
VFLAGS    := --binary --timing --assert -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNOPTFLAT
LINTFLAGS := --lint-only -Wall -Wno-DECLFILENAME -Wno-UNOPTFLAT
RESULTS   := results

.PHONY: all lint regress trace cov clean

all: regress

LINT_SRCS := \
	4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v \
	4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v \
	4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv \
	4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv \
	4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder.v \
	4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv \
	4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add.v \
	4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v \
	4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v \
	4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array.v \
	4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v \
	4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic.v \
	4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v \
	4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider.v \
	4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider.v \
	4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v \
	4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear.sv \
	4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv \
	4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count.sv

lint:
	@mkdir -p $(RESULTS)
	@echo "=== Verilator Lint (-Wall) ===" > $(RESULTS)/lint.log
	@$(VERILATOR) --version >> $(RESULTS)/lint.log
	@rc=0; \
	for f in $(LINT_SRCS); do \
		$(VERILATOR) $(LINTFLAGS) "$$f" >> $(RESULTS)/lint.log 2>&1 || rc=$$?; \
	done; \
	warn_cnt=$$(grep -c "^%Warning" $(RESULTS)/lint.log || true); \
	err_cnt=$$(grep -c "^%Error" $(RESULTS)/lint.log || true); \
	echo "=== Lint Result: $$warn_cnt warnings, $$err_cnt errors (19 RTL files, verilator exit status=$$rc) ===" | tee -a $(RESULTS)/lint.log; \
	if [ $$rc -ne 0 ] || [ $$warn_cnt -ne 0 ] || [ $$err_cnt -ne 0 ]; then exit 1; fi

define RUN_VERILATOR
	@mkdir -p $(RESULTS) /tmp/vobj_$(1)
	@if $(VERILATOR) $(VFLAGS) --Mdir /tmp/vobj_$(1) --top-module $(2) $(3) $(4) > /tmp/vobj_$(1)/build.log 2>&1; then \
		if /tmp/vobj_$(1)/V$(2) > $(RESULTS)/$(1).log 2>&1 && grep -q "ALL TESTS PASSED" $(RESULTS)/$(1).log; then \
			echo "[PASS] $(1)" | tee -a $(RESULTS)/summary.log; \
		else \
			echo "[FAIL] $(1)" | tee -a $(RESULTS)/summary.log; \
			exit 1; \
		fi; \
	else \
		cp /tmp/vobj_$(1)/build.log $(RESULTS)/$(1).log; \
		echo "[FAIL] $(1) (build error)" | tee -a $(RESULTS)/summary.log; \
		exit 1; \
	fi
endef

regress:
	@mkdir -p $(RESULTS)
	@$(VERILATOR) --version > $(RESULTS)/summary.log
	$(call RUN_VERILATOR,4.1.1_Ripple_Carry_Adder,tb_rca_addsub,4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder.v,4.1.Adder_Subtractor/4.1.1.Ripple_Carry_Adder/4.1.1.Ripple_Carry_Adder_tb.v)
	$(call RUN_VERILATOR,4.1.2_Carry_Look_Ahead_Adder,tb_cla_addsub,4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder.v,4.1.Adder_Subtractor/4.1.2.Carry_Look_Ahead_Adder/4.1.2.Carry_Look_Ahead_Adder_tb.v)
	$(call RUN_VERILATOR,4.1.3_Brent_Kung_Adder,tb_bka_addsub,4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder.sv,4.1.Adder_Subtractor/4.1.3.Brent_Kung_Adder/4.1.3.Brent_Kung_Adder_tb.sv)
	$(call RUN_VERILATOR,4.1.4_Kogge_Stone_Adder,tb_ksa_addsub,4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv,4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder_tb.sv)
	$(call RUN_VERILATOR,4.1.5_Carry_Save_Adder,tb_csa_addsub,4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder.v,4.1.Adder_Subtractor/4.1.5.Carry_Save_Adder/4.1.5.Carry_Save_Adder_tb.v)
	$(call RUN_VERILATOR,4.1.6_Kogge_Stone_Pipelined,tb_ksa_addsub_pipe,4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined.sv,4.1.Adder_Subtractor/4.1.6.Kogge_Stone_Pipelined/4.1.6.Kogge_Stone_Pipelined_tb.sv)
	$(call RUN_VERILATOR,4.2.1_Sequential_Shift_Add,tb_shift_add_multiplier,4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add.v,4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add_tb.v)
	$(call RUN_VERILATOR,4.2.2_Sequential_Booth_Radix2,tb_booth_radix2,4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v,4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2_tb.v)
	$(call RUN_VERILATOR,4.2.3_Sequential_Booth_Radix4,tb_booth_radix4,4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v,4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4_tb.v)
	$(call RUN_VERILATOR,4.2.4_Parallel_Array,tb_array_multiplier,4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array.v,4.2.Multiplier/4.2.4.Parallel_Array/4.2.4.Parallel_Array_tb.v)
	$(call RUN_VERILATOR,4.2.5_Parallel_Radix4_Dadda,tb_radix4_dadda_multiplier,4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda.v,4.2.Multiplier/4.2.5.Parallel_Radix_4_Dadda/4.2.5.Parallel_Radix_4_Dadda_tb.v)
	$(call RUN_VERILATOR,4.2.6_Parallel_Vedic,tb_vedic_multiplier,4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic.v,4.2.Multiplier/4.2.6.Parallel_Vedic/4.2.6.Parallel_Vedic_tb.v)
	$(call RUN_VERILATOR,4.3.1_Restoring_Divider,tb_restoring_divider,4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v,4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider_tb.v)
	$(call RUN_VERILATOR,4.3.2_Non_Restoring_Divider,tb_non_restoring_divider,4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider.v,4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider_tb.v)
	$(call RUN_VERILATOR,4.3.3_SRT_Radix2_Divider,tb_srt_radix2_divider,4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider.v,4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider_tb.v)
	$(call RUN_VERILATOR,4.3.4_SRT_Radix4_Divider,tb_srt_radix4_divider,4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v,4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider_tb.v)
	$(call RUN_VERILATOR,4.4.1_Leading_Count_Linear,tb_leading_count,4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear.sv,4.4.Parameterized_Combinational_Datapath/4.4.1.Leading_Count_Linear/4.4.1.Leading_Count_Linear_tb.sv)
	$(call RUN_VERILATOR,4.4.2_Leading_Count_Tree,tb_leading_count_tree,4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv,4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree_tb.sv)
	$(call RUN_VERILATOR,4.4.3_Pop_Count,tb_popcount_lut_csa,4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count.sv,4.4.Parameterized_Combinational_Datapath/4.4.3.Pop_Count/4.4.3.Pop_Count_tb.sv)
	@pass_cnt=$$(grep -c "^\[PASS\]" $(RESULTS)/summary.log || true); \
	 fail_cnt=$$(grep -c "^\[FAIL\]" $(RESULTS)/summary.log || true); \
	 echo "=== Regression Summary: PASS=$$pass_cnt FAIL=$$fail_cnt ===" | tee -a $(RESULTS)/summary.log

trace:
	@mkdir -p /tmp/vobj_trace
	@$(VERILATOR) --binary --timing -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL --Mdir /tmp/vobj_trace --top-module trace_seq \
		docs/diagrams_src/trace_seq.sv \
		4.2.Multiplier/4.2.1.Sequential_Shift_Add/4.2.1.Sequential_Shift_Add.v \
		4.2.Multiplier/4.2.2.Sequential_Booth_Radix_2/4.2.2.Sequential_Booth_Radix_2.v \
		4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v \
		4.3.Divider/4.3.1.Restoring_Divider/4.3.1.Restoring_Divider.v \
		4.3.Divider/4.3.2.Non_Restoring_Divider/4.3.2.Non_Restoring_Divider.v \
		4.3.Divider/4.3.3.SRT_Radix_2_Divider/4.3.3.SRT_Radix_2_Divider.v \
		4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v > /tmp/vobj_trace/build.log 2>&1 && \
	/tmp/vobj_trace/Vtrace_seq

cov:
	@bash scripts/coverage.sh booth_radix4 tb_booth_radix4 4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4.v 4.2.Multiplier/4.2.3.Sequential_Booth_Radix_4/4.2.3.Sequential_Booth_Radix_4_tb.v
	@bash scripts/coverage.sh srt_radix4_divider tb_srt_radix4_divider 4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider.v 4.3.Divider/4.3.4.SRT_Radix_4_Divider/4.3.4.SRT_Radix_4_Divider_tb.v
	@bash scripts/coverage.sh leading_count_tree tb_leading_count_tree 4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree.sv 4.4.Parameterized_Combinational_Datapath/4.4.2.Leading_Count_Tree/4.4.2.Leading_Count_Tree_tb.sv
	@bash scripts/coverage.sh ksa_addsub tb_ksa_addsub 4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder.sv 4.1.Adder_Subtractor/4.1.4.Kogge_Stone_Adder/4.1.4.Kogge_Stone_Adder_tb.sv

clean:
	@rm -rf /tmp/vobj_* $(RESULTS)
