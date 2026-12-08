read_liberty /home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog synthesis/nova_alu_sky130.v
link_design nova_alu
read_sdc constraints/nova_alu_sta.sdc

puts "================ WNS / TNS ================"
report_wns
report_tns

puts "================ SETUP (CRITICAL PATH) ================"
report_checks -path_delay max -fields {slew cap input_pins nets fanout} -digits 3

puts "================ HOLD (MIN PATH) ================"
report_checks -path_delay min -fields {slew cap input_pins nets fanout} -digits 3

exit
