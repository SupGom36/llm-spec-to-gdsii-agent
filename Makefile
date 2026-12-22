# Makefile - one-line entry points for every step
EDA_BIN ?= /opt/eda/bin
PDK_ROOT ?= /opt/eda/share/pdk
SCL_V   := $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog
RUN     ?= runs/agent
export PATH := $(EDA_BIN):$(PATH)

.PHONY: tests sim gls flow agent agent-quick rtlgen rtlgen-mock agent-full-ai clean

sw/tests.hex: sw/gen_tests.py sw/rvasm.py
	python3 sw/gen_tests.py -o sw/tests.S
	python3 sw/rvasm.py sw/tests.S -o sw/tests.hex

tests: sw/tests.hex

# RTL simulation (random memory wait states)
sim: sw/tests.hex
	mkdir -p build
	iverilog -g2012 -o build/sim rtl/rv32i_core.v tb/tb_core.v
	vvp -n build/sim +hex=sw/tests.hex

# gate-level simulation of the routed netlist from a run
gls: sw/tests.hex
	mkdir -p build
	iverilog -g2012 -DGL -DFUNCTIONAL -DUNIT_DELAY=#1 -o build/sim_gl -I $(SCL_V) \
	    $(SCL_V)/primitives.v $(SCL_V)/sky130_fd_sc_hd.v $(RUN)/results/rv32i_core.nl.v tb/tb_core.v
	vvp -n build/sim_gl +hex=sw/tests.hex

# plain flow with the fixed config (no agent)
flow:
	python3 flow/run_flow.py --run-dir runs/manual

# the agent: rules by default, Claude when ANTHROPIC_API_KEY is set
agent:
	python3 agent/agent.py --run-dir $(RUN)

# stage 0 alone: Claude writes rtl_gen/rv32i_core.v from spec/, the 235 tests judge it
rtlgen: sw/tests.hex
	python3 agent/rtlgen.py --brain claude --out rtl_gen

rtlgen-mock: sw/tests.hex
	python3 agent/rtlgen.py --brain mock --out rtl_gen_mock

# spec -> RTL (Claude) -> GDSII (agent with Claude as the brain)
agent-full-ai: sw/tests.hex
	python3 agent/agent.py --gen-rtl claude --brain llm --max-iters 15 --run-dir runs/full_ai

agent-quick:
	python3 agent/agent.py --run-dir runs/quick --to cts

clean:
	rm -rf build runs
