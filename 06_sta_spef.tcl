set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/pe/results/05_routed.odb
read_sdc     constraints/nova_pe.sdc
set_propagated_clock [all_clocks]

# Extract RC parasitics and write SPEF
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $pdk_dir/rcx_patterns.rules
write_spef backend/pe/results/nova_pe.spef

# Post-Route STA with extracted SPEF
read_spef backend/pe/results/nova_pe.spef
puts "================ POST-ROUTE SPEF STA ================"
report_wns
report_tns
puts "================ WORST SETUP (MAX) =================="
report_checks -path_delay max -fields {slew cap input_pins nets} -digits 3
puts "================ WORST HOLD (MIN) ==================="
report_checks -path_delay min -fields {slew cap input_pins nets} -digits 3
exit
