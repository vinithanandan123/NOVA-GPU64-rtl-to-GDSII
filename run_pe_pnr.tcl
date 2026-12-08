set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"
set_thread_count 8

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_lef     $pdk_dir/lef/sky130_fd_sc_hd.tlef
read_lef     $pdk_dir/lef/sky130_fd_sc_hd_merged.lef
read_verilog synthesis/nova_pe_sky130.v
link_design  nova_pe
read_sdc     constraints/nova_pe.sdc

set_dont_use {
    sky130_fd_sc_hd__lpflow_*
    sky130_fd_sc_hd__probe*
    sky130_fd_sc_hd__sdf*
    sky130_fd_sc_hd__clkdlybuf*
}

# 1. Floorplan & IO Pins (40% utilization)
initialize_floorplan -utilization 40 -aspect_ratio 1.0 -core_space 15.0 -site unithd
source $pdk_dir/make_tracks.tcl
tapcell -distance 14 -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1 -endcap_master sky130_fd_sc_hd__decap_3
place_pins -hor_layers met3 -ver_layers met2
write_db backend/pe/results/01_floorplan.odb

# 2. PDN
add_global_connection -net VDD -inst_pattern {.*} -pin_pattern {^VPWR$} -power
add_global_connection -net VDD -inst_pattern {.*} -pin_pattern {^VPB$}  -power
add_global_connection -net VSS -inst_pattern {.*} -pin_pattern {^VGND$} -ground
add_global_connection -net VSS -inst_pattern {.*} -pin_pattern {^VNB$}  -ground
global_connect
set_voltage_domain -name CORE -power VDD -ground VSS
define_pdn_grid -name stdcell_grid -voltage_domains CORE
add_pdn_stripe -grid stdcell_grid -layer met1 -width 0.48  -pitch 5.44   -offset 0      -followpins
add_pdn_stripe -grid stdcell_grid -layer met4 -width 1.600 -pitch 27.140 -offset 13.570
add_pdn_stripe -grid stdcell_grid -layer met5 -width 1.600 -pitch 27.200 -offset 13.600
add_pdn_connect -grid stdcell_grid -layers {met1 met4}
add_pdn_connect -grid stdcell_grid -layers {met4 met5}
pdngen
write_db backend/pe/results/02_pdn.odb

# 3. Placement & Buffering
set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3
global_placement -routability_driven -density 0.55 -pad_left 2 -pad_right 2
estimate_parasitics -placement
repair_design -max_wire_length 0
detailed_placement
check_placement -verbose
write_db backend/pe/results/03_placed.odb

# 4. CTS & Timing Repair
clock_tree_synthesis \
    -root_buf sky130_fd_sc_hd__clkbuf_16 \
    -buf_list {sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8 sky130_fd_sc_hd__clkbuf_16} \
    -sink_clustering_enable
set_propagated_clock [all_clocks]
repair_clock_nets
detailed_placement
estimate_parasitics -placement
repair_timing -setup -hold
detailed_placement
check_placement -verbose
write_db backend/pe/results/04_cts.odb

# 5. Global & Detailed Routing
set_routing_layers -signal met1-met5 -clock met3-met5
set_global_routing_layer_adjustment met1 0.5
set_global_routing_layer_adjustment met2 0.3
global_route -congestion_iterations 50 -allow_congestion

# Prevent DRT-0305 on any tie/ground nets
set block [ord::get_db_block]
foreach net [$block getNets] {
    set sig [$net getSigType]
    if {($sig eq "GROUND" || $sig eq "POWER") && ![$net isSpecial]} {
        $net setSpecial
    }
}

detailed_route -output_drc backend/pe/reports/05_route_drc.rpt -droute_end_iter 20 -verbose 1

# 6. Save Routed DB, DEF & Post-Route Timing
write_db      backend/pe/results/05_routed.odb
write_def     backend/pe/results/05_routed.def
write_verilog backend/pe/results/05_routed.v

estimate_parasitics -global_routing
puts "================ NOVA_PE POST-ROUTE WNS / TNS ================"
report_wns
report_tns
report_design_area
puts "================ NOVA_PE PNR COMPLETE ========================"
exit
