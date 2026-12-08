set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"
set_thread_count 4

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/05_global_routed.odb
read_sdc     constraints/nova_gpu_top.sdc
set_propagated_clock [all_clocks]

# Insert tie cells for constant-0/1 nets (e.g. u_vrf/zero_)
insert_tiecells sky130_fd_sc_hd__conb_1/LO -prefix "TIE_LO_"
insert_tiecells sky130_fd_sc_hd__conb_1/HI -prefix "TIE_HI_"

# Place any unplaced tie cells at core center so detailed_placement legalizes them
set block [ord::get_db_block]
set core  [$block getCoreArea]
set cx    [expr {([$core xMin] + [$core xMax]) / 2}]
set cy    [expr {([$core yMin] + [$core yMax]) / 2}]
foreach inst [$block getInsts] {
    if {[$inst getPlacementStatus] eq "NONE" || [$inst getPlacementStatus] eq "UNPLACED"} {
        puts "Initial-placing [$inst getName] at ($cx, $cy)"
        $inst setLocation $cx $cy
        $inst setPlacementStatus PLACED
    }
}

detailed_placement

# Re-run global & detailed routing with the tie cells connected
global_route -congestion_iterations 30 -allow_congestion
detailed_route \
    -output_drc backend/reports/05_route_drc.rpt \
    -droute_end_iter 20 \
    -verbose 1

# Re-insert fillers and connect power/ground
filler_placement {sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8}
global_connect

write_db      backend/results/05_routed.odb
write_def     backend/results/05_routed.def
write_verilog -include_pwr_gnd backend/results/05_routed_pg.v

puts "================ TIE-CELL FIX & ROUTING COMPLETE ================"
exit
