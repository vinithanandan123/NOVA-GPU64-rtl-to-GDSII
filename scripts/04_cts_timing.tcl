set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/03_placed.odb
read_sdc     constraints/nova_gpu_top.sdc

set_dont_use {
    sky130_fd_sc_hd__lpflow_*
    sky130_fd_sc_hd__probe*
    sky130_fd_sc_hd__sdf*
    sky130_fd_sc_hd__clkdlybuf*
}

set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3

# 1. Clock Tree Synthesis
clock_tree_synthesis \
    -root_buf sky130_fd_sc_hd__clkbuf_16 \
    -buf_list {sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8 sky130_fd_sc_hd__clkbuf_16} \
    -sink_clustering_enable

set_propagated_clock [all_clocks]
repair_clock_nets

# 2. Legalize clock buffers
detailed_placement

# 3. Repair Setup and Hold Timing
estimate_parasitics -placement
repair_timing -setup -hold

# 4. Final Legalization & Placement Check
detailed_placement
check_placement -verbose

# 5. Report Post-CTS Clock Skew & Timing
estimate_parasitics -placement
puts "================ POST-CTS CLOCK SKEW ================"
report_clock_skew
puts "================ POST-CTS WNS / TNS ================="
report_wns
report_tns
puts "================ WORST SETUP (MAX) =================="
report_checks -path_delay max -fields {slew cap input_pins nets} -digits 3
puts "================ WORST HOLD (MIN) ==================="
report_checks -path_delay min -fields {slew cap input_pins nets} -digits 3

# 6. Save CTS Database & DEF
write_db  backend/results/04_cts.odb
write_def backend/results/04_cts.def

puts "================ CTS COMPLETE ================"
exit
