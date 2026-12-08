read_liberty /home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog synthesis/nova_gpu_top_sky130.v
link_design nova_gpu_top
read_sdc constraints/nova_gpu_top.sdc

puts "================ WNS / TNS ================"
report_wns
report_tns
puts "================ SETUP (MAX) ================"
report_checks -path_delay max -group_count 3 -digits 3
puts "================ HOLD (MIN) ================"
report_checks -path_delay min -group_count 3 -digits 3
exit
