set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/02_pdn.odb
read_sdc     constraints/nova_gpu_top.sdc

# Exclude isolation, probe, scan, and delay cells
set_dont_use {
    sky130_fd_sc_hd__lpflow_*
    sky130_fd_sc_hd__probe*
    sky130_fd_sc_hd__sdf*
    sky130_fd_sc_hd__clkdlybuf*
}

# Set Sky130 HD wire RC
set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3

# 1. Global Placement (routability-driven for 512-bit vector buses)
global_placement -routability_driven -density 0.50 -pad_left 2 -pad_right 2

# 2. Repair high-fanout, max-slew, and max-capacitance nets
estimate_parasitics -placement
repair_design -max_wire_length 0

# 3. Detailed Placement (legalize cells to unithd sites)
detailed_placement
check_placement -verbose

# 4. Report pre-CTS timing
estimate_parasitics -placement
puts "================ POST-PLACEMENT WNS / TNS ================"
report_wns
report_tns

# 5. Save Placement Database & DEF
write_db  backend/results/03_placed.odb
write_def backend/results/03_placed.def

puts "================ PLACEMENT COMPLETE ================"
exit
