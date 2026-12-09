analyze -format sverilog {
  ./RTL/shift.sv
  ./RTL/add_tree.sv
  ./RTL/add_new.sv
  ./RTL/round_off.sv
  ./RTL/multiply.sv
  ./RTL/twiddle_generator.sv
  ./RTL/better_twiddle_multiply.sv
  ./RTL/multiply_top.sv
  ./RTL/stage.sv
}


elaborate stage
current_design stage

link 

check_design 

create_clock -name clk -period 10 [getports clk]


compile_ultra

report_area
report_timing -max_paths 10
report_power 
report_reference
report_qor 

write -format sverilog -hierarchy -output synthesized.sv 
write_sdc synthesized.sdc


