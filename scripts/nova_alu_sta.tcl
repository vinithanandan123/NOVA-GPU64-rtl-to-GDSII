# ==========================================
# NOVA-GPU64 ALU - OpenSTA Timing Analysis
# ==========================================

# Load Sky130 HD timing library
read_liberty /home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# Read technology-mapped netlist
read_verilog synthesis/netlist/nova_alu_sky130.v

# Link top-level design
link_design nova_alu

# Read timing constraints
read_sdc constraints/nova_alu_sta.sdc

# Check timing setup
puts "\n========== TIMING SETUP CHECK =========="
check_setup

# Maximum path analysis
puts "\n========== MAXIMUM PATH TIMING =========="
report_checks -path_delay max

# Minimum path analysis
puts "\n========== MINIMUM PATH TIMING =========="
report_checks -path_delay min

# Worst maximum-path slack
puts "\n========== MAXIMUM PATH SLACK =========="
report_worst_slack -max

# Worst minimum-path slack
puts "\n========== MINIMUM PATH SLACK =========="
report_worst_slack -min

# Total negative slack
puts "\n========== MAXIMUM PATH TNS =========="
report_tns -max

puts "\n========== MINIMUM PATH TNS =========="
report_tns -min

puts "\n========== NOVA ALU STA COMPLETED =========="

exit
