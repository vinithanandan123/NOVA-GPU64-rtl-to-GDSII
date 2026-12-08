read_liberty /home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

read_verilog synthesis/netlist/nova_alu_sky130.v
link_design nova_alu
read_sdc constraints/nova_alu_sta.sdc

puts "\n========== SETUP CHECK =========="
check_setup

puts "\n========== CRITICAL MAXIMUM PATHS =========="
report_checks -path_delay max -group_path_count 10

puts "\n========== CRITICAL MINIMUM PATHS =========="
report_checks -path_delay min -group_path_count 10

puts "\n========== MAXIMUM SLACK =========="
report_worst_slack -max

puts "\n========== MINIMUM SLACK =========="
report_worst_slack -min

puts "\n========== MAXIMUM TNS =========="
report_tns -max

exit
