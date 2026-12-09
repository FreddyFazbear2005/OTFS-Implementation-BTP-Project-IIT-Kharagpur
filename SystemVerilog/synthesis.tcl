analyze -format sverilog {
  ./shift.sv
  ./add_tree.sv
  ./add_new.sv
  ./round_off.sv
  ./multiply.sv
  ./twiddle_generator.sv
  ./better_twiddle_multiply.sv
  ./multiply_top.sv
  ./stage.sv
}


elaborate top_module
current_design top_module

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


