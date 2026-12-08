set lib_path "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

read_liberty $lib_path
read_verilog synthesis/nova_alu_sky130.v
link_design nova_alu

# ==========================================================
# RUN 1: TIGHT CLOCK (10.0 ns / 100 MHz) -> NEGATIVE SLACK
# ==========================================================
create_clock -name vclk -period 10.0
set_input_delay  2.0 -clock vclk [all_inputs]
set_output_delay 2.0 -clock vclk [all_outputs]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 [all_inputs]
set_load 0.05 [all_outputs]

puts "\n================ RUN 1: 10.0 ns (100 MHz) SUMMARY ================"
report_wns
report_tns
report_worst_slack -max
report_worst_slack -min

puts "\n--- NEGATIVE SLACK PATHS (Setup Violations: slack < 0) ---"
report_checks -path_delay max -slack_max 0.0 -group_count 5 -digits 3

puts "\n--- POSITIVE SLACK PATHS (Passing Paths: slack >= 0) ---"
report_checks -path_delay max -slack_min 0.0 -group_count 5 -digits 3

# ==========================================================
# RUN 2: RELAXED CLOCK (25.0 ns / 40 MHz) -> POSITIVE SLACK
# ==========================================================
create_clock -name vclk -period 25.0
set_input_delay  2.0 -clock vclk [all_inputs]
set_output_delay 2.0 -clock vclk [all_outputs]

puts "\n================ RUN 2: 25.0 ns (40 MHz) SUMMARY ================"
report_wns
report_tns
report_worst_slack -max
report_worst_slack -min

puts "\n--- CRITICAL PATH WITH POSITIVE SLACK (MET) ---"
report_checks -path_delay max -group_count 3 -digits 3

puts "\n--- HOLD CHECK (MIN DELAY) ---"
report_checks -path_delay min -group_count 3 -digits 3

exit
