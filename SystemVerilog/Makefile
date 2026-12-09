VCS = vcs 
STAGE_TOP = stage_tb
FILELIST = filelist.f
SYNTHESIS_DIRECTORY = Synthesis_build


VCS_FLAGS = -sverilog -full64 -debug_access+all -timescale=1ns/1ps \
						-top $(STAGE_TOP) -l compile.log

SIM_FLAGS = -l sim.log

.PHONY: all compile run waves clean_all clean_simulation clean_synthesis

all: compile run

compile:
	$(VCS) $(VCS_FLAGS) -f $(FILELIST) 

run:
	./simv $(SIM_FLAGS)

waves:
	verdi -ssf novas.fsdb &

clean_all: clean_simulation clean_synthesis

clean_simulation:
	rm -rf simv* csrc *.log *.vcd *.fsdb novas* verdiLog ucli.key

clean_synthesis:
	rm -rf *.mr *.pvl *.syn *.log *.svf cksum_dir *.txt *.sdc

