VCS = vcs 
STAGE_TOP = stage_tb
FILELIST = filelist.f


VCS_FLAGS = -sverilog -full64 -debug_access+all -timescale=1ns/1ps \
						-top $(STAGE_TOP) -l compile.log

SIM_FLAGS = -l sim.log

all: compile run

compile:
	$(VCS) $(VCS_FLAGS) -f $(FILELIST) 

run:
	./simv $(SIM_FLAGS)

waves:
	verdi -ssf novas.fsdb &

clean_simulation:
	rm -rf simv* csrc *.log *.vcd *.fsdb novas* verdiLog ucli.key

clean_synthesis:
	rm -rf *.mr *.pvl *.syn *.log *.svf

