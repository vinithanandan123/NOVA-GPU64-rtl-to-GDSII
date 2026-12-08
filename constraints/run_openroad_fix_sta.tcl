set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_lef     $pdk_dir/lef/sky130_fd_sc_hd.tlef
read_lef     $pdk_dir/lef/sky130_fd_sc_hd_merged.lef
read_verilog synthesis/nova_gpu_top_sky130.v
link_design  nova_gpu_top
read_sdc     constraints/nova_gpu_top.sdc

# Exclude isolation, probe, and scan cells
set_dont_use {
    sky130_fd_sc_hd__lpflow_*
    sky130_fd_sc_hd__probe*
    sky130_fd_sc_hd__sdf*
    sky130_fd_sc_hd__clkdlybuf*
}

# Set wire RC for Sky130 HD and repair high-fanout/slew/cap violations
set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3
estimate_parasitics -placement
repair_design -max_wire_length 0

puts "================ POST-REPAIR WNS / TNS ================"
report_wns
report_tns

puts "================ POST-REPAIR SETUP (MAX) ================"
report_checks -path_delay max -group_path_count 3 -digits 3

puts "================ POST-REPAIR HOLD (MIN) ================"
report_checks -path_delay min -group_path_count 3 -digits 3

# Save buffered netlist for Floorplan -> Route -> GDSII
write_verilog synthesis/nova_gpu_top_buffered.v
exit
